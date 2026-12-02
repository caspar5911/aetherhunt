extends "res://tests/test_case.gd"
## Monster tier variants (the Alpha hunt): pure data transforms over a species definition.

const Registry := preload("res://content/content_registry.gd")
const Bristleback := preload("res://content/bristleback.gd")


func test_standard_tier_is_the_untouched_species() -> void:
	var base: Dictionary = Registry.monster("bristleback")
	check_eq(base.hp, float(Bristleback.DATA.hp), "no tier: the raw species data")
	check_eq(Registry.monster("bristleback", "standard").hp, float(Bristleback.DATA.hp), "the standard tier changes nothing")


func test_alpha_scales_the_fight_and_is_deterministic() -> void:
	var base: Dictionary = Registry.monster("bristleback")
	var a: Dictionary = Registry.monster("bristleback", "alpha")
	check(a.hp > base.hp, "the Alpha has more health (%.0f vs %.0f)" % [a.hp, base.hp])
	check(a.stagger_threshold > base.stagger_threshold, "and more stagger threshold")
	check(a.walk_speed > base.walk_speed, "and walks faster")
	var charge: Dictionary = a.attacks.charge
	check(charge.damage > float(base.attacks.charge.damage), "and hits harder")
	check(charge.windup < float(base.attacks.charge.windup), "and acts sooner")
	check_eq(a.name, "Alpha Bristleback", "the name says which tier it is")
	check(a.get("tint") != null, "the view gets a tint")
	var again: Dictionary = Registry.monster("bristleback", "alpha")
	check_eq(again.hp, a.hp, "the same tier always produces the same monster (deterministic)")
	check_eq(Registry.monster("moss_golem", "alpha").name, "Alpha Moss Golem", "every species has an Alpha")


func test_alpha_stays_readable_and_valid() -> void:
	for species in ["bristleback", "moss_golem"]:
		var a: Dictionary = Registry.monster(species, "alpha")
		for name in a.attacks:
			var attack: Dictionary = a.attacks[name]
			check(float(attack.windup) >= 0.5, "%s alpha %s: the wind-up stays readable (%.2f s)" % [species, name, attack.windup])
		check_eq(Registry.monster_errors(a), [] as Array[String], "%s alpha passes the species checks" % species)
		check_eq(Registry.tier_errors(a), [] as Array[String], "%s alpha passes the tier checks" % species)
	var issues: Array = Registry.validate()
	check_eq(issues, [] as Array, "the whole registry (all tiers) validates: %s" % str(issues))


func test_unknown_tier_or_species_is_empty() -> void:
	check_eq(Registry.monster("bristleback", "legendary"), {} as Dictionary, "an unknown tier is empty, not a silent standard hunt")
	check_eq(Registry.monster("dragon", "alpha"), {} as Dictionary, "an unknown species stays empty")


func test_the_elder_tier_sits_above_the_alpha() -> void:
	var a: Dictionary = Registry.monster("bristleback", "alpha")
	var e: Dictionary = Registry.monster("bristleback", "elder")
	check(e.hp > a.hp, "the Elder is tougher than the Alpha (%.0f vs %.0f)" % [e.hp, a.hp])
	check(float(e.attacks.charge.damage) > float(a.attacks.charge.damage), "and hits harder than the Alpha")
	check_eq(e.name, "Elder Bristleback", "the name says which tier it is")
	check(e.get("tint") != null and e.tint != a.tint, "and wears its own colour")
	check_eq(Registry.tier_errors(e), [] as Array[String], "it passes the tier checks")
	for name in e.attacks:
		check(float(e.attacks[name].windup) >= 0.5, "elder %s: the wind-up stays readable (%.2f s)" % [name, e.attacks[name].windup])
	var again: Dictionary = Registry.monster("moss_golem", "elder")
	check_eq(again.name, "Elder Moss Golem", "every species has an Elder")
	check_eq(Registry.monster_errors(again), [] as Array[String], "the Elder Golem passes the species checks")


func test_tiers_are_gated_by_wins() -> void:
	check_eq(int(Registry.TIER_GATES.get("alpha", 0)), 1, "the Alpha opens after one win")
	check(int(Registry.TIER_GATES.get("elder", 0)) > int(Registry.TIER_GATES.get("alpha", 0)), "the Elder opens later than the Alpha")
	check_eq(int(Registry.TIER_GATES.get("", 0)), 0, "the standard hunt is always open")
