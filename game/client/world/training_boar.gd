extends StaticBody3D
## A greybox stand-in for the Bristleback (P0 only): a big boar-shaped block to lock onto and run around.
## P1 replaces it with the real monster (simulation-driven, with attacks and breakable parts).

func _ready() -> void:
	add_to_group(&"lockable")
	set_meta(&"size", 3.0)
	set_meta(&"display_name", "Bristleback (stand-in)")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.2, 4.2)
	shape.shape = box
	shape.position.y = 1.1
	add_child(shape)
	_part(BoxMesh.new(), Vector3(2.4, 2.0, 4.0), Vector3(0, 1.3, 0), Color("7a5a44"))      # body
	_part(BoxMesh.new(), Vector3(1.6, 1.4, 1.4), Vector3(0, 1.4, -2.5), Color("6a4c39"))   # head
	_part(BoxMesh.new(), Vector3(1.9, 0.6, 3.2), Vector3(0, 2.45, 0.2), Color("4a3b33"))   # bristle mane
	for side in [-1.0, 1.0]:
		_part(BoxMesh.new(), Vector3(0.16, 0.16, 1.1), Vector3(side * 0.6, 1.0, -3.4), Color("ece3cf")) # tusks
		for z in [-1.3, 1.3]:
			_part(BoxMesh.new(), Vector3(0.5, 0.9, 0.5), Vector3(side * 0.85, 0.35, z), Color("5f4535")) # legs


func _part(mesh: BoxMesh, size: Vector3, at: Vector3, colour: Color) -> void:
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.9
	mi.material_override = m
	add_child(mi)
