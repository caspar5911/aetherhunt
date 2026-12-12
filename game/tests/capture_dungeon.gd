extends SceneTree
## Rendered Thornveil Barrow evidence: the town gate, a chamber fight and the awakened Warden (standard/wide/cutout).
var path:="/tmp/aetherhunt-dungeon-capture-"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
var variant:=""
func _initialize()->void:run.call_deferred()
func frames(count:int=12)->void:
	for i in count:await physics_frame
func shot(label:String)->void:
	await RenderingServer.frame_post_draw
	var target:=ProjectSettings.globalize_path("res://../build/verification/dungeon-"+variant+label+".png")
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	root.get_texture().get_image().save_png(target)
	print("Dungeon capture ",target)
func run()->void:
	var wide:=OS.get_cmdline_user_args().has("--wide")
	var cutout:=OS.get_cmdline_user_args().has("--cutout")
	variant="wide-" if wide else ("cutout-" if cutout else "")
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1600,720) if wide else Vector2i(1280,720))
	var p:=preload("res://simulation/progression_rules.gd").fresh("solo-development")
	p.adventure.xp=300
	preload("res://network/local_progression_store.gd").new(path).save_profile(p)
	var town=load("res://client/town/town.tscn").instantiate()
	town.profile_path=path;root.add_child(town)
	await frames();await shot("town")
	town.start_dungeon();await frames()
	var dungeon=root.get_children().filter(func(n):return n.get_script()==load("res://client/field/dungeon_scene.gd"))[0]
	if cutout:
		dungeon._apply_safe_rect(Rect2(80,24,1140,660))
		dungeon._safe_poll=1000000
	dungeon.hunter.global_position=Vector3(0,.2,18)
	dungeon.camera._place(1.0)
	await frames(30);await shot("root-hall")
	dungeon.controller.set_physics_process(false)
	dungeon.hunter.set_physics_process(false)
	var sim:RefCounted=dungeon.controller.sim
	for foe in sim.creatures.values():foe.paused=true
	for id in sim.creatures.keys():
		var foe:RefCounted=sim.creatures[id]
		for tick in 1500:
			for event in sim.step({1:{pos=foe.pos+Vector2(0,float(foe.data.body_radius)+1.4),facing=Vector2.UP,attack_held=true}}):dungeon._on_sim_event(event)
			if foe.state==&"dead":break
	dungeon.hunter.global_position=Vector3(0,.2,-40)
	dungeon.controller.set_physics_process(true)
	dungeon.hunter.set_physics_process(true)
	sim.boss().paused=true
	dungeon.camera._place(1.0)
	await frames(40);await shot("warden")
	town=null
	dungeon.queue_free();await frames(2)
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	quit(0)
