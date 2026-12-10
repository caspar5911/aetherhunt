extends SceneTree
## Rendered captures of Mossbrook for visual review (needs a display: run without --headless).
## Usage: godot --path game --rendering-driver opengl3 -s res://tests/capture_town.gd [-- mobile]
## Saves build/verification/town-*.png.


func _initialize() -> void:
	run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../build/verification/town-" + label + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if root.get_texture().get_image().save_png(path) != OK:
		quit(1)
	print("Saved ", path)


func place(town: Node, at: Vector2, turn := 0.0) -> void:
	town.hunter.global_position = Vector3(at.x, 0.2, at.y)
	town.hunter.velocity = Vector3.ZERO
	town.hunter.rotation.y = turn
	town.camera._place(1.0)
	await frames(50)
	town._process(0.0)


func run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root, Vector2i(1280, 720))
	var path := "/tmp/aetherhunt-town-capture.json"
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	var town: Node = load("res://client/town/town.tscn").instantiate()
	town.profile_path = path
	root.add_child(town)
	await frames(30)
	await shot("arrival")
	await place(town, Vector2(0, 4.5), PI)
	await shot("plaza")
	await place(town, Vector2(-7.5, -1.5), -PI / 2)
	await shot("forge")
	await place(town, Vector2(7.5, -0.5), PI / 2)
	await shot("hall")
	await place(town, Vector2(-1, 6.5), PI)
	await shot("yard")
	town.camera.zoom = town.camera.max_zoom
	await place(town, Vector2(0, 3.0))
	await shot("wide")
	town.camera.zoom = 1.0
	await place(town, Vector2(-7.5, -1.5))
	town.talk()
	await frames(20)
	await shot("forge-menu")
	quit(0)
