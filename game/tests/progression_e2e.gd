extends "res://tests/bot_hunt.gd"
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL "+message)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	progress_test_path = args[0]
	if DisplayServer.get_name() != "headless": progress_capture_dir = args[1]
	var store := preload("res://network/local_progression_store.gd").new(progress_test_path)
	if not args.has("--verify"):
		var result := await _hunt(root.get_node("Controls"),&"skilled",7)
		check(result.result == &"won","real Controls-driven hunt won")
		check(result.profile.wins == 1 and result.profile.essences.has("rampage"),"actual authority events earned rewards")
		var p: Dictionary = store.load_profile().profile
		var adapter := preload("res://network/hunt_progression.gd").new(store,p)
		adapter.hunt = p.hunts.keys()[0]
		adapter.monster = p.hunts[adapter.hunt].monster
		adapter.carve()
		check(adapter.error == "","victory carve saved")
		var launcher: Node = load("res://client/launcher.tscn").instantiate()
		launcher.profile_path = progress_test_path
		root.add_child(launcher)
		await process_frame
		launcher.recipe_picker.select(launcher.recipe_ids.find("bristleback_helm"))
		launcher.craft()
		launcher.equip()
		check(launcher.profile.equipped.has("helm"),"Forge crafts and equips owned helm")
		launcher.mutate("essence",{"id":"rampage"})
		# (after a refused save a picker can be empty: its buttons must say so, not crash on index -1)
		var before_rev: int = launcher.profile.revision
		for picker_node in [launcher.essence_picker, launcher.recipe_picker, launcher.item_picker]:
			picker_node.clear()
		check(launcher.picked(launcher.essence_picker, launcher.essence_ids) == -1, "an empty essence list selects nothing")
		launcher.craft()
		launcher.equip()
		check(launcher.profile.revision == before_rev and launcher.status.text == "Nothing selected.",
			"empty pickers save nothing and say so (no crash)")
		launcher.refresh()
		# the home screen's one-tap weapon upgrade, on the same save: crafts the next weapon and wears it
		var plan := preload("res://client/ui/upgrade_plan.gd")
		var w0: int = plan.weapon_level(launcher.profile, "sword_and_shield")
		launcher.upgrade("weapon")
		check(plan.weapon_level(launcher.profile, "sword_and_shield") == w0 + 1 and launcher.profile.equipped.has("weapon"),
			"one tap upgrades and equips the weapon (%s)" % launcher.status.text)
		check(launcher.profile.equipped.has("helm"), "and keeps the helm on")
		if not DisplayServer.get_name() == "headless":
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(args[1]+"/forge.png")
		launcher.queue_free()
		await process_frame
	var main: Node = load("res://client/main.tscn").instantiate()
	main.progress_path = progress_test_path
	main.seed_value = 7
	root.add_child(main)
	await physics_frame
	check(main.hunter.combat.max_hp == 162,"saved helm changes actual combat max HP on relaunch")
	check(main.hunter.combat.kit.shield_charge.stagger > preload("res://content/content_registry.gd").weapon("sword_and_shield").shield_charge.stagger,"saved essence changes actual charge")
	check(is_equal_approx(main.hunter.combat.dodges.recharge,float(preload("res://content/content_registry.gd").weapon("sword_and_shield").dodge.recharge)+0.4),"saved essence recharge in actual combat")
	main.return_to_selection()
	await process_frame
	await process_frame
	for node in root.get_children():
		if node.get_script() in [load("res://client/launcher.gd"), load("res://client/town/town.gd")]: node.queue_free()
	await process_frame
	print("Progression actual hunt/Forge/relaunch: %d failed" % failures)
	quit(0 if failures == 0 else 1)
