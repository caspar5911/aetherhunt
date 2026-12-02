extends "res://tests/test_case.gd"
## Alpha hunts pay out better loot: the reducer must record a hunt's tier and reward an Alpha win with double
## commons and a guaranteed rare material. Standard hunts (no tier, the old payloads) keep their exact rewards.

const Rules := preload("res://simulation/progression_rules.gd")
const Registry := preload("res://content/content_registry.gd")


class MemoryStore extends RefCounted:
	var profiles := {}
	func load_owner(owner: String) -> Dictionary:
		return {"ok":true,"profile":profiles.get(owner, Rules.fresh(owner)).duplicate(true)}
	func transact(p: Dictionary, op: String, type: String, payload: Dictionary) -> Dictionary:
		var r: Dictionary = Rules.apply(p, op, type, payload)
		if r.ok:
			profiles[p.owner] = r.profile.duplicate(true)
		return r


func _won_profile(tier: String, with_tier_field: bool = true) -> Dictionary:
	var store := MemoryStore.new()
	var owner_profile: Dictionary = Rules.fresh("hunter-1")
	owner_profile.wins = int(Registry.TIER_GATES.get(tier, 0)) # (the tier's gate, 0 for standard)
	owner_profile.rank = 2 if owner_profile.wins >= 1 else 1
	var prog := preload("res://network/hunt_progression.gd").new(store, owner_profile)
	if with_tier_field:
		check(prog.begin("hunt-1", "bristleback", "sword_and_shield", false, tier), "the %s hunt begins (%s)" % [tier if tier != "" else "standard", prog.error])
	else:
		check(prog.begin("hunt-1", "bristleback", "sword_and_shield"), "an old-style begin without a tier still works")
	prog.observe({type = &"part_broken", part = &"tusks", first_break = true}, 100)
	prog.finish("won", 600)
	check(prog.error.is_empty(), "the hunt saves cleanly (%s)" % prog.error)
	return prog.profile


func test_an_elder_win_pays_triple_commons_and_two_rares_and_is_gated() -> void:
	var store := MemoryStore.new()
	var prog := preload("res://network/hunt_progression.gd").new(store, Rules.fresh("hunter-1"))
	check(not prog.begin("hunt-1", "bristleback", "sword_and_shield", false, "elder"),
		"a fresh hunter cannot hunt the Elder tier yet")
	check_eq(prog.error, "rank_gate", "with the rank-gate reason")
	var p2: Dictionary = Rules.fresh("hunter-1")
	p2.wins = 5
	p2.rank = 2
	var prog2 := preload("res://network/hunt_progression.gd").new(store, p2)
	check(prog2.begin("hunt-1", "bristleback", "sword_and_shield", false, "elder"), "a five-win hunter may hunt the Elder")
	prog2.observe({type = &"part_broken", part = &"tusks", first_break = true}, 100)
	prog2.finish("won", 600)
	check(prog2.error.is_empty(), "the Elder hunt saves (%s)" % prog2.error)
	check_eq(int(prog2.profile.inventory.get("bristleback_common", 0)), 9, "an Elder win grants triple commons (3+6)")
	check(int(prog2.profile.inventory.get("bristleback_rare", 0)) >= 2, "and at least two rare materials")


func test_an_alpha_win_pays_double_commons_and_a_guaranteed_rare() -> void:
	var p := _won_profile("alpha")
	var inv: Dictionary = p.inventory
	check_eq(int(inv.get("bristleback_common", 0)), 6, "an Alpha win grants double commons (3+3 win bonus)")
	check_eq(int(inv.get("bristleback_part", 0)), 2, "the broken part and the win each grant a part material (as before)")
	check(int(inv.get("bristleback_rare", 0)) >= 1, "an Alpha win always grants a rare material")
	check_eq(int(p.last_rewards.get("bristleback_rare", 0)), 1, "and the reward view shows it")


func test_a_standard_win_keeps_its_rewards() -> void:
	var p := _won_profile("")
	var inv: Dictionary = p.inventory
	check_eq(int(inv.get("bristleback_common", 0)), 3, "a standard win grants three commons")
	check_eq(int(inv.get("bristleback_rare", 0)), 0, "no guaranteed rare (this hunt's roll did not win one)")
	check_eq(int(inv.get("bristleback_part", 0)), 2, "the broken part and the win each grant a part material (as before)")


func test_old_payloads_without_a_tier_still_work() -> void:
	var p := _won_profile("", false)
	check_eq(int(p.inventory.get("bristleback_common", 0)), 3, "a begin without a tier field behaves as a standard hunt")


func test_an_unknown_tier_is_refused() -> void:
	var store := MemoryStore.new()
	var prog := preload("res://network/hunt_progression.gd").new(store, Rules.fresh("hunter-1"))
	check(not prog.begin("hunt-1", "bristleback", "sword_and_shield", false, "legendary"),
		"a tier the game does not know is refused at begin")
	check(prog.error != "", "with an error for the player")
