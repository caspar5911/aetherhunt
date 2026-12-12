extends SceneTree
## Every shipped kit must walk into a real, hittable range through the local field Controls.
var failed:=0
func _initialize()->void:call_deferred("_run")
func _run()->void:
	for weapon in ["sword_and_shield","aether_staff","marksman","crusher"]:
		var path:="user://field-reach-"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
		var store:=preload("res://network/local_progression_store.gd").new(path)
		store.save_profile(preload("res://simulation/progression_rules.gd").fresh("fixture-kit"))
		var field:Node3D=load("res://client/field/field_scene.tscn").instantiate()
		field.weapon_id=weapon;field.progress_path=path;field.seed_value=7;root.add_child(field)
		for foe in field.controller.sim.creatures.values():foe.paused=true
		var controls:=root.get_node("Controls")
		controls.release_all();controls.press(&"attack")
		var target:RefCounted=field.controller.sim.creatures[1]
		for frame in 900:
			await physics_frame
			if target.state==&"dead":break
		if target.state!=&"dead":
			failed+=1;printerr("FAIL local %s held attack cannot finish stationary field creature (HP=%s)" % [weapon,target.hp])
		else:
			var loaded:Dictionary=store.load_profile()
			if not loaded.ok or loaded.profile.adventure.xp<20:failed+=1;printerr("FAIL local kit defeat must keep its saved XP")
		controls.release_all();field.free();await process_frame
		for suffix in ["",".bak"]:
			if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	print("Field kit reach: %d failed" % failed)
	quit(0 if failed==0 else 1)
