extends "res://tests/test_case.gd"
## The Crusher: a fourth weapon kit — the heavy archetype. Slow swings, the game's biggest
## stagger, no guard but the most health. Every fight with it is about committing to the swing.

const Registry := preload("res://content/content_registry.gd")
const Crusher := preload("res://content/crusher.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")


func test_crusher_data_is_valid() -> void:
	var d: Dictionary = Registry.weapon("crusher")
	check(not d.is_empty(), "the registry knows the kit")
	check_eq(Registry.weapon_errors(d), [] as Array[String], "passes the weapon checks")
	check(d.get("guard_enabled", true) == false, "no guard: it trades defence for weight")
	check(int(d.hunter_hp) > 150, "the most health (%d)" % int(d.hunter_hp))


func test_the_registry_and_the_recipes_list_it() -> void:
	check("crusher" in Registry.WEAPON_IDS, "the registry lists the kit")
	check(Content.recipes().has("bristleback_crusher"), "gear recipes cover the kit")


func test_its_slow_swings_hit_like_a_falling_tree() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	var kit: Dictionary = Rules.resolve(p, "crusher")
	var sword: Dictionary = Rules.resolve(Rules.fresh("hunter-1"), "sword_and_shield")
	check(float(kit.chain[0].windup) > float(sword.chain[0].windup) * 1.5,
		"the first swing is slow (%.2f vs %.2f s)" % [float(kit.chain[0].windup), float(sword.chain[0].windup)])
	check(float(kit.chain[2].stagger) > float(sword.chain[2].stagger),
		"the chain finisher staggers harder (%.0f vs %.0f)" % [float(kit.chain[2].stagger), float(sword.chain[2].stagger)])
	var ult: Dictionary = kit.ultimate
	check(float(ult.damage) > 200.0, "the ultimate lands like a meteor (%.0f)" % float(ult.damage))


func test_a_hammer_hunter_staggers_the_bristleback_sooner() -> void:
	# (an integration check of the fantasy: the same hit staggers the boar in fewer swings)
	var p: Dictionary = Rules.fresh("hunter-1")
	var kit: Dictionary = Rules.resolve(p, "crusher")
	var sword: Dictionary = Rules.resolve(Rules.fresh("hunter-1"), "sword_and_shield")
	var monster: Dictionary = Registry.monster("bristleback")
	var hammer_hits: float = float(monster.stagger_threshold) / float(kit.chain[0].stagger)
	var sword_hits: float = float(monster.stagger_threshold) / float(sword.chain[0].stagger)
	check(hammer_hits < sword_hits, "a boar staggers in %.1f hammer swings vs %.1f sword slashes" % [hammer_hits, sword_hits])
