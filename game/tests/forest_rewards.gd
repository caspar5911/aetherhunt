extends "res://tests/bot_hunt.gd"
## The default player path since v0.3.0-mf3: a saved (non-training) hunt in the Emerald Forest, won by the skilled bot
## through Controls, must save the win and the materials, exactly as in the clearing.
## Usage: godot --headless --fixed-fps 60 --path game -s res://tests/forest_rewards.gd -- world=emerald_forest

var failures := 0


func check(ok: bool, message: String) -> void:
	print(("ok   " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


## After the win: loot bursts out of the fallen monster, flies to the hunter on its own, claims the carve bonus
## (no Carve button), and the end screen waits until then.
func _after_hunt(main: Node, _stats: Dictionary) -> void:
	if main.controller.sim.result != &"won":
		return
	await physics_frame
	check(main.loot.pending() >= 1, "the fallen monster drops a loot pile on the ground (%d)" % main.loot.pending())
	check(main.hud._result == &"", "the end screen waits while the loot flies in")
	var until := Time.get_ticks_msec() + 5000 # (the end screen's delay is in real time; headless frames run faster)
	while Time.get_ticks_msec() < until and (main.loot.pending() > 0 or main.hud._result == &""):
		await process_frame
	check(main.loot.pending() == 0, "the loot flies into the bag without a button")
	var hunt: Dictionary = main.progression.profile.hunts.get(main.progression.hunt, {})
	check(bool(hunt.get("carved", false)) and main.progression.error == "", "collecting it claims the carve bonus, saved")
	check(main.hud._result == &"won", "then the end screen shows")


func _run() -> void:
	var dir := OS.get_user_data_dir().path_join("forest_rewards_test")
	DirAccess.make_dir_recursive_absolute(dir)
	progress_test_path = dir.path_join("profile-%d.json" % Time.get_ticks_usec())
	var result: Dictionary = await _hunt(root.get_node(^"Controls"), &"skilled", 7)
	check(result.result == &"won", "the skilled bot wins a saved hunt in the forest (%.0f s)" % result.seconds)
	var profile: Dictionary = result.get("profile", {})
	check(not profile.is_empty() and int(profile.get("wins", 0)) == 1, "the win is saved")
	var materials := 0
	for id in profile.get("inventory", {}):
		materials += int(profile.inventory[id])
	check(materials > 0, "materials are saved (%s)" % str(profile.get("inventory", {})))
	check(profile.get("active", "x") == "", "the hunt is closed in the save")
	var store := preload("res://network/local_progression_store.gd").new(progress_test_path)
	var reloaded: Dictionary = store.load_profile()
	check(reloaded.ok and int(reloaded.profile.wins) == 1, "and it is still there after reloading the save file")
	print("Forest rewards: %d failed" % failures)
	quit(0 if failures == 0 else 1)
