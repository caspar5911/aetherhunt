extends SceneTree
## Optional rendered verification, not a phone performance benchmark. Needs a working graphics/display driver.
## godot --path game --rendering-method gl_compatibility --audio-driver Dummy -s res://tests/capture_p1.gd


func _initialize() -> void:
	_run.call_deferred()


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func snapshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../build/verification/%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(path) != OK:
		printerr("Could not capture " + path)
		quit(1)
		return
	print("Saved " + path)


func _run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	await process_frame
	var main: Node = load("res://client/main.tscn").instantiate()
	main.seed_value = 7
	root.add_child(main)
	main.controller.sim.monster.paused = true
	main.hunter.global_position = Vector3(0, 0.2, -3)
	main.hunter.combat.gain_aether(100.0)
	await frames(25)
	await snapshot("01-ultimate-ready")
	var button: Vector2 = main.touch._button_rect(3)[0]
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = button
	down.pressed = true
	root.push_input(down, true)
	var move := InputEventScreenDrag.new()
	move.index = 0
	move.position = button + Vector2(0, -90)
	root.push_input(move, true)
	await frames(4)
	await snapshot("02-ultimate-aim")
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = move.position
	up.pressed = false
	root.push_input(up, true)
	await frames(13)
	await snapshot("03-ultimate-leap")
	await frames(18)
	print("Slam capture: tick %d, shield %.0f, shield_until %d" % [main.controller.sim.tick,
		main.hunter.combat.shield_hp, main.hunter.combat.shield_until])
	await frames(8)
	await snapshot("04-ultimate-slam-shield")
	quit(0)
