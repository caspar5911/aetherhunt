extends SceneTree
var path:="/tmp/aetherhunt-field-capture-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
var variant:=""
func _initialize()->void:run.call_deferred()
func frames(count:int=12)->void:
	for i in count:await physics_frame
func shot(label:String)->void:
	await RenderingServer.frame_post_draw
	var target:=ProjectSettings.globalize_path("res://../build/verification/field-"+variant+label+".png")
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	root.get_texture().get_image().save_png(target)
	print("Field capture ",target)
func run()->void:
	var wide:=OS.get_cmdline_user_args().has("--wide")
	var cutout:=OS.get_cmdline_user_args().has("--cutout")
	variant="wide-" if wide else ("cutout-" if cutout else "")
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1600,720) if wide else Vector2i(1280,720))
	var town=load("res://client/town/town.tscn").instantiate()
	town.profile_path=path;root.add_child(town)
	await frames();await shot("town")
	town.start_fields();await frames()
	var field=root.get_children().filter(func(n):return n.get_script()==load("res://client/field/field_scene.gd"))[0]
	field.hunter.global_position=Vector3(3,.2,25)
	if cutout:
		field._apply_safe_rect(Rect2(80,24,1140,660))
		field._safe_poll=1000000
	field.camera._place(1.0)
	await frames();await shot("meadow")
	field.controller.set_physics_process(false)
	field.hunter.set_physics_process(false)
	var sim:RefCounted=field.controller.sim
	for foe in sim.creatures.values():foe.paused=true
	for id in [1,2,3,4,5]:
		var foe:RefCounted=sim.creatures[id]
		for tick in 900:
			for event in sim.step({1:{pos=foe.pos+Vector2(0,2.2),facing=Vector2.UP,attack_held=true}}):field._on_sim_event(event)
			if foe.state==&"dead":break
	field.hunter.global_position=Vector3(0,.2,40)
	field.camera._place(1.0)
	await frames();await shot("growth")
	field.return_to_selection();await frames()
	town=root.get_children().filter(func(n):return n.get_script()==load("res://client/town/town.gd"))[0]
	town.open_overlay("loadout");await frames();await shot("specializations")
	town.queue_free();await frames(2)
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	quit(0)
