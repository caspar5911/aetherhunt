extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	var main: Node = load("res://client/main.tscn").instantiate()
	main.seed_value = 7
	main.species_id = "bogfrog"
	main.tier_id = ""
	root.add_child(main)
	main.controller.sim.monster.paused = true
	main.hunter.global_position = Vector3(main.controller.sim.monster.pos.x, 0.2, main.controller.sim.monster.pos.y + 6.0)
	for i in 25:
		await physics_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/verification"))
	img.save_png(ProjectSettings.globalize_path("res://../build/verification/bogfrog.png"))
	print("saved alpha")
	quit(0)
