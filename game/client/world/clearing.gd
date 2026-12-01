extends Node3D
## The greybox forest clearing: ground, a ring of low-poly trees, rocks, a mud pool, invisible boundary walls, sun,
## sky and fog. Built in code from primitives (no external assets) in the low-poly palette of the Emerald Forest.

const RADIUS := 26.0

## The rocks as data ({centre: Vector2, radius}) so the monster simulation steers around them.
var rocks: Array = []
const PALETTE := {
	&"grass": Color("6f9d4f"), &"grass_dark": Color("5b8743"), &"trunk": Color("6b4a2f"),
	&"leaves": Color("3f7a3a"), &"leaves_light": Color("5a9a45"), &"rock": Color("8b8f87"), &"mud": Color("5a4330"),
}


func _ready() -> void:
	_environment()
	_ground()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 # (the same clearing every time: reproducible greybox)
	for i in 34:
		var a := TAU * float(i) / 34.0 + rng.randf_range(-0.05, 0.05)
		var r := RADIUS + rng.randf_range(-1.5, 3.0)
		_tree(Vector3(cos(a) * r, 0.0, sin(a) * r), rng.randf_range(0.8, 1.35))
	for i in 7:
		var a := rng.randf() * TAU
		var r := rng.randf_range(8.0, RADIUS - 4.0)
		var s := rng.randf_range(0.6, 1.6)
		_rock(Vector3(cos(a) * r, 0.0, sin(a) * r), s)
		rocks.append({centre = Vector2(cos(a) * r, sin(a) * r), radius = 0.75 * s})
	_mud_pool(Vector3(-9.0, 0.02, -6.0))
	_walls()


func _environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 1.0
	sun.light_color = Color("fff2dc")
	sun.shadow_enabled = true
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("7fb2e0")
	mat.sky_horizon_color = Color("cfe3d6")
	mat.ground_horizon_color = Color("9cb88a")
	sky.sky_material = mat
	env.sky = sky
	# (a soft, even fill instead of the bright sky light, and a light fog for depth: the first try washed every colour
	# out to near white)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9fb8c8")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color("b9cfc2")
	env.fog_density = 0.004
	env.fog_sky_affect = 0.3
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _ground() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(RADIUS * 4.0, 1.0, RADIUS * 4.0)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(RADIUS * 4.0, RADIUS * 4.0)
	mesh.mesh = plane
	mesh.material_override = _flat(PALETTE[&"grass"])
	add_child(mesh)
	var inner := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = RADIUS * 0.55
	disc.bottom_radius = RADIUS * 0.55
	disc.height = 0.02
	disc.radial_segments = 24
	inner.mesh = disc
	inner.position.y = 0.01
	inner.material_override = _flat(PALETTE[&"grass_dark"])
	add_child(inner)


func _tree(at: Vector3, s: float) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.scale = Vector3.ONE * s
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.25
	tm.bottom_radius = 0.35
	tm.height = 2.0
	tm.radial_segments = 6
	trunk.mesh = tm
	trunk.position.y = 1.0
	trunk.material_override = _flat(PALETTE[&"trunk"])
	tree.add_child(trunk)
	for k in 2:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 1.6 - k * 0.45
		cm.height = 2.4 - k * 0.5
		cm.radial_segments = 7
		cone.mesh = cm
		cone.position.y = 2.6 + k * 1.2
		cone.material_override = _flat(PALETTE[&"leaves"] if k == 0 else PALETTE[&"leaves_light"])
		tree.add_child(cone)
	add_child(tree)


func _rock(at: Vector3, s: float) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.75 * s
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
	mesh.material_override = _flat(PALETTE[&"rock"])
	body.add_child(mesh)
	add_child(body)


func _mud_pool(at: Vector3) -> void:
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.2
	cm.bottom_radius = 3.2
	cm.height = 0.02
	cm.radial_segments = 12
	pool.mesh = cm
	pool.position = at
	pool.material_override = _flat(PALETTE[&"mud"])
	add_child(pool)


func _walls() -> void:
	# (invisible boundary: a ring of boxes just inside the tree line)
	for i in 24:
		var a := TAU * float(i) / 24.0
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(7.5, 4.0, 1.0)
		shape.shape = box
		body.add_child(shape)
		body.position = Vector3(cos(a) * (RADIUS - 1.0), 2.0, sin(a) * (RADIUS - 1.0))
		body.rotation.y = -a + PI / 2.0
		add_child(body)


static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	return m
