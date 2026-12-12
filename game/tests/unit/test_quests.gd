extends "res://tests/test_case.gd"
## Daily quests: three goals that refresh with the date (win hunts, break parts, win under the
## trial), claimed for bonus materials. Sim-pure: the finish rolls the day and counts; a claim pays.

const Quests := preload("res://content/quests.gd")
const Rules := preload("res://simulation/progression_rules.gd")

const DAY := "2026-12-02"


func _begin(p: Dictionary, id: String) -> Dictionary:
	return Rules.apply(p, id + ":begin", "begin", {hunt = id, monster = id + ":monster-1",
		species = "bristleback", weapon = "sword_and_shield", tier = "", trial = "swift"})


func _part(p: Dictionary, id: String, part: String) -> Dictionary:
	return Rules.apply(p, id + ":part:" + part, "part", {hunt = id, monster = id + ":monster-1", part = part})


func _win(p: Dictionary, id: String) -> Dictionary:
	var r := _begin(p, id)
	if not r.ok: return r
	r = _part(r.profile, id, "tusks")
	if not r.ok: return r
	return Rules.apply(r.profile, id + ":finish", "finish", {hunt = id, result = "won", ticks = 100, roll = 3, date = DAY})


func test_the_quest_data_is_sane() -> void:
	for id in Quests.QUESTS:
		var q: Dictionary = Quests.QUESTS[id]
		check(int(q.goal) >= 1, "%s: a goal of at least one" % id)
		check(q.text is String and not q.text.is_empty(), "%s: a line of text" % id)


func test_a_win_counts_and_the_day_rolls() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	var r := _win(p, "h1")
	check(r.ok, "the hunt completes (%s)" % r.get("reason", ""))
	var q: Dictionary = r.profile.quests
	check_eq(q.date, DAY, "the finish stamped today")
	check_eq(int(q.wins), 1, "the win counted")
	check_eq(q.wins_species, "bristleback", "the win's species is stored for the reward")
	check_eq(int(q.trial), 1, "the trial win counted (the hunt began under swift)")
	check_eq(int(q.parts), 1, "the broken part counted")


func test_a_claim_pays_and_cannot_pay_twice() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	var r := _win(_win(p, "h1").profile, "h2")
	check_eq(int(r.profile.quests.wins), 2, "two wins completed the quest")
	r = Rules.apply(r.profile, "q1", "claim", {quest = "wins", date = DAY})
	check(r.ok, "a completed quest claims (%s)" % r.get("reason", ""))
	var loot: Dictionary = r.get("receipt", {}).get("rewards", {})
	check(int(loot.get("bristleback_common", 0)) >= 1, "the claim paid common material (%s)" % str(loot))
	var again: Dictionary = Rules.apply(r.profile, "q1", "claim", {quest = "wins", date = DAY})
	check(again.get("retry", false), "the same claim replays its receipt")
	var second: Dictionary = Rules.apply(r.profile, "q2", "claim", {quest = "wins", date = DAY})
	check(not second.ok, "a second claim of the same quest is refused")


func test_an_unfinished_or_stale_claim_is_refused() -> void:
	var p: Dictionary = Rules.fresh("hunter-1")
	var r: Dictionary = Rules.apply(p, "q1", "claim", {quest = "wins", date = DAY})
	check(not r.ok, "claiming with no progress is refused")
	var old: Dictionary = Rules.fresh("hunter-1")
	old.quests.wins = int(Quests.QUESTS.wins.goal)
	old.quests.wins_species = "bristleback"
	old.quests.date = "2026-11-01"
	r = Rules.apply(old, "q1", "claim", {quest = "wins", date = DAY})
	check(not r.ok, "claiming against another day's progress is refused")


func test_old_saves_and_old_finishes_still_work() -> void:
	var raw: Dictionary = Rules.fresh("hunter-1")
	raw.erase("quests")
	raw.erase("adventure")
	raw.schema = 2
	var loaded: Dictionary = Rules.migrate(raw)
	check(loaded.ok, "a schema-2 save migrates (%s)" % loaded.get("reason", ""))
	check(loaded.profile.quests.date == "", "the migrated quests start empty")
	var p: Dictionary = Rules.fresh("hunter-1")
	var r := _begin(p, "h1")
	# (an old client's finish has no date field: the hunt still finishes, it just counts for no day)
	var legacy: Dictionary = Rules.apply(r.profile, "h1:finish", "finish", {hunt = "h1", result = "won", ticks = 100, roll = 3})
	check(legacy.ok, "an old finish payload still works (%s)" % legacy.get("reason", ""))
	check_eq(int(legacy.profile.quests.wins), 0, "an undated finish counts for no day")
