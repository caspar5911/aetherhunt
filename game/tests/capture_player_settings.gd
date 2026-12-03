extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../build/verification/"+name+".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if root.get_texture().get_image().save_png(path)!=OK:quit(1)
	print("Saved ",path)
func run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var menu: Node=load("res://client/launcher.tscn").instantiate()
	menu.profile_path=OS.get_user_data_dir().path_join("capture-quality-menu-profile.json")
	root.add_child(menu)
	for i in 5:await process_frame
	menu.player_settings_panel.open_panel()
	for i in 4:await process_frame
	await shot("quality-settings-menu")
	menu.player_settings_panel.close_panel()
	menu.queue_free()
	for i in 3:await process_frame
	var hunt: Node=load("res://client/main.tscn").instantiate()
	hunt.seed_value=7
	root.add_child(hunt)
	for i in 10:await process_frame
	hunt.get_node("UI/PlayerSettingsButton").pressed.emit()
	for i in 4:await process_frame
	await shot("quality-settings-hunt")
	hunt.get_node("UI/PlayerSettingsPanel").close_panel()
	hunt.queue_free()
	for i in 4:await process_frame
	quit(0)
