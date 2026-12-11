extends "res://tests/test_case.gd"

const Roamers := preload("res://client/hunt/roamers.gd")
const Registry := preload("res://content/content_registry.gd")
const Worlds := preload("res://content/worlds.gd")


func test_roamers_start_outside_scenery_for_every_unlocked_species() -> void:
	var world := Worlds.make(&"emerald_forest")
	var count := 0
	for seed_value in range(1, 33):
		var entries: Array = Roamers.generate(world, {wins = 5}, [world.hunter_start, Vector2(4, 16)], 2, seed_value)
		check_eq(entries.size(), 2, "the normal forest still has two roamers, seed %d" % seed_value)
		for entry in entries:
			var radius: float = Registry.monster(entry.species).body_radius
			check(world.inside(entry.pos, radius), "the monster body fits the ground")
			for obstacle in world.obstacles:
				if (entry.pos as Vector2).distance_to(obstacle.centre) < radius + float(obstacle.radius):
					check(false, "roamer %s overlaps scenery at spawn, seed %d" % [entry.species, seed_value])
					break
			count += 1
	check_eq(count, 64, "the regression checks the real generated monsters across 32 seeds")
