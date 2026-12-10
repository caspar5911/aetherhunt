extends SceneTree
## Mossbrook (client/town/town.tscn), the hub between hunts, driven as a player would:
## arrive at the gate, TALK opens the right page, the overlay owns input while open, the wall holds,
## HUNT replaces the town with a hunt, Home and Upgrade gear come back to the town, and a broken save
## opens the preparation screen (Recover backup) straight away.

const Local := preload("res://network/local_progression_store.gd")
const Layout := preload("res://client/town/town_layout.gd")
var failed := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL " + label)


func _initialize() -> void:
	run.call_deferred()


func frames(count: int = 1) -> void:
	for i in count:
		await process_frame


func physics(count: int) -> void:
	for i in count:
		await physics_frame


func of_script(path: String) -> Array:
	return root.get_children().filter(func(n): return n.get_script() == load(path))


func make_town(path: String, page: String = "") -> Node:
	var town: Node = load("res://client/town/town.tscn").instantiate()
	town.profile_path = path
	town.open_page = page
	root.add_child(town)
	await frames(3)
	return town


func run() -> void:
	var path := "/tmp/aetherhunt-town-" + Crypto.new().generate_random_bytes(8).hex_encode() + ".json"
	var town: Node = await make_town(path)
	check(not town.profile.is_empty(), "a new player gets a fresh profile")
	check(town.npcs.size() == 4 and town.villagers.size() == 4, "four townsfolk to talk to and four villagers")
	check(get_nodes_in_group(&"hunters").size() == 1, "only the hunter joins the hunters group (NPCs are not hunters)")
	check(town.camera.current, "the town camera is live")
	check(town.overlay == null, "a healthy save starts in the town itself")
	# arrival: the Hunt Master is right there
	town._process(0.0)
	check(town.talk_button.visible and town.talk_button.text.begins_with("HUNT"), "arrival shows TALK for the next hunt")
	# walk: the joystick moves the hunter
	var start: Vector3 = town.hunter.global_position
	root.get_node("Controls").touch_move = Vector2(0, 1)
	await physics(40)
	root.get_node("Controls").touch_move = Vector2.ZERO
	check(town.hunter.global_position.z > start.z + 2.0, "the joystick walks the hunter through town")
	town._process(0.0)
	check(not town.talk_button.visible, "walking away hides TALK")
	# the wall holds (walk south into it for a long time)
	town.hunter.global_position = Vector3(5, 0.2, 14)
	root.get_node("Controls").touch_move = Vector2(0.3, 1)
	await physics(240)
	root.get_node("Controls").touch_move = Vector2.ZERO
	var p: Vector3 = town.hunter.global_position
	check(Vector2(p.x, p.z).length() < Layout.RADIUS, "the town wall holds")
	check(p.y > -1.0, "the ground holds")
	# the Smith: TALK opens the Forge
	town.hunter.global_position = Vector3(-7.5, 0.2, -1.5)
	await physics(2)
	town._process(0.0)
	check(town.talk_button.visible and town.talk_button.text.begins_with("FORGE"), "beside the Smith, TALK says Forge")
	town.talk_button.pressed.emit()
	await frames(2)
	check(town.overlay != null and town.overlay._home_page == "forge", "talking to the Smith opens the Forge page")
	check(not town.touch.is_processing_input() and not town.touch.visible, "the town's joystick is off under the menu")
	# a left-half touch on the menu must not start the town's joystick behind it
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = Vector2(120, root.get_visible_rect().size.y * 0.6)
	root.push_input(t, true)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = t.position + Vector2(60, 0)
	root.push_input(d, true)
	await physics(10)
	check(root.get_node("Controls").touch_move == Vector2.ZERO and town.touch._stick_finger == -1, "menu touches never move the hunter")
	t.pressed = false
	root.push_input(t, true)
	var town_button: Button = town.overlay.find_child("TownButton", true, false)
	check(town_button != null, "the menu has a Town button")
	town_button.pressed.emit()
	await frames(2)
	check(town.overlay == null and town.touch.is_processing_input() and town.touch.visible, "Town closes the menu and the joystick works again")
	# the Elder and the Trainer open their pages
	for id in ["elder", "trainer"]:
		var entry := Layout.npc(id)
		town.hunter.global_position = Vector3(entry.at.x, 0.2, entry.at.y + 1.6)
		town.hunter.global_position.x += 1.2 if id == "elder" else 0.0
		await physics(2)
		town._process(0.0)
		town.talk()
		await frames(2)
		check(town.overlay != null and town.overlay._home_page == entry.page, "%s opens the %s page" % [entry.name, entry.page])
		if town.overlay != null:
			town.overlay.closed.emit()
			await frames(2)
	# the Hunt Master: HUNT replaces the town with the hunt
	town.hunter.global_position = Vector3(Layout.SPAWN.x, 0.2, Layout.SPAWN.y)
	await physics(2)
	town._process(0.0)
	town.talk()
	await frames(2)
	check(town.overlay != null and town.overlay._home_page == "target", "the Hunt Master opens the target page")
	town.overlay.start_hunt()
	await frames(4)
	var hunts := of_script("res://client/main.gd")
	check(hunts.size() == 1 and of_script("res://client/town/town.gd").is_empty(), "HUNT replaces the whole town with the hunt")
	if hunts.size() == 1:
		var hunt: Node = hunts[0]
		check(hunt.world_id == "emerald_forest" and hunt.progress_path == path, "the hunt keeps the town's save and goes to the forest")
		hunt.return_to_selection()
		await frames(4)
		var towns := of_script("res://client/town/town.gd")
		check(towns.size() == 1 and of_script("res://client/main.gd").is_empty(), "Home comes back to the town")
		if towns.size() == 1:
			check(towns[0].overlay == null, "and arrives in the town, not a menu")
			var back: Vector3 = towns[0].hunter.global_position
			check(Vector2(back.x, back.z).distance_to(Layout.SPAWN) < 0.5, "at the gate, by the Hunt Master")
			towns[0].queue_free()
	await frames(2)
	# Upgrade gear arrives by the Smith with the Forge open
	town = await make_town(path, "forge")
	check(town.overlay != null and town.overlay._home_page == "forge" and town.overlay.focus_upgrades, "Upgrade gear opens the Forge in town")
	var at: Vector3 = town.hunter.global_position
	check(Vector2(at.x, at.z).distance_to(Layout.SPAWN_FROM_FORGE) < 0.5, "beside the Smith")
	town.queue_free()
	await frames(2)
	# an unfinished hunt opens the preparation screen at once (Close unfinished hunt lives there)
	var store := Local.new(path)
	var saved: Dictionary = store.load_profile()
	var unfinished: Dictionary = saved.profile.duplicate(true)
	unfinished.active = unfinished.hunts.keys()[0] if not unfinished.hunts.is_empty() else ""
	if unfinished.active != "":
		unfinished.hunts[unfinished.active].result = ""
		check(store.save_profile(unfinished) == OK, "fixture: an unfinished hunt saves as a valid profile")
	town = await make_town(path)
	check(unfinished.active != "" and town.overlay != null, "an unfinished hunt opens the menu straight away")
	if town.overlay != null:
		check(town.overlay.abandon_button.visible, "with Close unfinished hunt on screen")
	town.queue_free()
	await frames(2)
	# a broken save opens the preparation screen at once (Recover backup lives there)
	var broken := "/tmp/aetherhunt-town-broken-" + Crypto.new().generate_random_bytes(8).hex_encode() + ".json"
	var f := FileAccess.open(broken, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	town = await make_town(broken)
	check(town.profile.is_empty() and town.overlay != null, "a broken save opens the menu straight away")
	if town.overlay != null:
		check(town.overlay.recover_button.visible, "with Recover backup on screen")
	town.queue_free()
	await frames(2)
	for file in [path, broken]:
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(file + suffix):
				DirAccess.remove_absolute(file + suffix)
	root.get_node("Controls").release_all()
	print("Town scene: %d failed" % failed)
	quit(0 if failed == 0 else 1)
