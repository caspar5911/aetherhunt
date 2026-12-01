extends "res://tests/test_case.gd"
## A hunt's saved operations ("<owner>:<hunt>:begin", ":finish", ":carve", ":part:<part>") and its monster ID must all
## fit the ledger's 100-character limit. If only the begin fitted, the hunt would start, then fail to save its finish
## and stay open for ever (Codex review finding on 38a70e1). Admission must check the longest one.

const Rules := preload("res://simulation/progression_rules.gd")
const HuntProgression := preload("res://network/hunt_progression.gd")
const Session := preload("res://network/authority_session.gd")


class MemoryStore extends RefCounted:
	var profiles := {}
	func load_owner(owner: String) -> Dictionary:
		return {"ok":true,"profile":profiles.get(owner, Rules.fresh(owner)).duplicate(true)}
	func transact(p: Dictionary, op: String, type: String, payload: Dictionary) -> Dictionary:
		var r: Dictionary = Rules.apply(p, op, type, payload)
		if r.ok:
			profiles[p.owner] = r.profile.duplicate(true)
		return r


func test_the_longest_operation_is_checked() -> void:
	var longest := HuntProgression.longest_suffix()
	check(longest.length() > "finish".length(), "the longest suffix is a part break, longer than finish (%s)" % longest)
	var owner := "hunter-1"
	# a hunt ID where the begin operation is exactly 100 characters: it fits, its finish and part breaks do not
	var n := 100 - (owner + "::begin").length()
	var edge := "h".repeat(n)
	check((owner + ":" + edge + ":begin").length() == 100, "fixture: the begin operation is exactly at the limit")
	check(not HuntProgression.scope_fits(owner, edge), "a hunt whose begin fits but whose part breaks do not is refused")
	var ok_id := "h".repeat(100 - (owner + "::").length() - longest.length())
	check(HuntProgression.scope_fits(owner, ok_id), "a hunt whose longest operation is exactly 100 characters is admitted")
	check(not HuntProgression.scope_fits(owner, ""), "an empty hunt ID is refused")


func test_an_admitted_hunt_can_always_finish() -> void:
	var owner := "hunter-1"
	var store := MemoryStore.new()
	var id := "h".repeat(100 - (owner + "::").length() - HuntProgression.longest_suffix().length())
	var prog := HuntProgression.new(store, Rules.fresh(owner))
	check(prog.begin(id, "bristleback", "sword_and_shield"), "the longest admissible hunt begins")
	prog.observe({type = &"part_broken", part = &"tusks", first_break = true}, 100)
	check(prog.error.is_empty(), "its part break saves (%s)" % prog.error)
	prog.finish("won", 200)
	check(prog.error.is_empty() and prog.profile.active == "", "and its finish saves, closing the hunt (%s)" % prog.error)


func test_a_too_long_hunt_never_begins() -> void:
	var owner := "hunter-1"
	var store := MemoryStore.new()
	var edge := "h".repeat(100 - (owner + "::begin").length())
	var prog := HuntProgression.new(store, Rules.fresh(owner))
	check(not prog.begin(edge, "bristleback", "sword_and_shield"), "begin refuses a hunt that could not finish")
	check(prog.profile.active == "" and store.profiles.is_empty(), "nothing is saved: no hunt left open")
