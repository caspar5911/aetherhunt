extends SceneTree
## Rendered short combat fixture; full Controls-driven unmodified hunt is progression_e2e.gd.
func _initialize() -> void:
	run.call_deferred()

func frames(count: int) -> void:
	for i in count: await physics_frame

func capture(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = load("res://client/main.tscn").instantiate()
	main.progress_path = args[0]
	main.seed_value = 7
	root.add_child(main)
	await frames(3)
	main.controller.sim.monster.paused = true
	main.controller.sim.monster.hp = 1
	main.hunter.global_position = Vector3(0,0.2,-6)
	root.get_node("Controls").press(&"attack")
	await frames(100)
	root.get_node("Controls").release_all()
	if main.controller.sim.result != &"won":
		printerr("FAIL rendered reward fixture did not win")
		quit(1)
		return
	await capture(args[1]+"/rewards.png")
	main.progression.carve()
	main.return_to_selection()
	await frames(4)
	var town: Node = root.get_children().filter(func(n): return n.get_script() == load("res://client/town/town.gd"))[0]
	town.open_overlay("forge")
	var launcher: Node = town.overlay
	launcher.recipe_picker.select(launcher.recipe_ids.find("bristleback_helm"))
	launcher.craft()
	launcher.equip()
	launcher.mutate("essence",{"id":"rampage"})
	await capture(args[1]+"/forge.png")
	town.queue_free()
	await frames(2)
	print("Rendered progression reward/Forge fixture captured")
	quit(0)
