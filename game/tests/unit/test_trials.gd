extends "res://tests/test_case.gd"
## Today's Trial: a date-seeded hunt modifier (a fiercer monster that pays extra loot),
## the daily reason to come back. Sim-pure: field overrides plus a loot bonus on a win.

const Trials := preload("res://content/trials.gd")
const Rules := preload("res://simulation/progression_rules.gd")
const Registry := preload("res://content/content_registry.gd")


func test_every_trial_keeps_the_monster_valid() -> void:
	for id in Trials.MODIFIERS:
		var d: Dictionary = Trials.apply(Registry.monster("bristleback"), id)
		check_eq(Registry.monster_errors(d), [] as Array[String], "%s keeps the species checks" % id)
		check(float(d.hp) > 0.0 and float(d.walk_speed) > 0.0, "%s leaves a huntable monster" % id)


func test_the_trial_of_a_day_is_deterministic() -> void:
	var a: String = Trials.for_date("2026-12-02")
	var b: String = Trials.for_date("2026-12-02")
	check_eq(a, b, "the same day gives the same trial")
	check(Trials.MODIFIERS.has(a), "the trial is a real modifier")
	var other: String = Trials.for_date("2026-12-09")
	check(Trials.MODIFIERS.has(other), "another day gives a real modifier too")


func test_the_reducer_records_the_trial_and_pays_the_bonus() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	var r: Dictionary = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1",
		species = "bristleback", weapon = "sword_and_shield", tier = "", trial = "swift"})
	check(r.ok, "a hunt may begin under a trial (%s)" % r.get("reason", ""))
	r = Rules.apply(r.profile, "h1:finish", "finish", {hunt = "h1", result = "won", ticks = 100, roll = 3})
	check(r.ok, "the hunt finishes")
	var loot: Dictionary = r.get("receipt", {}).get("rewards", {})
	check(int(loot.get("bristleback_common", 0)) >= 5,
		"the trial pays its bonus commons (%s)" % str(loot))
	var old: Dictionary = Rules.fresh("hunter-2")
	# (a payload from before the trials had no trial field: it still begins)
	var r2: Dictionary = Rules.apply(old, "h2:begin", "begin", {hunt = "h2", monster = "h2:monster-1",
		species = "bristleback", weapon = "sword_and_shield", tier = ""})
	check(r2.ok, "old payloads without a trial still work")


func test_a_made_up_trial_is_refused() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	var r: Dictionary = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1",
		species = "bristleback", weapon = "sword_and_shield", tier = "", trial = "ten_loot"})
	check(not r.ok, "an unknown trial cannot begin")


func test_the_hunt_record_stays_valid_with_a_trial() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	var r: Dictionary = Rules.apply(p, "h1:begin", "begin", {hunt = "h1", monster = "h1:monster-1",
		species = "bristleback", weapon = "sword_and_shield", tier = "", trial = "armored"})
	check(Rules.valid(r.profile), "a profile holding a trial hunt stays valid")
