extends SceneTree
## Lists a glTF model's animations, mesh size (bounding box) and triangle count, for choosing and fitting art.
## Usage: godot --headless --path game -s res://tests/inspect_model.gd -- /absolute/path/model.glb

func _initialize() -> void:
	var path: String = OS.get_cmdline_user_args()[0]
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		printerr("could not read ", path)
		quit(1)
		return
	var scene: Node = doc.generate_scene(state)
	var aabb := AABB()
	var first := true
	var tris := 0
	for node in _all(scene):
		if node is MeshInstance3D and node.mesh != null:
			var box: AABB = (node as MeshInstance3D).get_aabb()
			box = (node as Node3D).transform * box
			aabb = box if first else aabb.merge(box)
			first = false
			for s in node.mesh.get_surface_count():
				var arrays: Array = node.mesh.surface_get_arrays(s)
				var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				tris += idx.size() / 3 if idx.size() > 0 else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		if node is AnimationPlayer:
			var player := node as AnimationPlayer
			for name in player.get_animation_list():
				print("animation %-28s %.2f s" % [name, player.get_animation(name).length])
		if node is Skeleton3D:
			print("skeleton with %d bones" % (node as Skeleton3D).get_bone_count())
	print("bounds position %s size %s" % [str(aabb.position), str(aabb.size)])
	print("triangles about %d" % tris)
	scene.free()
	quit(0)


func _all(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
