extends Node3D
## The greybox forest clearing: ground, a ring of low-poly trees, rocks, a mud pool, invisible boundary walls, sun,
## sky and fog. Built in code from primitives (no external assets) in the low-poly palette of the Emerald Forest.

const World := preload("res://simulation/world_rules.gd")
const RADIUS := World.CLEARING_RADIUS

## Real stylised models (Quaternius Ultimate Nature Pack, CC0) replace the old cone-and-sphere
## greybox: three tree shapes, three rocks, bushes with berries, plants and flowers.
const TREE_SCENES: Array[PackedScene] = [
	preload("res://assets/nature/CommonTree_1.fbx"),
	preload("res://assets/nature/CommonTree_2.fbx"),
	preload("res://assets/nature/CommonTree_3.fbx"),
]
const ROCK_SCENES: Array[PackedScene] = [
	preload("res://assets/nature/Rock_1.fbx"),
	preload("res://assets/nature/Rock_2.fbx"),
	preload("res://assets/nature/Rock_Moss_1.fbx"),
]
const BUSH_SCENES: Array[PackedScene] = [
	preload("res://assets/nature/Bush_1.fbx"),
	preload("res://assets/nature/Bush_2.fbx"),
	preload("res://assets/nature/BushBerries_1.fbx"),
]
const PLANT_SCENE: PackedScene = preload("res://assets/nature/Plant_1.fbx")
const FLOWER_SCENE: PackedScene = preload("res://assets/nature/Flowers.fbx")
## As loaded the trees are 2.5-3.5 m; the forest wall wants 5-6 m.
const TREE_SCALE := 1.9

## The rocks as data ({centre: Vector2, radius}) so the monster simulation steers around them.
var rocks: Array = []
const PALETTE := {
	&"grass": Color("6f9d4f"), &"grass_dark": Color("5b8743"), &"trunk": Color("6b4a2f"),
	&"leaves": Color("3f7a3a"), &"leaves_light": Color("5a9a45"), &"rock": Color("8b8f87"), &"mud": Color("5a4330"),
}


func _ready() -> void:
	_environment()
	_ground()
	var layout := World.clearing_layout()
	for tree in layout.trees:
		_tree(Vector3(tree.centre.x, 0, tree.centre.y), tree.scale)
	rocks = layout.rocks
	for rock in rocks:
		_rock(Vector3(rock.centre.x, 0, rock.centre.y), rock.scale)
	_mud_pool(Vector3(-9.0, 0.02, -6.0))
	# Continuous terrain shader replaces the older solid circular grass overlays.
	_bush_ring()
	_decor()
	_walls()


func _environment() -> void:
	add_environment(self)


## Sun, sky, soft fill and light fog: shared by every Emerald Forest view.
static func add_environment(parent: Node) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 1.05
	sun.light_color = Color("fff0d5") # (a warm afternoon sun: warm lights against cooler shade read as depth)
	sun.shadow_enabled = true
	parent.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("4f8fd0")
	mat.sky_horizon_color = Color("b9d6dc")
	mat.ground_horizon_color = Color("6f8f5c")
	sky.sky_material = mat
	env.sky = sky
	# (look pass: the earlier settings washed every colour out to pale yellow-green. Less flat fill light, a cooler
	# shade, a filmic curve with more contrast and saturation; the forest reads as green again)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6f8aa3")
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.05
	env.adjustment_brightness = 0.96
	# (style pass: a soft glow so emissives — tier tints, eyes, telegraph flashes — bloom a little,
	# the way effects read in a polished MOBA; kept faint so nothing washes out)
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color("a6c2b8")
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.25
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)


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
	# Fill the fixed camera's far corners even when a large monster/long-range shot pulls it back.
	# The collision floor and circular movement walls above keep their original dimensions.
	plane.size = Vector2(RADIUS * 4.0, RADIUS * 4.0) + Vector2.ONE * 512.0
	mesh.mesh = plane
	var terrain := ShaderMaterial.new()
	terrain.shader = preload("res://client/art/terrain.gdshader")
	preload("res://client/art/terrain_surface.gd").apply(terrain)
	terrain.set_shader_parameter("pool_size", 3.2)
	mesh.material_override = terrain
	add_child(mesh)
	var inner := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = RADIUS * 0.55
	disc.bottom_radius = RADIUS * 0.55
	disc.height = 0.02
	disc.radial_segments = 24
	inner.mesh = disc
	inner.position.y = 0.01
	inner.visible = false
	add_child(inner)


func _tree(at: Vector3, s: float) -> void:
	# (a real tree model, variant chosen deterministically from the position; the old cone tree is gone)
	var tree: Node3D = TREE_SCENES[absi(int(at.x * 13.0 + at.z * 7.0)) % TREE_SCENES.size()].instantiate()
	tree.position = at
	tree.rotation.y = absi(int(at.x)) * 1.7 + absi(int(at.z)) * 2.3
	tree.scale = Vector3.ONE * s * TREE_SCALE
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
	# (a real rock model, scaled to match the collision sphere)
	var model: Node3D = ROCK_SCENES[absi(int(at.x * 11.0 + at.z * 5.0)) % ROCK_SCENES.size()].instantiate()
	model.rotation.y = absi(int(at.x)) * 2.1
	model.scale = Vector3.ONE * s * 1.6
	body.add_child(model)
	add_child(body)


## A ring of bushes and berry bushes just inside the tree line: the arena edge reads as a thicket
## instead of a flat circle ending at cones. (Decor only — no collision, the walls below bound play.)
func _bush_ring() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in 26:
		var a := TAU * float(i) / 26.0 + rng.randf_range(-0.1, 0.1)
		var d := RADIUS - rng.randf_range(0.5, 3.5)
		var bush: Node3D = BUSH_SCENES[rng.randi() % BUSH_SCENES.size()].instantiate()
		bush.position = Vector3(cos(a) * d, 0, sin(a) * d)
		bush.rotation.y = rng.randf() * TAU
		bush.scale = Vector3.ONE * rng.randf_range(0.9, 1.7)
		add_child(bush)


## Big soft patches of lighter and darker grass over the clearing (one MultiMesh, seeded): the ground reads as
## terrain with variation instead of one flat colour, the way a polished MOBA arena does.
func _grass_patches() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.015
	disc.radial_segments = 20
	mm.mesh = disc
	var count := 26
	mm.instance_count = count
	for i in count:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, RADIUS - 2.0)
		var light := rng.randf() < 0.5
		var c := (PALETTE[&"leaves_light"] if light else PALETTE[&"grass_dark"]) \
			.lerp(PALETTE[&"grass"], 0.55) # (soft: half-way to the base colour, no hard edges)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(rng.randf_range(2.5, 5.5), 1.0, rng.randf_range(2.5, 5.5))),
			Vector3(p.x, 0.008, p.y)))
		mm.set_instance_color(i, c)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Scattered grass tufts and small flowers over the clearing (two MultiMesh draw calls, seeded so the same
## meadow every hunt). Keeps clear of the rocks, the mud pool and the camp.
func _decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mud := Vector2(-9.0, -6.0)
	var spots := []
	while spots.size() < 160:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.0, RADIUS - 1.0)
		if p.distance_to(mud) < 4.5:
			continue
		var blocked := false
		for rock in rocks:
			if p.distance_to(rock.centre) < float(rock.radius) + 1.0:
				blocked = true
				break
		if not blocked:
			spots.append(p)
	var flower_spots := []
	for i in spots.size():
		if i % 3 == 0:
			flower_spots.append(spots[i])
	_tuft_ring(spots, rng, 0.16, PALETTE[&"grass_dark"], PALETTE[&"leaves_light"])
	_tuft_ring(flower_spots, rng, 0.07, Color("f2ead0"), Color("f7d94c"))
	# (real plants and flowers among the tufts: the meadow has recognizable life in it)
	for i in spots.size():
		if i % 5 == 0:
			var plant: Node3D = PLANT_SCENE.instantiate()
			var p: Vector2 = spots[i]
			plant.position = Vector3(p.x, 0, p.y)
			plant.rotation.y = rng.randf() * TAU
			plant.scale = Vector3.ONE * rng.randf_range(0.5, 0.9)
			add_child(plant)
		elif i % 5 == 2:
			var flower: Node3D = FLOWER_SCENE.instantiate()
			var p: Vector2 = spots[i]
			flower.position = Vector3(p.x, 0, p.y)
			flower.rotation.y = rng.randf() * TAU
			flower.scale = Vector3.ONE * rng.randf_range(0.5, 0.8)
			add_child(flower)

## One MultiMesh of tiny grass cones at the given points (and flowers as pale dots among them).
func _tuft_ring(spots: Array, rng: RandomNumberGenerator, size: float, a: Color, b: Color) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = size
	cone.height = size * 1.4
	cone.radial_segments = 4
	cone.rings = 1
	mm.mesh = cone
	mm.instance_count = spots.size()
	for i in spots.size():
		var p: Vector2 = spots[i]
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.1)),
			Vector3(p.x, cone.height * 0.5, p.y))
		mm.set_instance_transform(i, t)
		mm.set_instance_color(i, a.lerp(b, rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _mud_pool(at: Vector3) -> void:
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.2
	cm.bottom_radius = 3.2
	cm.height = 0.02
	cm.radial_segments = 12
	pool.mesh = cm
	pool.visible = false # Mud is blended into the continuous ground material.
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
