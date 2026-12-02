extends SceneTree
## Rendered captures of the Emerald Forest for visual review (needs a display: run without --headless).
## Usage: godot --path game --rendering-driver opengl3 -s res://tests/capture_forest.gd
## Saves build/verification/forest-*.png.

var Controls: Node


func _initialize() -> void:
	run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../build/verification/forest-" + label + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if root.get_texture().get_image().save_png(path) != OK:
		quit(1)
	print("Saved ", path)


func place(main: Node, at: Vector2) -> void:
	main.hunter.global_position = Vector3(at.x, 0.2, at.y)
	main.hunter.velocity = Vector3.ZERO
	main.camera._place(1.0)
	await frames(40)


func run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	Controls = root.get_node("Controls")
	var main: Node = load("res://client/main.tscn").instantiate()
	main.world_id = "emerald_forest"
	main.seed_value = 7
	root.add_child(main)
	main.controller.sim.monster.paused = true
	await frames(30)
	await shot("1-camp")
	await place(main, Vector2(0, 14))
	await shot("2-meadow")
	await place(main, Vector2(24, -8))
	await shot("3-hollow-monster")
	await place(main, Vector2(2, -38))
	await shot("4-nest")
	# loot on the ground (as after a win): a pile in front of the hunter
	main.loot.spawn(main.hunter.global_position + Vector3(0, 0, -4.5),
		{"bristleback_common": 3, "bristleback_part": 1, "bristleback_rare": 1, "rampage": 1, "carve_bonus": 1}, false)
	await frames(30)
	await shot("5-loot")
	quit(0)
