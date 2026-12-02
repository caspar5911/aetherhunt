extends SceneTree
## Rendered capture of the first screen (loadout and Forge) for visual review. Needs a display.
## Usage: godot --path game --rendering-driver opengl3 -s res://tests/capture_menu.gd

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var menu: Node = load("res://client/launcher.tscn").instantiate()
	menu.profile_path = OS.get_user_data_dir().path_join("capture-menu-profile.json")
	root.add_child(menu)
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../build/verification/menu.png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("Saved ", path)
	# (a second look with loot in the bag, for review only: the profile is not saved)
	menu.profile.inventory = {"bristleback_common": 4, "bristleback_part": 2, "bristleback_rare": 1}
	menu.refresh()
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	path = ProjectSettings.globalize_path("res://../build/verification/menu-loot.png")
	root.get_texture().get_image().save_png(path)
	print("Saved ", path)
	quit(0)
