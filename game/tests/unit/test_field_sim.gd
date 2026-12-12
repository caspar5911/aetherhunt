extends "res://tests/test_case.gd"
const Registry := preload("res://content/content_registry.gd")
const Worlds := preload("res://content/worlds.gd")
const Geo := preload("res://simulation/geometry.gd")

func make_field(weapon: String="sword_and_shield") -> RefCounted:
	var path:="res://simulation/field_sim.gd"
	check(ResourceLoader.exists(path),"live field simulation exists")
	if not ResourceLoader.exists(path):return null
	return load(path).new(Registry.weapon(weapon),Worlds.make(&"emerald_forest"),7)

func test_real_melee_hits_multiple_creatures_without_finishing_the_visit() -> void:
	var sim:=make_field()
	if sim==null:return
	var a=sim.creatures[1];var b=sim.creatures[2]
	a.pos=Vector2(-.5,18);b.pos=Vector2(.5,18)
	a.hp=1;b.hp=1;a.paused=true;b.paused=true
	var defeats:=[]
	var hunter=sim.hunters[1]
	hunter.hp=90
	for tick in 100:
		var events:Array=sim.step({1:{pos=Vector2(0,20),facing=Vector2.UP,actions=[&"skill_1"] if tick==0 else [],attack_held=true}})
		defeats.append_array(events.filter(func(e):return e.type==&"field_kill"))
	check(a.state==&"dead" and b.state==&"dead","the real cleave reaches two opponents")
	check_eq(defeats.size(),2,"each creature has one defeat identity")
	check_eq(sim.result,&"","ordinary defeat has no victory modal")
	check_near(hunter.hp,90,0.001,"kills do not heal the hunter")
	check(hunter.cleave_cd.progress()<1.0,"cooldown remains spent across defeats")
	check(defeats[0].spawn!=defeats[1].spawn,"events identify their distinct spawns")
	var generation:int=sim.generations[1]
	for tick in 1800:sim.step({1:{pos=sim.camp}})
	check_eq(sim.generations[1],generation+1,"thirty seconds creates a new spawn generation")
	check(sim.creatures[1]!=a and sim.creatures[1].hp==100,"respawn creates a fresh living creature")

func test_pierce_and_projectile_do_not_multiply_an_impact() -> void:
	var sim:=make_field("marksman")
	if sim==null:return
	var h=sim.hunters[1]
	h.pos=Vector2(0,20);h.facing=Vector2.UP
	for id in sim.creatures:sim.creatures[id].pos=Vector2(30,-18)
	sim.creatures[1].pos=Vector2(0,17)
	sim.creatures[2].pos=Vector2(0,13)
	var events:=[]
	var strike:Dictionary={hunter=1,family=&"projectile",move=&"chain",shape=Geo.lane(h.pos,Vector2.UP,10,2),damage=10.0,stagger=0.0,cast="",definition={}}
	sim._impact(strike,h,events)
	check(sim.creatures[1].hp<100,"projectile hits the nearest eligible body")
	check_near(sim.creatures[2].hp,100,0.001,"projectile stops at its first hit")
	var before:float=sim.creatures[2].hp
	strike.family=&"field"
	sim._impact(strike,h,events)
	check(sim.creatures[2].hp<before,"area effects can damage another overlapping body")
	before=sim.creatures[2].hp
	strike.family=&"pierce"
	sim._schedule(strike,h,events)
	check(sim.creatures[2].hp<before,"a real piercing cast reaches the second opponent's parts")

func test_shield_and_surge_remain_bound_to_their_targets() -> void:
	var path:="res://simulation/field_sim.gd"
	if not ResourceLoader.exists(path):
		check(false,"field simulation exists for multi-hunter cast proof")
		return
	var sim=load(path).new(Registry.weapon("sword_and_shield"),Worlds.make(&"emerald_forest"),7,[1,2,3])
	for id in sim.creatures:
		sim.creatures[id].pos=Vector2(30,-18)
	for id in [1,2]:
		sim.creatures[id].pos=Vector2(float(id)-1.5,18)
		sim.creatures[id].hp=1000
	for h in sim.hunters.values():h.pos=Vector2(0,20)
	var events:=[]
	var strike:Dictionary={hunter=1,family=&"melee",move=&"bulwark_slam",shape=Geo.circle(Vector2(0,18),5),damage=10.0,stagger=0.0,cast="first",definition={shield=30.0,shield_time=5.0}}
	sim._impact(strike,sim.hunters[1],events)
	check_eq(events.filter(func(e):return e.type==&"shielded").size(),3,"one shield per ally, not per target")
	strike.hunter=2;strike.cast="second"
	sim._impact_one(strike,sim.hunters[2],events,sim.creatures[1])
	check_eq(events.filter(func(e):return e.type==&"surge_bonus" and e.spawn==2).size(),0,"a Surge on target1 cannot grant bonus on target2")
	strike.hunter=3;strike.cast="third"
	sim._impact_one(strike,sim.hunters[3],events,sim.creatures[2])
	check_eq(events.filter(func(e):return e.type==&"surge_bonus" and e.spawn==2).size(),2,"target2 starts its own two-cast Surge")

func test_unselected_creature_attacks_and_camp_stays_safe() -> void:
	var sim:=make_field()
	if sim==null:return
	var at:=Vector2(0,18)
	for id in [1,2]:
		sim.creatures[id].pos=at+Vector2(float(id)-1.5,-2)
		sim.creatures[id].aware=true
	var hits:={}
	for tick in 900:
		for event in sim.step({1:{pos=at,facing=Vector2.UP,guard=false}}):
			if event.type in [&"hit",&"guarded"]:hits[event.get("spawn",0)]=true
		if sim.hunters[1].is_downed():break
	check(hits.has(1) and hits.has(2),"both selected and unselected creatures can hurt the hunter")
	var hp:float=sim.hunters[1].hp
	for tick in 60:sim.step({1:{pos=sim.camp}})
	check_near(sim.hunters[1].hp,hp,0.001,"camp protects from field attacks")

func test_final_faint_and_lingering_multi_kill_settle_before_close() -> void:
	var sim:=make_field("aether_staff")
	if sim==null:return
	var path:="/tmp/aetherhunt-field-terminal-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	var store:=preload("res://network/local_progression_store.gd").new(path)
	var adapter:=preload("res://network/hunt_progression.gd").new(store,preload("res://simulation/progression_rules.gd").fresh("terminal-proof"))
	check(adapter.begin("visit","bristleback","aether_staff",false,"field"),"terminal fixture begins a real saved field")
	sim.faints=2
	sim.hunters[1].state=&"downed"
	sim.hunters[1].downed_until=1
	for id in [1,2]:
		sim.creatures[id].hp=1
		sim.creatures[id].pos=Vector2(float(id)-1.5,18)
		sim.creatures[id].paused=true
	var strike:Dictionary={hunter=1,family=&"field",move=&"frost_field",shape=Geo.circle(Vector2(0,18),5),damage=10.0,stagger=0.0,cast="",definition={facing=Vector2.UP,duration_ticks=60,interval_ticks=10}}
	var scheduled:=[]
	sim._schedule(strike,sim.hunters[1],scheduled)
	for event in sim.step({1:{pos=sim.camp}}):adapter.observe(event,sim.tick)
	check_eq(sim.result,&"failed","the final faint really ends the field")
	check(adapter.pending.is_empty() and adapter.retry(),"all defeat receipts drain before the scope closes")
	check_eq(adapter.profile.adventure.xp,40,"both simultaneous defeats keep their earned experience")
	check_eq(adapter.profile.active,"","the saved field closes without stranding a reward")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)

func test_ordinary_attack_geometry_matches_its_scaled_warning() -> void:
	var monster:=preload("res://simulation/monster_sim.gd").new(Registry.monster("bristleback","field"),7)
	monster.aware=true;monster.state=&"active";monster.state_until=100
	monster.attack=&"charge";monster.attack_data=monster.data.attacks.charge
	monster.facing=Vector2.DOWN
	var hunter:Dictionary={id=1,pos=Vector2(1.5,2),radius=.45,alive=true}
	check(not Geo.touches(monster.attack_shape(),hunter.pos,hunter.radius),"fixture stands outside the displayed ordinary charge")
	var events:Array=monster.step(1,[hunter])
	check(not events.any(func(e):return e.type==&"monster_hits"),"ordinary charge cannot use an invisible boss-sized contact circle")
	monster.pos=Vector2.ZERO;monster.attack=&"tusk_sweep"
	check((monster.attack_shape().centre as Vector2).distance_to(Vector2(0,1.1))<.001,"ordinary sector origin scales with the rest of its shape")
