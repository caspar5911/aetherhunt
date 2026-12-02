extends Node3D
## The Emerald Forest, shown: grass ground, lighter clearings for each area, dirt paths between them, a camp with a
## tent and fire, a nest of bristle mounds, rocks, and a thick tree line around the walkable ground. Everything comes
## from the world's shape (simulation/world_forest.gd), so what looks walkable is what the rules allow.
## Trees are drawn as MultiMeshes (a few draw calls for hundreds of trees, for phones). Original primitives only.

const Clearing := preload("res://client/world/clearing.gd")
const TREE_SPACING := 3.4 # (metres between tree candidates)
const TREE_BAND := 14.0 # (how deep the forest is drawn beyond the walkable edge)
const TREE_EDGE := 1.6 # (no tree closer than this to the walkable edge)

const PALETTE := {
	&"ground": Color("3f5f2e"), &"clearing": Color("5f8f43"), &"camp": Color("6e9450"), &"path": Color("7a6044"),
	&"trunk": Color("6b4a2f"), &"leaves": Color("3f7a3a"), &"leaves_light": Color("5a9a45"), &"rock": Color("8b8f87"),
	&"nest": Color("6e5238"), &"tent": Color("c9a46a"), &"fire": Color("ff9a3c"),
}

var world: RefCounted
var tree_count := 0


func _init(the_world: RefCounted = null) -> void:
	world = the_world


func _ready() -> void:
	Clearing.add_environment(self)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for a in world.areas:
		lo = lo.min(a.centre - Vector2.ONE * a.radius)
		hi = hi.max(a.centre + Vector2.ONE * a.radius)
	lo -= Vector2.ONE * (TREE_BAND + 4.0)
	hi += Vector2.ONE * (TREE_BAND + 4.0)
	_ground(lo, hi)
	for path in world.paths:
		_path(path)
	for a in world.areas:
		_area(a)
	_camp(world.camp)
	_nest(world.nest)
	for rock in world.obstacles:
		_rock(rock.centre, float(rock.radius))
	_trees(lo, hi)
	_floor_decor(lo, hi)


## Ferns, grass tufts and mushrooms scattered on the walkable ground (three MultiMesh draw calls, seeded so the
## forest floor is the same every hunt). Keeps clear of the camp and the nest. No collision: everything is tiny.
func _floor_decor(lo: Vector2, hi: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var ferns := []
	var tufts := []
	var mushrooms := []
	while ferns.size() < 200 or tufts.size() < 260 or mushrooms.size() < 70:
		var p := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
		if not world.inside(p, 0.6) or p.distance_to(world.camp) < 5.0 or p.distance_to(world.nest) < 6.5:
			continue
		if ferns.size() < 200:
			ferns.append({at = p, scale = rng.randf_range(0.7, 1.4), turn = rng.randf() * TAU})
		elif tufts.size() < 260:
			tufts.append({at = p, scale = rng.randf_range(0.6, 1.1), turn = rng.randf() * TAU})
		else:
			mushrooms.append({at = p, scale = rng.randf_range(0.6, 1.2), turn = rng.randf() * TAU})
	var fern := CylinderMesh.new()
	fern.top_radius = 0.0
	fern.bottom_radius = 0.3
	fern.height = 0.55
	fern.radial_segments = 5
	_multimesh(fern, PALETTE[&"leaves"], ferns, 0.27)
	var tuft := CylinderMesh.new()
	tuft.top_radius = 0.0
	tuft.bottom_radius = 0.13
	tuft.height = 0.2
	tuft.radial_segments = 4
	_multimesh(tuft, PALETTE[&"leaves_light"], tufts, 0.1)
	var cap := SphereMesh.new()
	cap.radius = 0.09
	cap.height = 0.18
	cap.radial_segments = 6
	cap.rings = 3
	_multimesh(cap, Color("e8dcc0"), mushrooms, 0.09)


func _ground(lo: Vector2, hi: Vector2) -> void:
	var size := hi - lo
	var centre := (lo + hi) / 2.0
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 1.0, size.y)
	shape.shape = box
	shape.position = Vector3(centre.x, -0.5, centre.y)
	body.add_child(shape)
	add_child(body)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mesh.mesh = plane
	mesh.position = Vector3(centre.x, 0.0, centre.y)
	mesh.material_override = Clearing._flat(PALETTE[&"ground"])
	add_child(mesh)


func _flat_disc(at: Vector2, radius: float, colour: Color, y: float) -> void:
	var m := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	disc.radial_segments = 32
	m.mesh = disc
	m.position = Vector3(at.x, y, at.y)
	m.material_override = Clearing._flat(colour)
	add_child(m)


func _area(a: Dictionary) -> void:
	_flat_disc(a.centre, a.radius, PALETTE[&"camp"] if a.id == &"camp" else PALETTE[&"clearing"], 0.012)


func _path(p: Dictionary) -> void:
	# (drawn between the areas' edges, a little into each, so clearings stay open grass, not crossroads)
	var a: Dictionary = world.area(p.a)
	var b: Dictionary = world.area(p.b)
	var dir: Vector2 = (b.centre - a.centre).normalized()
	var from: Vector2 = a.centre + dir * (float(a.radius) - 2.0)
	var to: Vector2 = b.centre - dir * (float(b.radius) - 2.0)
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(float(p.half_width) * 1.4, 0.02, from.distance_to(to))
	m.mesh = box
	var mid := (from + to) / 2.0
	m.position = Vector3(mid.x, 0.016, mid.y)
	var d := to - from
	m.rotation.y = atan2(d.x, d.y)
	m.material_override = Clearing._flat(PALETTE[&"path"])
	add_child(m)


func _camp(at: Vector2) -> void:
	# (a tent and a camp fire: the safe place to start, rest and return to)
	var tent := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(3.2, 2.2, 3.0)
	tent.mesh = prism
	tent.position = Vector3(at.x - 5.0, 1.1, at.y - 3.0)
	tent.material_override = Clearing._flat(PALETTE[&"tent"])
	add_child(tent)
	var fire := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.45
	cone.height = 0.8
	cone.radial_segments = 6
	fire.mesh = cone
	fire.position = Vector3(at.x + 3.0, 0.4, at.y - 2.0)
	var fm := Clearing._flat(PALETTE[&"fire"])
	fm.emission_enabled = true
	fm.emission = PALETTE[&"fire"]
	fm.emission_energy_multiplier = 1.5
	fire.material_override = fm
	add_child(fire)


func _nest(at: Vector2) -> void:
	# (a ring of low bristle mounds where a weakened monster goes to rest)
	_flat_disc(at, 5.5, PALETTE[&"nest"], 0.02)
	for i in 7:
		var a := TAU * float(i) / 7.0
		var mound := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 0.9
		sm.radial_segments = 6
		sm.rings = 3
		mound.mesh = sm
		mound.position = Vector3(at.x + cos(a) * 5.8, 0.15, at.y + sin(a) * 5.8)
		mound.material_override = Clearing._flat(PALETTE[&"nest"])
		add_child(mound)


func _rock(at: Vector2, radius: float) -> void:
	var s := radius / 0.75
	var body := StaticBody3D.new()
	body.position = Vector3(at.x, 0.0, at.y)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape.shape = sphere
	shape.position.y = 0.3 * s
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.8 * s
	sm.height = 1.1 * s
	sm.radial_segments = 7
	sm.rings = 3
	mesh.mesh = sm
	mesh.position.y = 0.3 * s
	mesh.material_override = Clearing._flat(PALETTE[&"rock"])
	body.add_child(mesh)
	add_child(body)


## Every tree candidate on a jittered grid that is off the walkable ground (by TREE_EDGE) but within TREE_BAND of it.
func tree_spots(lo: Vector2, hi: Vector2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots: Array = []
	var x := lo.x
	while x <= hi.x:
		var z := lo.y
		while z <= hi.y:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
			var s := rng.randf_range(0.8, 1.4)
			if not world.inside(p, -TREE_EDGE) and world.inside(p, -TREE_BAND):
				spots.append({at = p, scale = s, turn = rng.randf() * TAU})
			z += TREE_SPACING
		x += TREE_SPACING
	return spots


func _trees(lo: Vector2, hi: Vector2) -> void:
	var spots := tree_spots(lo, hi)
	tree_count = spots.size()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.25
	trunk.bottom_radius = 0.35
	trunk.height = 2.0
	trunk.radial_segments = 6
	_multimesh(trunk, PALETTE[&"trunk"], spots, 1.0)
	for k in 2:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 1.6 - k * 0.45
		cone.height = 2.4 - k * 0.5
		cone.radial_segments = 7
		_multimesh(cone, PALETTE[&"leaves"] if k == 0 else PALETTE[&"leaves_light"], spots, 2.6 + k * 1.2)


func _multimesh(mesh: Mesh, colour: Color, spots: Array, y: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		var s: float = spots[i].scale
		var basis := Basis(Vector3.UP, spots[i].turn).scaled(Vector3.ONE * s)
		mm.set_instance_transform(i, Transform3D(basis, Vector3(spots[i].at.x, y * s, spots[i].at.y)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = Clearing._flat(colour)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # (hundreds of trees: no shadows on phones)
	add_child(node)
