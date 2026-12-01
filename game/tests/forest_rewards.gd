extends "res://tests/bot_hunt.gd"
## The default player path since v0.3.0-mf3: a saved (non-training) hunt in the Emerald Forest, won by the skilled bot
## through Controls, must save the win and the materials, exactly as in the clearing.
## Usage: godot --headless --fixed-fps 60 --path game -s res://tests/forest_rewards.gd -- world=emerald_forest

var failures := 0


func check(ok: bool, message: String) -> void:
	print(("ok   " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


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
