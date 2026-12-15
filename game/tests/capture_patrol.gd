extends SceneTree
## Layout fixtures, not combat/performance playtests. Rendered standard, small and cutout-safe patrol HUDs.
var failed:=0
func _initialize()->void:run.call_deferred()
func frames(n:int=3)->void:
	for i in n:await physics_frame
func shot(name:String)->void:
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../build/verification/patrol-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if root.get_texture().get_image().save_png(path)!=OK:failed+=1
	print("Patrol capture ",path)
func run()->void:
	for layout in [
		{name="forest",size=Vector2i(1280,720),safe=Rect2(0,0,1280,720),world="emerald_forest",kills=[1,2,3]},
		{name="complete-cutout",size=Vector2i(1706,720),safe=Rect2(96,24,1514,660),world="emerald_forest",kills=[1,2,3,4,5,6]},
		{name="ridge-small",size=Vector2i(800,450),safe=Rect2(24,0,752,426),world="ember_ridge",kills=[11,12]}]:
		root.max_size=Vector2i.ZERO;root.min_size=Vector2i.ZERO
		root.content_scale_size=layout.size
		preload("res://tests/capture_setup.gd").prepare(root,layout.size)
		var save:="/tmp/aetherhunt-patrol-capture-"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
		var profile:=preload("res://simulation/progression_rules.gd").fresh("solo-development")
		if layout.world=="ember_ridge":profile.adventure.xp=600
		preload("res://network/local_progression_store.gd").new(save).save_profile(profile)
		var field:Node=load("res://client/field/field_scene.tscn").instantiate()
		field.progress_path=save;field.field_world=layout.world
		root.add_child(field);await frames(8)
		for foe in field.controller.sim.creatures.values():foe.paused=true
		for id in layout.kills:
			var foe:RefCounted=field.controller.sim.creatures[id]
			foe.hp=0;foe.state=&"dead";field.controller.sim.dead_until[id]=100000
			field.progression.observe({type=&"field_kill",spawn=id,generation=1,species=String(foe.data.id)},field.controller.sim.tick)
		field.hunter.global_position=Vector3(0,.2,15)
		await frames(24)
		field._safe_poll=INF;field._apply_safe_rect(layout.safe)
		await frames(4)
		if not layout.safe.encloses(field.patrol_tracker.global_panel_rect()):
			failed+=1;printerr("FAIL patrol panel outside safe bounds ",layout.name)
		for i in field.touch.BUTTONS.size():
			var button:Array=field.touch._button_rect(i)
			var radius:float=button[1]
			var centre:Vector2=field.touch.global_position+button[0]
			if field.patrol_tracker.global_panel_rect().intersects(Rect2(centre-Vector2.ONE*radius,Vector2.ONE*radius*2)):
				failed+=1;printerr("FAIL patrol overlaps ability ",field.touch.BUTTONS[i][0]," ",layout.name)
		await shot(layout.name)
		# A real held touch exposes the separate Cancel target; informational panels must clear it.
		var press:=InputEventScreenTouch.new();press.index=77;press.pressed=true
		press.position=field.touch.get_global_transform_with_canvas()*field.touch._button_rect(1)[0]
		root.push_input(press)
		await frames(3)
		await process_frame;await process_frame # Render-paced UI can run after several physics ticks on llvmpipe.
		if root.get_node("Controls").aiming.is_empty():failed+=1;printerr("FAIL real skill touch did not start aim ",layout.name)
		if field.field_status.visible or field.patrol_tracker.visible:
			failed+=1;printerr("FAIL informational panels cover held-aim Cancel ",layout.name)
		await shot(layout.name+"-aim")
		var release:=InputEventScreenTouch.new();release.index=77;release.pressed=false
		release.position=field.touch.get_global_transform_with_canvas()*field.touch._cancel_rect()[0]
		root.push_input(release)
		await frames(3)
		await process_frame;await process_frame
		if not root.get_node("Controls").aiming.is_empty() or not field.field_status.visible or not field.patrol_tracker.visible:
			failed+=1;printerr("FAIL panels did not restore after aim cancellation ",layout.name)
		if field.hunter.combat.cleave_cd.remaining>0:failed+=1;printerr("FAIL Cancel spent a skill cooldown ",layout.name)
		field.queue_free();await frames()
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(save+suffix):DirAccess.remove_absolute(save+suffix)
	print("Patrol captures: ",failed," failed")
	quit(1 if failed else 0)
