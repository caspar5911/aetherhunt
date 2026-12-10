extends SceneTree
## Rendered captures of the roaming forest (needs a display: run without --headless).
## Usage: godot --path game --rendering-driver opengl3 -s res://tests/capture_roaming.gd
## Saves build/verification/roam-*.png and prints draw calls.


func _initialize() -> void:
	run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../build/verification/roam-" + label + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("Saved ", path, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func run() -> void:
	preload("res://tests/capture_setup.gd").prepare(root, Vector2i(1280, 720))
	var path := "/tmp/aetherhunt-roam-capture.json"
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	var hunt: Node = load("res://client/main.tscn").instantiate()
	hunt.progress_path = path
	hunt.world_id = "emerald_forest"
	hunt.seed_value = 7
	root.add_child(hunt)
	await frames(40)
	await shot("camp")
	# walk out towards the meadow monster
	hunt.hunter.global_position = Vector3(2, 0.2, 26)
	hunt.camera._place(1.0)
	await frames(40)
	await shot("meadow")
	# a roamer in view
	var r: Dictionary = hunt.roamers.roamers[0]
	hunt.hunter.global_position = Vector3(r.sim.pos.x + 3, 0.2, r.sim.pos.y + 8)
	hunt.roamers.fight_on = false
	hunt.camera._place(1.0)
	await frames(40)
	await shot("roamer")
	# win and show the debrief with NEXT
	hunt.controller.set_physics_process(false)
	var sim: RefCounted = hunt.controller.sim
	var me := Vector2(hunt.hunter.global_position.x, hunt.hunter.global_position.z)
	sim.monster.pos = me + Vector2(0, -2.2)
	sim.monster.paused = true
	sim.monster.hp = 1
	for tick in 180:
		for event in sim.step({1: {pos = me, facing = Vector2(0, -1), actions = [&"attack"] if tick == 0 else [], guard = false, attack_held = true}}):
			hunt._on_sim_event(event)
		if sim.result != &"":
			break
	hunt.hud.won_screen_delay_ms = 0
	hunt.loot._process(2.0)
	await create_timer(0.6).timeout
	await frames(20)
	await shot("debrief")
	quit(0)
