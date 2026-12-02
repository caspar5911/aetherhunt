extends SceneTree
var Controls: Node

func _initialize() -> void:
	run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var folder := "res://../build/verification/mobile/" if "--mobile-captures" in OS.get_cmdline_user_args() else "res://../build/verification/"
	var path := ProjectSettings.globalize_path(folder + label + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if root.get_texture().get_image().save_png(path) != OK:
		quit(1)
	print("Saved ",path)

func run() -> void:
	root.min_size = Vector2i(1280,720)
	root.max_size = Vector2i(1280,720)
	root.unresizable = true
	root.size = Vector2i(1280,720)
	Controls = root.get_node("Controls")
	var menu: Node = load("res://client/launcher.tscn").instantiate()
	root.add_child(menu)
	await frames(3)
	await shot("mf1-selection")
	menu.queue_free()
	await frames(2)
	var main: Node = load("res://client/main.tscn").instantiate()
	main.weapon_id = "aether_staff"
	main.species_id = "moss_golem"
	main.seed_value = 7
	root.add_child(main)
	main.controller.sim.monster.paused = true
	main.hunter.global_position = Vector3(0,0.2,1)
	await frames(60)
	main.hunter.combat.gain_aether(100)
	Controls.aiming = {action=&"skill_2",dir=Vector2.ZERO,cancel=false}
	await frames(3)
	await shot("mf1-staff-golem")
	Controls.release_all()
	Controls.press(&"attack")
	await frames(12)
	Controls.release_all()
	await shot("mf1-projectile")
	await frames(30)
	Controls.cast(&"skill_1",Vector2.ZERO)
	await frames(22)
	Controls.release_all()
	await shot("mf1-frost-field")
	await frames(24)
	Controls.cast(&"ultimate",Vector2.ZERO)
	await frames(10)
	await shot("mf1-starfall-mark")
	main.controller.sim.monster.broken[&"left_plate"] = true
	main.controller.sim.monster.broken[&"right_plate"] = true
	main.controller.sim.monster.broken[&"chest_plate"] = true
	await frames(3)
	await shot("mf1-exposed-core")
	main.queue_free()
	await frames(2)
	quit(0)
