extends "res://tests/test_case.gd"
## The Bogfrog: a third species (giant bog toad) with its own attacks, parts, materials and essence.

const Registry := preload("res://content/content_registry.gd")
const Bogfrog := preload("res://content/bogfrog.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Content := preload("res://content/progression_content.gd")


func test_bogfrog_data_is_fair_and_valid() -> void:
	check_eq(Bogfrog.problems(), [] as Array[String], "Bogfrog data problems")
	var d: Dictionary = Registry.monster("bogfrog")
	check_eq(Registry.monster_errors(d), [] as Array[String], "passes the species checks")
	check_eq(Registry.tier_errors(d), [] as Array[String], "passes the tier checks")
	for name in d.attacks:
		check(float(d.attacks[name].windup) >= 0.5, "%s: the wind-up is readable (%.2f s)" % [name, d.attacks[name].windup])
	# every species has an Alpha, the Alpha stays valid
	var a: Dictionary = Registry.monster("bogfrog", "alpha")
	check_eq(Registry.monster_errors(a), [] as Array[String], "the Alpha passes the species checks")
	check(a.attacks.charge.windup >= 0.5, "the Alpha's lunge keeps a readable wind-up (%.2f s)" % a.attacks.charge.windup)


func test_the_registry_and_recipes_know_the_bogfrog() -> void:
	check("bogfrog" in Registry.SPECIES, "the registry lists the species")
	check("bogfrog" in Content.SPECIES, "progression content lists the species")
	check(Content.recipes().has("bogfrog_helm"), "its materials craft gear")
	check(Content.recipes()["bogfrog_sword_and_shield"].cost.has("bogfrog_common"), "a weapon costs bogfrog loot")


func test_bogfrog_loot_saves_and_the_gate_is_two_wins() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	p.inventory["bogfrog_common"] = 2
	p.inventory["bogfrog_part"] = 1
	check(Rules.valid(p), "a profile holding bogfrog loot is valid")
	check_eq(int(Content.RANK_GATES.get("bogfrog", 0)), 2, "the Bogfrog opens after two wins")
	var r: Dictionary = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1", species = "bogfrog", weapon = "sword_and_shield", tier = ""})
	check_eq(r.get("reason", ""), "rank_gate", "a fresh hunter cannot hunt the Bogfrog yet")
	p.wins = 2
	p.rank = 2
	r = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1", species = "bogfrog", weapon = "sword_and_shield", tier = ""})
	check(r.ok, "a two-win hunter may hunt the Bogfrog (%s)" % r.get("reason", ""))


func test_the_bounce_essence_lightens_the_dodge() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	p.essences = ["bounce"]
	p.essence = "bounce"
	var kit: Dictionary = Rules.resolve(p, "sword_and_shield")
	check(not kit.is_empty(), "the kit resolves")
	check(float(kit.dodge.recharge) < 1.2, "the dodge recharges faster with bounce (%.2f s vs 1.2 s)" % float(kit.dodge.recharge))
