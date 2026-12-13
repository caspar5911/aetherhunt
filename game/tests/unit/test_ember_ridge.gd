extends "res://tests/test_case.gd"
## Ember Ridge: the second field (level 4+), its own spawn ids, tougher Gloomkits and Cinderwings worth 30 XP.
const Rules := preload("res://simulation/progression_rules.gd")
const Registry := preload("res://content/content_registry.gd")
const Worlds := preload("res://content/worlds.gd")
const Field := preload("res://content/field_content.gd")
const Growth := preload("res://content/adventure_growth.gd")
const Content := preload("res://content/progression_content.gd")

func leveled(owner:String,level:int) -> Dictionary:
	var p:=Rules.fresh(owner)
	var xp:=0
	while Growth.level(xp)<level:xp+=10
	p.adventure.xp=xp
	return p

func visit(p:Dictionary,hunt:String) -> Dictionary:
	return Rules.apply(p,"%s:%s:begin" % [p.owner,hunt],"begin",{hunt=hunt,monster=hunt+":monster-1",species="bristleback",weapon="sword_and_shield",tier="field",trial="",salt="ridge-salt"}).profile

func kill(p:Dictionary,hunt:String,spawn:int,generation:int=1) -> Dictionary:
	return Rules.apply(p,"%s:%s:kill:%d:%d" % [p.owner,hunt,spawn,generation],"field_kill",{hunt=hunt,spawn=spawn,generation=generation,species=String(Field.spawn(spawn).species)})

func test_the_ridge_is_a_field_world_with_its_own_spawns() -> void:
	var world:=Worlds.make(&"ember_ridge")
	check(world!=null and Worlds.NAMES.has(&"ember_ridge"),"Ember Ridge is a world")
	var ids:=Field.spawns_for(&"ember_ridge").map(func(e):return int(e.id))
	check_eq(ids,[11,12,13,14,15,16],"six ridge spawns with their own ids")
	for id in ids:
		check(not Field.SPAWNS.any(func(e):return int(e.id)==id),"spawn %d is unique across fields" % id)
		var entry:=Field.spawn(id)
		var monster:=Registry.monster(String(entry.species),"field")
		check(not monster.is_empty(),"spawn %d has a field monster" % id)
		check(world.inside(entry.pos,float(monster.body_radius)),"spawn %d stands on walkable ground" % id)
	check_eq(Field.min_level(&"ember_ridge"),4,"the ridge needs level 4")
	check_eq(Field.min_level(&"emerald_forest"),0,"the forest is open")

func test_ridge_monsters_are_tougher_field_variants() -> void:
	var kit:=Registry.monster("gloomling","field")
	check_eq(String(kit.name),"Gloomkit","a field gloomling is a Gloomkit")
	check_eq(float(kit.hp),160.0,"tougher than a 100 HP forest monster")
	check_eq(String(Registry.monster("emberwing","field").name),"Cinderwing","a field emberwing is a Cinderwing")
	var boss:=Registry.monster("gloomling","")
	check(float(kit.attacks.charge.damage)<float(boss.attacks.charge.damage),"a Gloomkit hits softer than the boss")
	check_eq(Registry.monster("bristleback","field").hp,100.0,"forest monsters keep their toughness")

func test_the_sim_runs_the_ridge_table() -> void:
	var world:=Worlds.make(&"ember_ridge")
	var sim=load("res://simulation/field_sim.gd").new(Registry.weapon("sword_and_shield"),world,7)
	var keys:Array=sim.creatures.keys();keys.sort()
	check_eq(keys,[11,12,13,14,15,16],"the ridge sim holds the ridge spawns")
	check_eq(String(sim.creatures[11].data.id),"gloomling","spawn 11 is a Gloomkit")
	for entry in sim.navigation_entries():
		check(world.navigation_ready(float(Registry.monster(entry.species,String(entry.tier)).body_radius)),"path grid for %s built up front" % entry.species)
	for tick in 120:sim.step({1:{move=Vector2.ZERO}})
	check_eq(sim.creatures.size(),6,"six live creatures after play starts")
	var forest=load("res://simulation/field_sim.gd").new(Registry.weapon("sword_and_shield"),Worlds.make(&"emerald_forest"),7)
	check(forest.creatures.has(1) and not forest.creatures.has(11),"the forest keeps its own table")

func test_ridge_defeats_are_gated_and_pay_more() -> void:
	var low:=visit(leveled("low",3),"r")
	check_eq(kill(low,"r",11).reason,"level_gate","a level 3 adventurer cannot save a ridge defeat")
	var ready:=visit(leveled("ready",4),"r")
	var xp:=int(ready.adventure.xp)
	var r:=kill(ready,"r",11)
	check(r.ok,"a level 4 adventurer saves a ridge defeat")
	check_eq(int(r.profile.adventure.xp)-xp,30,"a ridge defeat is worth 30 XP")
	check_eq(int(r.profile.inventory.get("gloomling_common",0)),1,"and drops a Gloomling material")
	var dropped:=Rules.card_roll("ready:r:kill:11:1ridge-salt")<Content.CARD_PERCENT
	check_eq(r.profile.inventory.has("gloomling_card"),dropped,"its card follows the salted roll")
	var forest:=kill(visit(leveled("f",1),"f"),"f",1)
	check(forest.ok,"forest defeats stay open at level 1")
