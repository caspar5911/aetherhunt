extends SceneTree
## Rendered views of Ember Ridge: the Ashen Camp at the start, then the Cinder Slope with a Gloomkit and a Cinderwing.
## Needs a display (not headless). Writes build/verification/ridge-*.png.
func _initialize()->void:run.call_deferred()
func frames(n:int)->void:
	for i in n:await physics_frame
func shot(name:String)->void:
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../build/verification/ridge-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("Saved ",path)

func run()->void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var p:=preload("res://simulation/progression_rules.gd").fresh("solo-development")
	p.adventure.xp=700
	var save:="/tmp/aetherhunt-ridge-capture-"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
	preload("res://network/local_progression_store.gd").new(save).save_profile(p)
	var field:Node=load("res://client/field/field_scene.tscn").instantiate()
	field.weapon_id="sword_and_shield";field.progress_path=save;field.field_world="ember_ridge"
	root.add_child(field)
	await frames(30)
	await shot("camp")
	field.hunter.global_position=Vector3(0,0.2,20)
	await frames(60)
	await shot("slope")
	DirAccess.remove_absolute(save)
	quit(0)
