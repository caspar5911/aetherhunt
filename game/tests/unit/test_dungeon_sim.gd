extends "res://tests/test_case.gd"
## Thornveil Barrow rules: tougher ordinary spawns that stay down, a dormant Warden, and a win only on the Warden.
const Registry := preload("res://content/content_registry.gd")
const Worlds := preload("res://content/worlds.gd")
const Dungeon := preload("res://content/dungeon_content.gd")

func make_dungeon(weapon:String="sword_and_shield",hunters:Array=[1]) -> RefCounted:
	return load("res://simulation/dungeon_sim.gd").new(Registry.weapon(weapon),Worlds.make(Dungeon.WORLD),7,hunters)

## Real hunter attacks until `foe` dies (it is moved next to the hunter with 1 HP and frozen).
func defeat(sim:RefCounted,foe:RefCounted,events:Array) -> void:
	for other in sim.creatures.values():
		if other!=foe and other.state!=&"dead":other.pos=Vector2(30,-80)
	foe.pos=Vector2(0,8);foe.hp=1;foe.paused=true
	for tick in 200:
		events.append_array(sim.step({1:{pos=Vector2(0,10),facing=Vector2.UP,actions=[],attack_held=true}}))
		if foe.state==&"dead":return

func test_spawn_table_is_valid_inside_the_barrow() -> void:
	var world:=Worlds.make(Dungeon.WORLD)
	check(world!=null,"the barrow world exists")
	check_eq(Dungeon.SPAWNS.size(),9,"two chambers of ordinary monsters")
	var ids:={}
	for entry in Dungeon.SPAWNS:
		var d:=Registry.monster(entry.species,Dungeon.ORDINARY_TIER)
		check(not d.is_empty(),"barrow variant exists for "+entry.species)
		check(String(d.name).begins_with("Barrow "),"barrow variants say so")
		check_near(d.hp,Dungeon.HP,0.001,"barrow variants are tougher than field ones")
		check(world.inside(entry.pos,-float(d.body_radius)),"spawn %d stands inside walkable ground" % entry.id)
		check(not world.inside(entry.pos,-0.1) or world.camp.distance_to(entry.pos)>world.camp_radius+2,"spawn %d is away from the safe gate" % entry.id)
		ids[entry.id]=true
	check_eq(ids.size(),9,"spawn ids are unique")
	var boss:=Registry.monster(Dungeon.BOSS_SPECIES,Dungeon.BOSS_TIER)
	check(String(boss.name).begins_with("Warden "),"the Warden is named")
	check(world.inside(Dungeon.BOSS_POS,-float(boss.body_radius)),"the Warden fits in the Sanctum")
	check(Registry.validate().is_empty(),"registry stays valid with the new tiers: "+str(Registry.validate()))

func test_ordinary_defeats_stay_down_and_wake_the_warden_only_when_cleared() -> void:
	var sim:=make_dungeon()
	check(sim.boss()==null and not sim.boss_awake,"the Warden starts dormant")
	var events:=[]
	var order:Array=sim.creatures.keys()
	order.sort()
	for id in order:
		check(not sim.boss_awake,"the Warden sleeps while ordinary monsters remain")
		defeat(sim,sim.creatures[id],events)
		check(sim.creatures[id].state==&"dead","real attacks defeat spawn %d" % id)
	var kills:=events.filter(func(e):return e.type==&"field_kill")
	check_eq(kills.size(),9,"each ordinary monster settles one kill")
	check(kills.all(func(e):return int(e.generation)==1),"no respawned generation")
	check_eq(events.filter(func(e):return e.type==&"boss_awakened").size(),1,"one awakening")
	check(sim.boss_awake and sim.boss()!=null and sim.boss().state!=&"dead","the Warden is awake")
	check(sim.boss().pos.distance_to(Dungeon.BOSS_POS)<0.01,"the Warden appears in the Sanctum")
	check_eq(sim.result,&"","clearing ordinary monsters alone does not win")
	for tick in 2400:sim.step({1:{pos=sim.camp}})
	for entry in Dungeon.SPAWNS:
		check(sim.creatures[entry.id].state==&"dead","spawn %d never respawns during the visit" % entry.id)
	var final:=[]
	defeat(sim,sim.boss(),final)
	check_eq(sim.result,&"won","defeating the Warden wins the visit")
	check(final.filter(func(e):return e.type==&"field_kill").is_empty(),"the Warden is a win, not an ordinary kill reward")

func test_party_scaling_applies_to_the_warden() -> void:
	var solo:=make_dungeon()
	var party:=make_dungeon("sword_and_shield",[1,2])
	for sim in [solo,party]:
		for id in sim.creatures.keys():sim.defeated[id]=true
		sim.step({})
	check(solo.boss()!=null and party.boss()!=null,"both Wardens wake")
	check(party.boss().max_hp>solo.boss().max_hp*1.5,"a two-hunter party faces a tougher Warden")
