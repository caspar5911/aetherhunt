extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	var main: Node = load("res://client/main.tscn").instantiate()
	main.seed_value = 7
	main.species_id = "bristleback"
	main.weapon_id = "crusher"
	main.training = true
	root.add_child(main)
	for i in 8: await physics_frame
	main.controller.sim.monster.paused = true
	main.hunter.global_position = Vector3(main.controller.sim.monster.pos.x + 1.8, 0.2, main.controller.sim.monster.pos.y + 2.4)
	for i in 30: await physics_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://../build/verification/crusher.png"))
	print("saved")
	quit()
