extends "res://tests/test_case.gd"
## The Emberwing: a fifth species (flying wyvern) with its own attacks, parts, materials and essence.

const Registry := preload("res://content/content_registry.gd")
const Emberwing := preload("res://content/emberwing.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")


func test_emberwing_data_is_fair_and_valid() -> void:
	check_eq(Emberwing.problems(), [] as Array[String], "Emberwing data problems")
	var d: Dictionary = Registry.monster("emberwing")
	check_eq(Registry.monster_errors(d), [] as Array[String], "passes the species checks")
	check_eq(Registry.tier_errors(d), [] as Array[String], "passes the tier checks")
	for name in d.attacks:
		check(float(d.attacks[name].windup) >= 0.5, "%s: the wind-up is readable (%.2f s)" % [name, d.attacks[name].windup])
	for tier in ["alpha", "elder"]:
		check_eq(Registry.monster_errors(Registry.monster("emberwing", tier)), [] as Array[String], "the %s passes the species checks" % tier)


func test_the_registry_and_recipes_know_the_emberwing() -> void:
	check("emberwing" in Registry.SPECIES, "the registry lists the species")
	check("emberwing" in Content.SPECIES, "progression content lists the species")
	check(Content.recipes().has("emberwing_body"), "its materials craft gear")
	check(Content.recipes()["emberwing_sword_and_shield"].cost.has("emberwing_common"), "a weapon costs emberwing loot")


func test_emberwing_loot_saves_and_the_gate_is_four_wins() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	p.inventory["emberwing_common"] = 2
	p.inventory["emberwing_part"] = 1
	check(Rules.valid(p), "a profile holding emberwing loot is valid")
	check_eq(int(Content.RANK_GATES.get("emberwing", 0)), 4, "the Emberwing opens after four wins")
	var r: Dictionary = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1", species = "emberwing", weapon = "sword_and_shield", tier = ""})
	check_eq(r.get("reason", ""), "rank_gate", "a fresh hunter cannot hunt the Emberwing yet")
	p.wins = 4
	p.rank = 2
	r = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1", species = "emberwing", weapon = "sword_and_shield", tier = ""})
	check(r.ok, "a four-win hunter may hunt the Emberwing (%s)" % r.get("reason", ""))


func test_the_kindle_essence_fills_the_ultimate_faster() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	p.essences = ["kindle"]
	p.essence = "kindle"
	var kit: Dictionary = Rules.resolve(p, "sword_and_shield")
	check(not kit.is_empty(), "the kit resolves")
	check(float(kit.ultimate.per_damage) > 0.05,
		"damage charges the ultimate faster with kindle (%.3f vs 0.05)" % float(kit.ultimate.per_damage))
	var plain: Dictionary = Rules.resolve(Rules.fresh("hunter-1"), "sword_and_shield")
	check_near(float(plain.ultimate.per_damage), 0.05, 0.0001, "without kindle it stays at the base rate")
