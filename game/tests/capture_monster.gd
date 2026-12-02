extends SceneTree
## Close-up renders of the monster view for art review (needs a display). Saves build/verification/monster-*.png.
## Usage: godot --path game --rendering-driver opengl3 -s res://tests/capture_monster.gd

const View := preload("res://client/monster/bristleback_view.gd")
const Registry := preload("res://content/content_registry.gd")
const MonsterSim := preload("res://simulation/monster_sim.gd")


func _initialize() -> void:
	run.call_deferred()


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../build/verification/monster-" + label + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("Saved ", path)


func run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root,Vector2i(1280,720))
	var world := Node3D.new()
	root.add_child(world)
	preload("res://client/world/clearing.gd").add_environment(world)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("5f8f43")
	ground.material_override = gm
	world.add_child(ground)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 3.6, 11.0)
	cam.look_at(Vector3(0, 2.0, 0))
	cam.make_current()
	for species in ["bristleback", "moss_golem"]:
		var data: Dictionary = Registry.monster(species)
		var sim := MonsterSim.new(data, 1, Vector2.ZERO)
		sim.facing = Vector2(-0.6, 0.8).normalized() # (three-quarter view)
		var view := View.new()
		view.definition = data
		view.sim = sim
		world.add_child(view)
		var states := [["idle", true, &"idle", &""], ["walk", true, &"approach", &""], ["windup", true, &"windup", &"tusk_sweep"],
			["stagger", true, &"staggered", &""]]
		for st in states:
			sim.aware = st[1]
			sim.state = st[2]
			sim.attack = st[3]
			for i in 30:
				view.sync(0, 1.0 / 60.0)
				await process_frame
			await shot(species + "-" + st[0])
		view.queue_free()
		await process_frame
	quit(0)
