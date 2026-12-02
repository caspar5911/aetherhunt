extends "res://tests/test_case.gd"
## The Marksman: a third weapon kit — a long-range rifle hero in the marksman
## archetype (big per-shot damage, the longest reach, no guard, a mobility roll).

const Registry := preload("res://content/content_registry.gd")
const Marksman := preload("res://content/marksman.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")


func test_marksman_data_is_valid() -> void:
	var d: Dictionary = Registry.weapon("marksman")
	check(not d.is_empty(), "the registry knows the kit")
	check_eq(Registry.weapon_errors(d), [] as Array[String], "passes the weapon checks")
	check(d.get("guard_enabled", true) == false, "no guard: a marksman must keep her distance, not tank")
	check(float(d.basic_reach) > 13.0, "her reach tops the staff's 13 m (%.1f m)" % float(d.basic_reach))


func test_the_registry_and_the_recipes_list_her() -> void:
	check("marksman" in Registry.WEAPON_IDS, "the registry lists the kit")
	check(Content.recipes().has("bristleback_marksman"), "gear recipes cover the kit")
	check(Content.recipes().has("emberwing_marksman_2"), "upgraded gear covers the kit too")


func test_her_kit_resolves_with_gear_and_essence() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	var kit: Dictionary = Rules.resolve(p, "marksman")
	check(not kit.is_empty(), "the kit resolves")
	check_eq(int(kit.hunter_hp), 130, "she is squishier than the sword's 150")
	var rifle: Dictionary = kit.chain[0]
	check_eq(rifle.family, &"projectile", "her basic shots fly")
	var ult: Dictionary = kit.ultimate
	check(ult.family == &"delayed" and float(ult.damage) >= 220.0,
		"her ultimate is a heavy delayed strike (%.0f damage)" % float(ult.damage))
