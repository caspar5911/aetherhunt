extends SceneTree
var failures := 0
func check(value: bool, label: String) -> void:
	if not value:failures+=1;printerr("FAIL "+label)
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	if not ResourceLoader.exists("res://client/settings/player_preferences.gd") or not ResourceLoader.exists("res://client/ui/player_settings.gd"):
		check(false,"Player settings UI and live preferences must be implemented")
		quit(1)
		return
	var path := "user://test-player-settings-scene.cfg"
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var preferences: Node=load("res://client/settings/player_preferences.gd").new()
	preferences.settings_path=path
	root.add_child(preferences)
	var panel: Control=load("res://client/ui/player_settings.gd").new()
	panel.preference_source=preferences
	panel.pause_game=true
	root.add_child(panel)
	await process_frame
	var controls: Node=root.get_node("Controls")
	controls.press(&"attack")
	panel.open_panel()
	check(not controls.is_held(&"attack"),"Opening settings releases held attacks")
	check(paused,"In-hunt settings pause local play")
	check(panel.visible,"Settings panel opens")
	panel.volume_slider.value=.25
	panel.shake_slider.value=0.0
	panel.flash_toggle.button_pressed=true
	check_eq_values(preferences.values)
	panel.volume_slider.drag_started.emit()
	panel.volume_slider.value=.55
	var during_drag: Dictionary=load("res://client/settings/preferences_store.gd").load_file(path)
	check(is_equal_approx(during_drag.values.volume,.25),"Slider drags apply live without rewriting the file on every step")
	panel.volume_slider.drag_ended.emit(true)
	var after_drag: Dictionary=load("res://client/settings/preferences_store.gd").load_file(path)
	check(is_equal_approx(after_drag.values.volume,.55),"Finishing the drag commits its final value")
	panel.volume_slider.value=.25

	panel.close_button.pressed.emit()
	check(not paused,"Closing settings resumes play")
	check(not panel.visible,"Closing settings hides the modal")
	var loaded: Dictionary=load("res://client/settings/preferences_store.gd").load_file(path)
	check_eq_values(loaded.values)
	# Existing pause ownership must survive a nested settings panel.
	paused=true
	panel.open_panel()
	panel.close_panel()
	check(paused,"Settings does not unpause a pre-existing pause")
	paused=false
	var fx: Node3D=load("res://client/fx/combat_fx.gd").new()
	var camera := Camera3D.new()
	root.add_child(camera)
	fx.camera=camera
	var flash := ColorRect.new()
	root.add_child(flash)
	fx.flash_rect=flash
	root.add_child(fx)
	fx.configure_feedback(1.0,false)
	fx._add_shake(1.0)
	fx._process(.02)
	check(absf(camera.h_offset)+absf(camera.v_offset)>0,"Enabled impact moves the camera")
	fx._edge_flash(Color(1,0,0,.8))
	check(flash.color.a>0.0,"Normal feedback still provides a damage cue")
	fx.configure_feedback(0.0,true)
	check(camera.h_offset==0.0 and camera.v_offset==0.0,"Disabling shake clears the camera immediately")
	fx._edge_flash(Color(1,0,0,.8))
	check(flash.color.a==0.0,"Reduced flashes removes full-screen flashes")
	fx.configure_feedback(1.0,false)
	fx._process(.02)
	check(camera.h_offset==0.0 and camera.v_offset==0.0,"No stale impact returns after re-enabling")
	var hunt: Node3D=load("res://client/main.tscn").instantiate()
	root.add_child(hunt)
	var hunt_settings: Control=hunt.get_node("UI/PlayerSettingsPanel")
	var before: int=hunt.controller.sim.tick
	hunt.get_node("UI/PlayerSettingsButton").grab_focus()
	hunt.get_node("UI/PlayerSettingsButton").pressed.emit()
	await process_frame
	await process_frame
	check(hunt.controller.sim.tick==before,"Opening settings freezes the real local hunt")
	hunt_settings.close_panel()
	var dodge_key := InputEventKey.new()
	dodge_key.physical_keycode=KEY_SPACE
	dodge_key.pressed=true
	root.push_input(dodge_key,true)
	check(controls.is_held(&"dodge"),"Closing settings returns Space to gameplay instead of reopening the button")
	dodge_key.pressed=false
	root.push_input(dodge_key,true)
	await physics_frame
	await physics_frame
	check(hunt.controller.sim.tick>before,"Closing settings resumes the real hunt")
	hunt._on_player_preferences_changed({shake=0.0,reduce_flashes=true})
	hunt._on_sim_event({type=&"monster_dead"})
	check(hunt.fx.flash_rect.color.a==0.0,"Victory respects reduced-flash preference too")
	hunt.queue_free()
	panel.open_panel()
	check(paused,"Panel owns its final pause")
	panel.queue_free()
	await process_frame
	check(not paused,"Removing a live settings panel cannot leave the game paused")
	fx.queue_free();flash.queue_free();camera.queue_free();preferences.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var bad_path := "user://test-player-settings-corrupt.cfg"
	var bad_file := FileAccess.open(bad_path,FileAccess.WRITE)
	bad_file.store_string("[broken")
	bad_file.close()
	var broken: Node=load("res://client/settings/player_preferences.gd").new()
	broken.settings_path=bad_path
	var error_logging := Engine.print_error_messages
	Engine.print_error_messages=false
	root.add_child(broken)
	Engine.print_error_messages=error_logging
	var notice: Control=load("res://client/ui/player_settings.gd").new()
	notice.preference_source=broken
	root.add_child(notice)
	notice.open_panel()
	check("default" in notice._status.text.to_lower(),"Unreadable preferences explain that defaults are in use")
	check(FileAccess.get_file_as_string(bad_path)=="[broken","A read error never rewrites the saved settings")
	notice.close_panel()
	notice.queue_free();broken.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(bad_path))
	print("Player settings/live feedback: ",failures," failed")
	quit(1 if failures else 0)
func check_eq_values(values: Dictionary) -> void:
	check(is_equal_approx(values.volume,.25),"Volume is applied and persists")
	check(values.shake==0.0,"Shake can be disabled and persists")
	check(values.reduce_flashes==true,"Reduced-flash preference persists")
