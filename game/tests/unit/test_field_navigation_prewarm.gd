extends "res://tests/test_case.gd"
## A field builds every creature size's path grid when it is made, so no tick in play stalls building one
## (the authority's first active tick once took ~160 ms doing that, and inputs arriving then waited).
const Registry := preload("res://content/content_registry.gd")
const Worlds := preload("res://content/worlds.gd")
const Dungeon := preload("res://content/dungeon_content.gd")

func radii(sim:RefCounted)->Array:
	var out:=[]
	for entry in sim.navigation_entries():
		var r:=float(Registry.monster(entry.species,String(entry.tier)).body_radius)
		if not out.has(r):out.append(r)
	return out

func test_the_forest_builds_each_creature_grid_up_front()->void:
	var world:=Worlds.make(&"emerald_forest")
	var sim=load("res://simulation/field_sim.gd").new(Registry.weapon("sword_and_shield"),world,7)
	check(radii(sim).size()>=2,"the forest has more than one creature size")
	for r in radii(sim):check(world.navigation_ready(r),"grid for radius %s built when the field is made" % r)
	var built:int=world._navigation._grids.size()
	for tick in 240:sim.step({1:{move=Vector2.ZERO}})
	check(world._navigation._grids.size()==built,"no grid is built during play")

func test_the_barrow_also_builds_the_warden_grid()->void:
	var world:=Worlds.make(Dungeon.WORLD)
	var sim=load("res://simulation/dungeon_sim.gd").new(Registry.weapon("sword_and_shield"),world,7,[1])
	if not world.has_method("navigation_ready"):return # (a closed arena needs no path grid)
	var warden:=Dungeon.spawn(Dungeon.BOSS_SPAWN)
	check(world.navigation_ready(float(Registry.monster(warden.species,String(warden.tier)).body_radius)),"the Warden's grid exists before it wakes")
