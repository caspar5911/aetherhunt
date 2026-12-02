extends "res://tests/test_case.gd"
## The Sporeling: a sixth species (fungal tyrant) with its own attacks, parts, materials and essence.

const Registry := preload("res://content/content_registry.gd")
const Sporeling := preload("res://content/sporeling.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")


func test_sporeling_data_is_fair_and_valid() -> void:
	check_eq(Sporeling.problems(), [] as Array[String], "Sporeling data problems")
	var d: Dictionary = Registry.monster("sporeling")
	check_eq(Registry.monster_errors(d), [] as Array[String], "passes the species checks")
	check_eq(Registry.tier_errors(d), [] as Array[String], "passes the tier checks")
	for name in d.attacks:
		check(float(d.attacks[name].windup) >= 0.5, "%s: the wind-up is readable (%.2f s)" % [name, d.attacks[name].windup])
	for tier in ["alpha", "elder"]:
		check_eq(Registry.monster_errors(Registry.monster("sporeling", tier)), [] as Array[String], "the %s passes the species checks" % tier)


func test_the_registry_and_recipes_know_the_sporeling() -> void:
	check("sporeling" in Registry.SPECIES, "the registry lists the species")
	check("sporeling" in Content.SPECIES, "progression content lists the species")
	check(Content.recipes().has("sporeling_body"), "its materials craft gear")
	check(Content.recipes()["sporeling_sword_and_shield"].cost.has("sporeling_common"), "a weapon costs sporeling loot")


func test_sporeling_loot_saves_and_the_gate_is_five_wins() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	p.inventory["sporeling_common"] = 2
	p.inventory["sporeling_part"] = 1
	check(Rules.valid(p), "a profile holding sporeling loot is valid")
	check_eq(int(Content.RANK_GATES.get("sporeling", 0)), 5, "the Sporeling opens after five wins")
	var r: Dictionary = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1", species = "sporeling", weapon = "sword_and_shield", tier = "", trial = ""})
	check_eq(r.get("reason", ""), "rank_gate", "a fresh hunter cannot hunt the Sporeling yet")
	p.wins = 5
	p.rank = 2
	r = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1", species = "sporeling", weapon = "sword_and_shield", tier = "", trial = ""})
	check(r.ok, "a five-win hunter may hunt the Sporeling (%s)" % r.get("reason", ""))


func test_the_rot_essence_eases_the_skill_cooldowns() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	p.essences = ["rot"]
	p.essence = "rot"
	var kit: Dictionary = Rules.resolve(p, "sword_and_shield")
	check(not kit.is_empty(), "the kit resolves")
	var plain: Dictionary = Rules.resolve(Rules.fresh("hunter-1"), "sword_and_shield")
	check(float(kit.cleave.cooldown) < float(plain.cleave.cooldown),
		"rot eases the first skill's cooldown (%.2f vs %.2f)" % [float(kit.cleave.cooldown), float(plain.cleave.cooldown)])
