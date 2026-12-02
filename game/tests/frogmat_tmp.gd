extends SceneTree
func _initialize() -> void:
	var View = load("res://client/monster/bristleback_view.gd")
	print("MODELS keys: ", View.MODELS.keys())
	print("bogfrog entry: ", View.MODELS.get(&"bogfrog", {}))
	var main: Node = load("res://client/main.tscn").instantiate()
	main.seed_value = 7
	main.species_id = "bogfrog"
	root.add_child(main)
	for i in 5:
		await physics_frame
	var mv = main.monster_view
	print("view definition id: ", mv.definition.get("id"))
	for m in mv._mats:
		print("  albedo=", m.albedo_color, " tex=", m.albedo_texture != null)
	quit(0)
