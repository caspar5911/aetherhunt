extends Node3D
## Mossbrook, drawn: grass, a cobbled plaza round the aether waystone, dirt paths, timber cottages, the Smith's forge,
## the Elder's hall, market stalls, training dummies, lanterns, a palisade wall with the forest gate, and the forest
## beyond. Original primitive geometry in the game's palette with the shared ink outline; the trees, bushes and
## flowers are the CC0 nature models already used by the hunting grounds. Every building and prop is solid.

const Layout := preload("res://client/town/town_layout.gd")
const Clearing := preload("res://client/world/clearing.gd")
const VIEW := preload("res://client/monster/bristleback_view.gd")

const PALETTE := {
	grass = "4b7a37", grass_dark = "3c6530", plaza = "938670", cobble = "766b5a", path = "7a5a3c",
	plaster = "eadfc4", timber = "5b3f2b", stone = "8d918a", stone_dark = "666b66", wood = "8a6440",
	roof_slate = "4f5e6b", glow = "ffb85a", aether = "7fe3ef", cloth_a = "c9554a", cloth_b = "e9d8b0",
	cloth_c = "3f7f88", iron = "4a4f57",
}

var _ink: StandardMaterial3D
var _mats := {}


func _ready() -> void:
	_ink = VIEW._ink_pass()
	Clearing.add_environment(self)
	# (the town is small and seen from one angle: a short, two-split shadow range is enough, and much cheaper)
	for sun in find_children("*", "DirectionalLight3D", false, false):
		sun.directional_shadow_max_distance = 40.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_ground()
	_plaza()
	_paths()
	_wall()
	_gate()
	for b in Layout.BUILDINGS:
		match String(b.kind):
			"forge": _forge(b)
			"hall": _hall(b)
			_: _house(b)
	for p in Layout.PROPS:
		match String(p.kind):
			"waystone": _waystone(p.at)
			"stall": _stall(p.at, p.at.x > 0)
			"board": _board(p.at)
			"anvil": _anvil(p.at)
			"dummy": _dummy(p.at)
	for at in Layout.LANTERNS:
		_lantern(at)
	_forest()
	_greenery()
	_merge_static()


# ---- helpers -------------------------------------------------------------------------------------------------------

func _mat(colour: String, glow: float = 0.0, ink: bool = true) -> StandardMaterial3D:
	var key := "%s/%s/%s" % [colour, glow, ink]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(colour)
	m.roughness = 0.85
	m.rim_enabled = true
	m.rim = 0.15
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(colour)
		m.emission_energy_multiplier = glow
	if ink:
		m.next_pass = _ink
	_mats[key] = m
	return m


func _part(parent: Node3D, mesh: Mesh, at: Vector3, colour: String, rot := Vector3.ZERO, glow := 0.0,
		ink := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = at
	n.rotation = rot
	n.material_override = _mat(colour, glow, ink)
	parent.add_child(n)
	return n


func _box(parent: Node3D, size: Vector3, at: Vector3, colour: String, rot := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _part(parent, m, at, colour, rot, glow)


func _cyl(parent: Node3D, r_top: float, r_bottom: float, h: float, at: Vector3, colour: String, sides := 12,
		glow := 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	return _part(parent, m, at, colour, Vector3.ZERO, glow)


func _ball(parent: Node3D, r: float, at: Vector3, colour: String, glow := 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 10
	m.rings = 6
	return _part(parent, m, at, colour, Vector3.ZERO, glow)


func _flat(size: Vector2, at: Vector3, colour: String, rot_y := 0.0) -> MeshInstance3D:
	var m := PlaneMesh.new()
	m.size = size
	var n := _part(self, m, at, colour, Vector3(0, rot_y, 0), 0.0, false)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _disc(r: float, at: Vector3, colour: String, sides := 40) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.02
	m.radial_segments = sides
	m.rings = 1
	var n := _part(self, m, at, colour, Vector3.ZERO, 0.0, false)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _solid_box(at: Vector2, size: Vector2, height: float, turn := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = Vector3(at.x, height * 0.5, at.y)
	body.rotation.y = turn
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, height, size.y)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	return body


func _solid_round(at: Vector2, radius: float, height := 2.0) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(at.x, height * 0.5, at.y)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	body.add_child(shape)
	add_child(body)


## Static batching: every primitive piece built above (hundreds of boxes, stakes and setts) is merged into one mesh
## per material, so the town costs a few dozen draw calls instead of thousands. Moving pieces (meta "dynamic"),
## the CC0 models and the tree batches are left alone.
func _merge_static() -> void:
	var groups := {} # material -> SurfaceTool
	var merged: Array[Node] = []
	var inverse := global_transform.affine_inverse()
	for node in find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.material_override == null or piece.has_meta("dynamic") or not (piece.mesh is PrimitiveMesh):
			continue
		# (grouped by material and by shadow casting: flat ground pieces keep casting none)
		var key := [piece.material_override, piece.cast_shadow]
		if not groups.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[key] = st
		(groups[key] as SurfaceTool).append_from(piece.mesh, 0, inverse * piece.global_transform)
		merged.append(piece)
	for piece in merged:
		piece.get_parent().remove_child(piece)
		piece.free()
	var i := 0
	for key in groups:
		var batch := MeshInstance3D.new()
		batch.name = "TownBatch%d" % i
		batch.mesh = (groups[key] as SurfaceTool).commit()
		batch.material_override = key[0]
		batch.cast_shadow = key[1]
		add_child(batch)
		i += 1


# ---- ground --------------------------------------------------------------------------------------------------------

func _ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 1, 120)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)
	_flat(Vector2(120, 120), Vector3(0, 0, 0), PALETTE.grass_dark)
	_disc(Layout.RADIUS + 0.5, Vector3(0, 0.005, 0), PALETTE.grass, 48)


func _plaza() -> void:
	_disc(7.2, Vector3(0, 0.012, 0), PALETTE.cobble, 40)
	_disc(6.6, Vector3(0, 0.016, 0), PALETTE.plaza, 40)
	# (a ring of darker setts gives the plaza a rim and some texture without a texture file)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 64:
		var a := TAU * i / 64.0
		var r := rng.randf_range(3.0, 6.4)
		var m := BoxMesh.new()
		m.size = Vector3(rng.randf_range(0.35, 0.6), 0.02, rng.randf_range(0.3, 0.5))
		var n := _part(self, m, Vector3(cos(a) * r, 0.022, sin(a) * r), PALETTE.cobble, Vector3(0, rng.randf() * PI, 0),
			0.0, false)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _paths() -> void:
	# (dirt paths from the plaza to the gate, the forge, the hall, the training yard and the houses)
	var targets := [Layout.GATE + Vector2(0, 1.0), Vector2(-10.5, -2.5), Vector2(10.5, -2.5), Vector2(1, 10),
		Vector2(-9.5, 9.5), Vector2(9.5, 9.5), Vector2(-9.5, -9.5), Vector2(9.5, -9.5), Vector2(0, 13.5)]
	for t in targets:
		var length: float = t.length() - 6.0
		if length <= 0.0:
			continue
		var dir: Vector2 = t.normalized()
		var mid: Vector2 = dir * (6.0 + length * 0.5)
		_flat(Vector2(2.2, length + 1.0), Vector3(mid.x, 0.01, mid.y), PALETTE.path, atan2(dir.x, dir.y))


# ---- the wall, gate and forest -------------------------------------------------------------------------------------

func _wall() -> void:
	var segments := 40
	var r := Layout.RADIUS
	for i in segments:
		var a := TAU * (i + 0.5) / segments
		var at := Vector2(cos(a), sin(a)) * r
		var gate_gap := absf(at.x) < 2.6 and at.y < 0.0
		var length := TAU * r / segments + 0.15
		# (invisible collision even across the gate: the forest is reached by talking to the Hunt Master)
		_solid_box(at, Vector2(length, 1.0), 3.0, -a + PI / 2.0)
		if gate_gap:
			continue
		var seg := Node3D.new()
		seg.position = Vector3(at.x, 0, at.y)
		seg.rotation.y = -a + PI / 2.0
		add_child(seg)
		# (a palisade: pointed stakes on a rail)
		for k in 4:
			var x := -length * 0.5 + (k + 0.5) * length / 4.0
			var h := 2.1 + 0.25 * sin(i * 3.1 + k)
			_cyl(seg, 0.16, 0.2, h, Vector3(x, h * 0.5, 0), PALETTE.wood, 6)
			var tip := CylinderMesh.new()
			tip.top_radius = 0.0
			tip.bottom_radius = 0.16
			tip.height = 0.45
			tip.radial_segments = 6
			_part(seg, tip, Vector3(x, h + 0.22, 0), PALETTE.wood)
		_box(seg, Vector3(length, 0.18, 0.14), Vector3(0, 1.2, -0.2), PALETTE.timber)


func _gate() -> void:
	var g := Node3D.new()
	g.name = "ForestGate"
	g.position = Vector3(Layout.GATE.x, 0, Layout.GATE.y - 1.0)
	add_child(g)
	for side in [-1.0, 1.0]:
		_box(g, Vector3(1.1, 4.6, 1.1), Vector3(side * 2.7, 2.3, 0), PALETTE.stone)
		_box(g, Vector3(1.3, 0.3, 1.3), Vector3(side * 2.7, 4.7, 0), PALETTE.stone_dark)
		# (banners in the town's teal and gold)
		_box(g, Vector3(0.8, 1.8, 0.06), Vector3(side * 2.7, 2.9, 0.6), PALETTE.cloth_c)
		_box(g, Vector3(0.8, 0.18, 0.07), Vector3(side * 2.7, 2.2, 0.62), "dfbb77")
		_ball(g, 0.22, Vector3(side * 2.7, 5.1, 0), PALETTE.aether, 2.2)
	_box(g, Vector3(6.6, 0.7, 0.9), Vector3(0, 4.3, 0), PALETTE.timber)
	_box(g, Vector3(3.4, 0.6, 0.1), Vector3(0, 4.3, 0.5), "dfbb77")
	var sign_text := Label3D.new()
	sign_text.text = "EMERALD FOREST"
	sign_text.font_size = 64
	sign_text.pixel_size = 0.006
	sign_text.outline_size = 8
	sign_text.modulate = Color("3a2a18")
	sign_text.outline_modulate = Color(0, 0, 0, 0)
	sign_text.position = Vector3(0, 4.3, 0.56)
	g.add_child(sign_text)
	# (the forest road beyond the gate glows faintly: that way lie the monsters)
	_flat(Vector2(3.0, 14.0), Vector3(Layout.GATE.x, 0.012, Layout.GATE.y - 7.0), PALETTE.path)
	for k in 5:
		_ball(self, 0.16, Vector3(Layout.GATE.x + (1.2 if k % 2 == 0 else -1.2), 0.25, Layout.GATE.y - 2.5 - k * 2.4),
			PALETTE.aether, 1.8)


func _forest() -> void:
	# (a thick ring of the CC0 trees outside the wall, batched by variant)
	var spots := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for ring in 2:
		var r := Layout.RADIUS + 3.0 + ring * 3.4
		var count := int(TAU * r / 3.6)
		for i in count:
			var a := TAU * (i + rng.randf() * 0.6) / count
			var at := Vector2(cos(a), sin(a)) * (r + rng.randf_range(-0.8, 0.8))
			if absf(at.x) < 3.0 and at.y < 0.0:
				continue # (the forest road stays clear)
			spots.append({at = at, scale = rng.randf_range(0.85, 1.2), turn = rng.randf() * TAU})
	for variant in Clearing.TREE_SCENES.size():
		var group := []
		for i in spots.size():
			if i % Clearing.TREE_SCENES.size() == variant:
				group.append(spots[i])
		var source: Node3D = Clearing.TREE_SCENES[variant].instantiate()
		_batch(source, Transform3D.IDENTITY, group, str(variant))
		source.free()


func _batch(node: Node, parent_transform: Transform3D, spots: Array, label: String) -> void:
	var local := parent_transform
	if node is Node3D:
		local = parent_transform * node.transform
	if node is MeshInstance3D:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = node.mesh
		mm.instance_count = spots.size()
		for i in spots.size():
			var spot: Dictionary = spots[i]
			var basis := Basis(Vector3.UP, float(spot.turn)).scaled(Vector3.ONE * float(spot.scale) * Clearing.TREE_SCALE)
			mm.set_instance_transform(i, Transform3D(basis, Vector3(spot.at.x, 0, spot.at.y)) * local)
		var batch := MultiMeshInstance3D.new()
		batch.name = "TownTreeBatch" + label + String(node.name)
		batch.multimesh = mm
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
	for child in node.get_children():
		_batch(child, local, spots, label)


func _greenery() -> void:
	# (bushes and flowers along the wall and by the houses; decoration only)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in 26:
		var a := TAU * i / 26.0 + rng.randf() * 0.1
		var at := Vector2(cos(a), sin(a)) * (Layout.RADIUS - 1.6)
		if absf(at.x) < 3.5 and at.y < 0.0:
			continue
		var scene: PackedScene = Clearing.BUSH_SCENES[i % Clearing.BUSH_SCENES.size()] if i % 3 != 0 else Clearing.FLOWER_SCENE
		var node: Node3D = scene.instantiate()
		node.position = Vector3(at.x, 0, at.y)
		node.rotation.y = rng.randf() * TAU
		node.scale = Vector3.ONE * rng.randf_range(0.9, 1.3)
		add_child(node)


# ---- buildings -----------------------------------------------------------------------------------------------------

func _building_root(b: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(b.at.x, 0, b.at.y)
	# (the model's door faces +z; turn it to face the building's door direction)
	var door: Vector2 = b.door
	root.rotation.y = atan2(door.x, door.y)
	add_child(root)
	_solid_box(b.at, b.size, 3.5)
	return root


## Footprint in the building's own frame (x across the door, z through it), whatever way it is turned.
func _local_size(b: Dictionary) -> Vector2:
	var door: Vector2 = b.door
	return Vector2(b.size.y, b.size.x) if absf(door.x) > absf(door.y) else b.size


func _house(b: Dictionary) -> void:
	var root := _building_root(b)
	var s := _local_size(b) * 0.92
	var wall_h := 2.4
	_box(root, Vector3(s.x + 0.2, 0.35, s.y + 0.2), Vector3(0, 0.17, 0), PALETTE.stone_dark)
	_box(root, Vector3(s.x, wall_h, s.y), Vector3(0, 0.35 + wall_h * 0.5, 0), PALETTE.plaster)
	# (timber frame: corner posts and a belt beam)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_box(root, Vector3(0.22, wall_h, 0.22), Vector3(cx * s.x * 0.5, 0.35 + wall_h * 0.5, cz * s.y * 0.5), PALETTE.timber)
	_box(root, Vector3(s.x + 0.05, 0.18, s.y + 0.05), Vector3(0, 0.35 + wall_h * 0.62, 0), PALETTE.timber)
	var roof := PrismMesh.new()
	roof.size = Vector3(s.x + 0.9, 1.7, s.y + 0.7)
	_part(root, roof, Vector3(0, 0.35 + wall_h + 0.85, 0), String(b.get("roof", "b0543f")))
	_box(root, Vector3(0.5, 1.6, 0.5), Vector3(s.x * 0.28, 0.35 + wall_h + 1.2, -s.y * 0.15), PALETTE.stone)
	# (door and warm windows on the front)
	_box(root, Vector3(0.9, 1.6, 0.08), Vector3(0, 1.15, s.y * 0.5 + 0.03), PALETTE.timber)
	for wx in [-1.0, 1.0]:
		_box(root, Vector3(0.6, 0.55, 0.06), Vector3(wx * s.x * 0.3, 1.65, s.y * 0.5 + 0.04), PALETTE.glow, Vector3.ZERO, 0.9)
		_box(root, Vector3(0.72, 0.1, 0.12), Vector3(wx * s.x * 0.3, 1.33, s.y * 0.5 + 0.06), PALETTE.timber)
	_box(root, Vector3(0.6, 0.55, 0.06), Vector3(s.x * 0.5 + 0.04, 1.65, 0), PALETTE.glow, Vector3(0, PI / 2, 0), 0.9)
	# (a flower box under one window)
	_box(root, Vector3(0.7, 0.18, 0.22), Vector3(-s.x * 0.3, 1.28, s.y * 0.5 + 0.15), PALETTE.wood)
	for k in 3:
		_ball(root, 0.09, Vector3(-s.x * 0.3 - 0.2 + k * 0.2, 1.42, s.y * 0.5 + 0.15), ["e0656a", "f0d060", "e88fc0"][k])


func _forge(b: Dictionary) -> void:
	var root := _building_root(b)
	var s := _local_size(b) * 0.92
	_box(root, Vector3(s.x + 0.2, 0.3, s.y + 0.2), Vector3(0, 0.15, 0), PALETTE.stone_dark)
	# (open-fronted: stone back and side walls, the roof on four posts)
	_box(root, Vector3(s.x, 2.6, 0.5), Vector3(0, 1.6, -s.y * 0.5 + 0.25), PALETTE.stone)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.5, 2.6, s.y * 0.6), Vector3(side * (s.x * 0.5 - 0.25), 1.6, -s.y * 0.2), PALETTE.stone)
		_box(root, Vector3(0.28, 2.9, 0.28), Vector3(side * (s.x * 0.5 - 0.2), 1.75, s.y * 0.5 - 0.2), PALETTE.timber)
	var roof := PrismMesh.new()
	roof.size = Vector3(s.x + 1.0, 1.3, s.y + 0.8)
	_part(root, roof, Vector3(0, 3.6, 0), PALETTE.roof_slate)
	# (the furnace: a glowing mouth and a tall chimney with a lit core)
	_box(root, Vector3(1.8, 1.6, 1.2), Vector3(-s.x * 0.18, 1.1, -s.y * 0.25), PALETTE.stone_dark)
	_box(root, Vector3(0.9, 0.6, 0.1), Vector3(-s.x * 0.18, 0.95, -s.y * 0.25 + 0.62), "ff7a2a", Vector3.ZERO, 3.0)
	_box(root, Vector3(0.9, 3.4, 0.9), Vector3(-s.x * 0.18, 3.9, -s.y * 0.3), PALETTE.stone)
	var light := OmniLight3D.new()
	light.light_color = Color("ff9a4a")
	light.light_energy = 1.6
	light.omni_range = 6.0
	light.position = Vector3(-s.x * 0.18, 1.3, -s.y * 0.25 + 1.2)
	root.add_child(light)
	# (racks of finished weapons on the side wall)
	for k in 3:
		_box(root, Vector3(0.08, 1.3, 0.12), Vector3(s.x * 0.5 - 0.6, 1.6, -s.y * 0.3 + k * 0.5), PALETTE.iron,
			Vector3(0, 0, 0.15))
	var sign_board := _box(root, Vector3(1.6, 0.6, 0.08), Vector3(0, 3.0, s.y * 0.5 + 0.1), PALETTE.wood)
	sign_board.name = "ForgeSign"
	var label := Label3D.new()
	label.text = "FORGE"
	label.font_size = 56
	label.pixel_size = 0.006
	label.outline_size = 0
	label.modulate = Color("f3d79e")
	label.position = Vector3(0, 3.0, s.y * 0.5 + 0.15)
	root.add_child(label)


func _hall(b: Dictionary) -> void:
	var root := _building_root(b)
	var s := _local_size(b) * 0.92
	_box(root, Vector3(s.x + 0.3, 0.45, s.y + 0.3), Vector3(0, 0.22, 0), PALETTE.stone)
	_box(root, Vector3(s.x, 3.0, s.y), Vector3(0, 1.95, 0), "d9cfb6")
	for cx in [-1.0, -0.33, 0.33, 1.0]:
		_box(root, Vector3(0.3, 3.0, 0.3), Vector3(cx * s.x * 0.5, 1.95, s.y * 0.5), PALETTE.timber)
	var roof := PrismMesh.new()
	roof.size = Vector3(s.x + 1.0, 2.0, s.y + 0.8)
	_part(root, roof, Vector3(0, 4.45, 0), "3f6f60")
	# (a small aether lamp over the door: the Elder's hall watches the waystone)
	_ball(root, 0.25, Vector3(0, 3.75, s.y * 0.5 + 0.3), PALETTE.aether, 2.5)
	_box(root, Vector3(1.2, 2.0, 0.08), Vector3(0, 1.45, s.y * 0.5 + 0.03), PALETTE.timber)
	for wx in [-1.0, 1.0]:
		_box(root, Vector3(0.7, 1.0, 0.06), Vector3(wx * s.x * 0.33, 2.0, s.y * 0.5 + 0.04), PALETTE.glow, Vector3.ZERO, 0.9)
	# (the side walls face the camera from the plaza: give them windows and timber too)
	for side in [-1.0, 1.0]:
		for k in [-1.0, 1.0]:
			_box(root, Vector3(0.06, 1.0, 0.8), Vector3(side * (s.x * 0.5 + 0.04), 2.0, k * s.y * 0.22), PALETTE.glow,
				Vector3.ZERO, 0.9)
			_box(root, Vector3(0.12, 0.1, 0.95), Vector3(side * (s.x * 0.5 + 0.06), 1.45, k * s.y * 0.22), PALETTE.timber)
		_box(root, Vector3(0.3, 3.0, 0.3), Vector3(side * s.x * 0.5, 1.95, 0), PALETTE.timber)
		_box(root, Vector3(0.08, 0.2, s.y), Vector3(side * (s.x * 0.5 + 0.02), 3.3, 0), PALETTE.timber)
	var label := Label3D.new()
	label.text = "HUNTERS' HALL"
	label.font_size = 48
	label.pixel_size = 0.006
	label.modulate = Color("f3d79e")
	label.outline_size = 8
	label.outline_modulate = Color(0.1, 0.12, 0.1, 0.9)
	label.position = Vector3(0, 3.35, s.y * 0.5 + 0.12)
	root.add_child(label)


# ---- props ---------------------------------------------------------------------------------------------------------

func _waystone(at: Vector2) -> void:
	var root := Node3D.new()
	root.name = "Waystone"
	root.position = Vector3(at.x, 0, at.y)
	add_child(root)
	_solid_round(at, 2.0)
	_cyl(root, 2.1, 2.25, 0.55, Vector3(0, 0.27, 0), PALETTE.stone, 16)
	_cyl(root, 1.85, 1.85, 0.05, Vector3(0, 0.52, 0), "3f7f9f", 16, 0.15)
	_cyl(root, 0.55, 0.75, 1.0, Vector3(0, 1.0, 0), PALETTE.stone_dark, 8)
	# (the aether crystal: tall, glowing, slowly turning; town's landmark)
	var crystal := PrismMesh.new()
	crystal.size = Vector3(0.7, 1.6, 0.7)
	var top := _part(root, crystal, Vector3(0, 2.3, 0), "4fc6d8", Vector3.ZERO, 0.9)
	top.name = "Crystal"
	top.set_meta("dynamic", true) # (it turns: stays its own mesh)
	var bottom := _part(root, crystal, Vector3(0, 1.0, 0), "4fc6d8", Vector3(PI, 0, 0), 0.9)
	bottom.position.y = 1.5 + 0.8 - 1.6
	var light := OmniLight3D.new()
	light.light_color = Color(PALETTE.aether)
	light.light_energy = 1.2
	light.omni_range = 7.0
	light.position = Vector3(0, 2.2, 0)
	root.add_child(light)
	var spin := root.create_tween().set_loops()
	spin.tween_property(top, "rotation:y", TAU, 6.0).from(0.0)


func _stall(at: Vector2, right: bool) -> void:
	var root := Node3D.new()
	root.position = Vector3(at.x, 0, at.y)
	root.rotation.y = -0.5 if right else 0.5
	add_child(root)
	_solid_round(at, 1.0)
	_box(root, Vector3(2.0, 0.9, 0.9), Vector3(0, 0.45, 0), PALETTE.wood)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_cyl(root, 0.06, 0.06, 2.3, Vector3(cx * 0.95, 1.15, cz * 0.45), PALETTE.timber, 6)
	# (a striped awning)
	for k in 5:
		_box(root, Vector3(0.44, 0.08, 1.3), Vector3(-0.88 + k * 0.44, 2.3 + (0.08 if k % 2 == 0 else 0.0), 0.1),
			PALETTE.cloth_a if (k % 2 == 0) == right else PALETTE.cloth_c, Vector3(0.18, 0, 0))
	# (wares: fruit, pots and bolts of cloth)
	for k in 4:
		_ball(root, 0.14, Vector3(-0.7 + k * 0.45, 1.0, 0.15), ["e05a4a", "f0c050", "8fd06a", "e8904a"][k])
	_cyl(root, 0.18, 0.14, 0.3, Vector3(0.6, 1.05, -0.2), "b07a50", 8)


func _board(at: Vector2) -> void:
	var root := Node3D.new()
	root.position = Vector3(at.x, 0, at.y)
	root.rotation.y = -0.7
	add_child(root)
	_solid_round(at, 0.5)
	for side in [-1.0, 1.0]:
		_cyl(root, 0.08, 0.1, 2.2, Vector3(side * 0.75, 1.1, 0), PALETTE.timber, 6)
	_box(root, Vector3(1.7, 1.1, 0.1), Vector3(0, 1.5, 0), PALETTE.wood)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 5:
		_box(root, Vector3(0.32, 0.4, 0.02), Vector3(-0.6 + k * 0.3, 1.5 + rng.randf_range(-0.2, 0.2), 0.07), PALETTE.cloth_b,
			Vector3(0, 0, rng.randf_range(-0.15, 0.15)))
	var roof := PrismMesh.new()
	roof.size = Vector3(1.9, 0.4, 0.4)
	_part(root, roof, Vector3(0, 2.25, 0), "3f6f60")


func _anvil(at: Vector2) -> void:
	var root := Node3D.new()
	root.position = Vector3(at.x, 0, at.y)
	add_child(root)
	_solid_round(at, 0.5)
	_cyl(root, 0.32, 0.4, 0.6, Vector3(0, 0.3, 0), PALETTE.wood, 8)
	_box(root, Vector3(0.9, 0.3, 0.4), Vector3(0, 0.75, 0), PALETTE.iron)
	var horn := CylinderMesh.new()
	horn.top_radius = 0.0
	horn.bottom_radius = 0.15
	horn.height = 0.4
	horn.radial_segments = 6
	_part(root, horn, Vector3(0.62, 0.78, 0), PALETTE.iron, Vector3(0, 0, -PI / 2))


func _dummy(at: Vector2) -> void:
	var root := Node3D.new()
	root.position = Vector3(at.x, 0, at.y)
	root.rotation.y = at.x
	add_child(root)
	_solid_round(at, 0.4)
	_cyl(root, 0.08, 0.1, 1.9, Vector3(0, 0.95, 0), PALETTE.timber, 6)
	_cyl(root, 0.32, 0.36, 0.9, Vector3(0, 1.3, 0), "c9b07a", 8)
	_box(root, Vector3(1.3, 0.12, 0.12), Vector3(0, 1.5, 0), PALETTE.timber)
	_ball(root, 0.24, Vector3(0, 2.0, 0), "c9b07a")
	_box(root, Vector3(0.3, 0.3, 0.02), Vector3(0, 1.35, 0.35), PALETTE.cloth_a)


func _lantern(at: Vector2) -> void:
	var root := Node3D.new()
	root.position = Vector3(at.x, 0, at.y)
	add_child(root)
	_cyl(root, 0.07, 0.1, 2.6, Vector3(0, 1.3, 0), PALETTE.iron, 6)
	_box(root, Vector3(0.36, 0.42, 0.36), Vector3(0, 2.75, 0), PALETTE.glow, Vector3.ZERO, 1.6)
	var cap := PrismMesh.new()
	cap.size = Vector3(0.5, 0.25, 0.5)
	_part(root, cap, Vector3(0, 3.08, 0), PALETTE.iron)
