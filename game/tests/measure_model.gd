extends SceneTree
## Measures an imported model scene in the tree: real size after its own transforms, bones, materials.
## Usage: godot --headless --path game -s res://tests/measure_model.gd -- res://assets/models/x.glb

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node3D = load(OS.get_cmdline_user_args()[0]).instantiate()
	root.add_child(scene)
	await process_frame
	var aabb := AABB()
	var first := true
	for node in _all(scene):
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			var box: AABB = mi.global_transform * mi.get_aabb()
			aabb = box if first else aabb.merge(box)
			first = false
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				print("surface %d material %s colour %s" % [s, m.resource_name if m else "-", str((m as BaseMaterial3D).albedo_color) if m is BaseMaterial3D else "-"])
		if node is Skeleton3D:
			var sk := node as Skeleton3D
			var names := []
			for b in sk.get_bone_count():
				names.append(sk.get_bone_name(b))
			print("bones: ", ", ".join(names))
			var head := sk.find_bone("Head")
			if head >= 0:
				print("head bone rest (global) ", str((sk.global_transform * sk.get_bone_global_rest(head)).origin))
	print("world bounds position %s size %s" % [str(aabb.position), str(aabb.size)])
	quit(0)


func _all(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
