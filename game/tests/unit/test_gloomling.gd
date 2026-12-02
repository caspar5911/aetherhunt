extends "res://tests/test_case.gd"
## The Gloomling: a fourth species (bouncing blue imp) with its own attacks, parts, materials and essence.

const Registry := preload("res://content/content_registry.gd")
const Gloomling := preload("res://content/gloomling.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")


func test_gloomling_data_is_fair_and_valid() -> void:
	check_eq(Gloomling.problems(), [] as Array[String], "Gloomling data problems")
	var d: Dictionary = Registry.monster("gloomling")
	check_eq(Registry.monster_errors(d), [] as Array[String], "passes the species checks")
	check_eq(Registry.tier_errors(d), [] as Array[String], "passes the tier checks")
	for name in d.attacks:
		check(float(d.attacks[name].windup) >= 0.5, "%s: the wind-up is readable (%.2f s)" % [name, d.attacks[name].windup])
	var a: Dictionary = Registry.monster("gloomling", "alpha")
	check_eq(Registry.monster_errors(a), [] as Array[String], "the Alpha passes the species checks")
	check_eq(Registry.monster_errors(Registry.monster("gloomling", "elder")), [] as Array[String], "the Elder passes the species checks")


func test_the_registry_and_recipes_know_the_gloomling() -> void:
	check("gloomling" in Registry.SPECIES, "the registry lists the species")
	check("gloomling" in Content.SPECIES, "progression content lists the species")
	check(Content.recipes().has("gloomling_helm"), "its materials craft gear")
	check(Content.recipes()["gloomling_aether_staff"].cost.has("gloomling_common"), "a weapon costs gloomling loot")


func test_gloomling_loot_saves_and_the_gate_is_three_wins() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	p.inventory["gloomling_common"] = 2
	p.inventory["gloomling_part"] = 1
	check(Rules.valid(p), "a profile holding gloomling loot is valid")
	check_eq(int(Content.RANK_GATES.get("gloomling", 0)), 3, "the Gloomling opens after three wins")
	var r: Dictionary = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1", species = "gloomling", weapon = "sword_and_shield", tier = ""})
	check_eq(r.get("reason", ""), "rank_gate", "a fresh hunter cannot hunt the Gloomling yet")
	p.wins = 3
	p.rank = 2
	r = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1", species = "gloomling", weapon = "sword_and_shield", tier = ""})
	check(r.ok, "a three-win hunter may hunt the Gloomling (%s)" % r.get("reason", ""))


func test_the_spite_essence_charges_the_ultimate_on_perfects() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	p.essences = ["spite"]
	p.essence = "spite"
	var kit: Dictionary = Rules.resolve(p, "sword_and_shield")
	check(not kit.is_empty(), "the kit resolves")
	check(float(kit.ultimate.per_perfect) > 15.0,
		"perfect dodges charge the ultimate faster with spite (%.1f vs 15.0)" % float(kit.ultimate.per_perfect))
	var plain: Dictionary = Rules.resolve(Rules.fresh("hunter-1"), "sword_and_shield")
	check_near(float(plain.ultimate.per_perfect), 15.0, 0.001, "without spite it stays at the base rate")
