extends Node3D
## The Emerald Forest, shown: grass ground, lighter clearings for each area, dirt paths between them, a camp with a
## tent and fire, a nest of bristle mounds, rocks, and a thick tree line around the walkable ground. Everything comes
## from the world's shape (simulation/world_forest.gd), so what looks walkable is what the rules allow.
## Licensed CC0 trees are batched as MultiMeshes; landmarks and foliage are original geometry.

const Landmarks := preload("res://client/art/forest_landmarks.gd")
const Props := preload("res://client/art/forest_props.gd")
const Clearing := preload("res://client/world/clearing.gd")
const TREE_SPACING := 3.4 # (metres between tree candidates)
const TREE_BAND := 14.0 # (how deep the forest is drawn beyond the walkable edge)
const TREE_EDGE := 1.6 # (no tree closer than this to the walkable edge)

const PALETTE := {
	&"ground": Color("365440"), &"clearing": Color("476d50"), &"camp": Color("58785a"), &"path": Color("7a6044"),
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
	# Paths and clearings are blended in the single ground shader.
	_camp(world.camp)
	Props.camp(self, world.camp)
	var landmarks := Landmarks.new()
	landmarks.name="Landmarks"
	landmarks.world=world
	add_child(landmarks)
	for rock in world.obstacles:
		if rock.get("kind") in [&"camp_shelter",&"landmark"]:_prop_blocker(rock)
		else:_rock(rock.centre, float(rock.radius))
	_trees(lo, hi)
	_ground_cover(lo, hi)


func set_observer(observer: Node3D, camera: Camera3D) -> void:
	get_node("Landmarks").set_observer(observer,camera)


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
	# The camera may see past the tree band at maximum zoom. Extend visuals only;
	# the floor collider above and authoritative walk boundaries retain their original size.
	plane.size = size + Vector2.ONE * 512.0
	mesh.mesh = plane
	mesh.position = Vector3(centre.x, 0.0, centre.y)
	var terrain := ShaderMaterial.new()
	terrain.shader = preload("res://client/art/terrain.gdshader")
	preload("res://client/art/terrain_surface.gd").apply(terrain)
	var starts := PackedVector4Array()
	var ends := PackedVector4Array()
	for route in world.paths:
		var a: Vector2 = world.area(route.a).centre
		var b: Vector2 = world.area(route.b).centre
		starts.append(Vector4(a.x, a.y, float(route.half_width) * 0.44, float(route.half_width)))
		ends.append(Vector4(b.x, b.y, 0, 0))
	while starts.size() < 8:
		starts.append(Vector4.ZERO)
		ends.append(Vector4.ZERO)
	terrain.set_shader_parameter("route_count", mini(world.paths.size(), 8))
	terrain.set_shader_parameter("routes_a", starts)
	terrain.set_shader_parameter("routes_b", ends)
	var areas := PackedVector4Array()
	var biome_ids := {&"camp":0,&"meadow":1,&"grove":2,&"hollow":3,&"nest":4}
	for area in world.areas:
		areas.append(Vector4(area.centre.x,area.centre.y,float(area.radius),float(biome_ids.get(area.id,1))))
	while areas.size()<8:areas.append(Vector4.ZERO)
	terrain.set_shader_parameter("area_count",mini(world.areas.size(),8))
	terrain.set_shader_parameter("areas",areas)
	var tint: Dictionary = world.get("tint") if world.get("tint") is Dictionary else {}
	if tint.has("moss_dark"): terrain.set_shader_parameter("moss_dark", tint.moss_dark)
	if tint.has("moss_light"): terrain.set_shader_parameter("moss_light", tint.moss_light)
	if tint.has("earth"): terrain.set_shader_parameter("earth_color", tint.earth)
	if tint.has("region"): terrain.set_shader_parameter("region_override", tint.region)
	terrain.set_shader_parameter("camp_center", world.camp)
	terrain.set_shader_parameter("camp_size", 4.0)
	mesh.material_override = terrain
	add_child(mesh)


func _camp(at: Vector2) -> void:
	# (a tent and a camp fire: the safe place to start, rest and return to)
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


func _prop_blocker(obstacle: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name="CampShelterBlocker" if obstacle.get("kind")==&"camp_shelter" else "LandmarkBlocker"
	body.position=Vector3(obstacle.centre.x,0,obstacle.centre.y)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius=float(obstacle.radius)
	cylinder.height=float(obstacle.get("height",3.2))
	shape.shape=cylinder
	shape.position.y=cylinder.height/2.0
	body.add_child(shape)
	add_child(body)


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
	mesh.material_override = _surface(Color("687b75"), Color("3b504c"), 0.12)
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
			var landmark_clear := true
			var landmarks := get_node_or_null("Landmarks")
			if landmarks!=null:
				for placement in landmarks.placements+landmarks.islands:
					if p.distance_to(placement.at)<5.5:landmark_clear=false;break
			if landmark_clear and not world.inside(p, -TREE_EDGE) and world.inside(p, -TREE_BAND):
				spots.append({at = p, scale = s, turn = rng.randf() * TAU})
			z += TREE_SPACING
		x += TREE_SPACING
	return spots


func _trees(lo: Vector2, hi: Vector2) -> void:
	var spots := tree_spots(lo, hi)
	tree_count=spots.size()
	for variant in Clearing.TREE_SCENES.size():
		var group := []
		for i in spots.size():
			if i%Clearing.TREE_SCENES.size()==variant:group.append(spots[i])
		var source: Node3D=Clearing.TREE_SCENES[variant].instantiate()
		_batch_tree_parts(source,Transform3D.IDENTITY,group,str(variant))
		source.free()

func _batch_tree_parts(node: Node, parent_transform: Transform3D, spots: Array, label: String) -> void:
	var local := parent_transform
	if node is Node3D:local=parent_transform*node.transform
	if node is MeshInstance3D:
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=_tinted_tree(node.mesh)
		mm.instance_count=spots.size()
		for i in spots.size():
			var spot: Dictionary=spots[i]
			var scale_value := float(spot.scale)*Clearing.TREE_SCALE
			var basis := Basis(Vector3.UP,float(spot.turn)).scaled(Vector3.ONE*scale_value)
			mm.set_instance_transform(i,Transform3D(basis,Vector3(spot.at.x,0,spot.at.y))*local)
		var batch := MultiMeshInstance3D.new()
		batch.name="ForestTreeBatch"+label+String(node.name)
		batch.multimesh=mm
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
	for child in node.get_children():_batch_tree_parts(child,local,spots,label)


## A world's foliage tint (world.tint.foliage, a colour multiplier) on a copy of a tree mesh's materials.
func _tinted_tree(mesh: Mesh) -> Mesh:
	var tint: Dictionary = world.get("tint") if world.get("tint") is Dictionary else {}
	if not tint.has("foliage") or not mesh is ArrayMesh: return mesh
	var copy: ArrayMesh = mesh.duplicate()
	for s in copy.get_surface_count():
		var m := copy.surface_get_material(s)
		if m is BaseMaterial3D:
			var tinted: BaseMaterial3D = m.duplicate()
			tinted.albedo_color = tinted.albedo_color * Color(tint.foliage)
			copy.surface_set_material(s, tinted)
	return copy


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
	(node.material_override as StandardMaterial3D).cull_mode=BaseMaterial3D.CULL_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # (hundreds of trees: no shadows on phones)
	add_child(node)


# Original, seeded painterly colour variation. Shared cached textures avoid per-object resources.
static var _surfaces: Dictionary = {}
static func _surface(light: Color, dark: Color, frequency: float) -> StandardMaterial3D:
	var key := str(light, dark, frequency)
	if _surfaces.has(key):
		return _surfaces[key]
	var noise := FastNoiseLite.new()
	noise.seed = 241
	noise.frequency = frequency
	noise.fractal_octaves = 3
	var ramp := Gradient.new()
	ramp.set_color(0, dark)
	ramp.set_color(1, light)
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.055
	material.roughness = 0.95
	_surfaces[key] = material
	return material


func _ground_cover(lo: Vector2, hi: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 812
	var grasses: Array = []
	var flowers: Array = []
	for i in 3400:
		var at := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
		if not world.inside(at, 0.7) or (world.inside(at, 4.0) and rng.randf() > 0.18):
			continue
		# Keep camp centre and approach routes visually clear; decoration never changes collision.
		if at.distance_to(world.camp) < 7.0 or at.distance_to(world.nest)<6.0:
			continue
		var on_route := false
		for route in world.paths:
			var a: Vector2=world.area(route.a).centre
			var b: Vector2=world.area(route.b).centre
			if at.distance_to(world._closest_on(a,b,at))<1.6:on_route=true;break
		if on_route:continue
		var spot := {at = at, scale = rng.randf_range(0.55, 1.1), turn = rng.randf() * TAU}
		grasses.append(spot)
		if i % 11 == 0:
			flowers.append(spot)
	var tuft := Props.fern_mesh()
	_multimesh(tuft, world.tint.get("grass", Color("658f68")) if world.get("tint") is Dictionary else Color("658f68"), grasses, 0.03)
	var bloom := SphereMesh.new()
	bloom.radius = 0.12
	bloom.height = 0.14
	bloom.radial_segments = 6
	bloom.rings = 3
	_multimesh(bloom, Color("e7cf93"), flowers, 0.28)
	# Broken aether waystones sit OUTSIDE the walkable area and frame each clearing.
	for area in world.areas:
		for side in [-1.0, 1.0]:
			var at: Vector2 = area.centre + Vector2(side * (float(area.radius) + 1.8), -2.0)
			if world.inside(at, -0.5):
				continue
			var stone := MeshInstance3D.new()
			var pillar := BoxMesh.new()
			pillar.size = Vector3(1.2, 2.8, 1.1)
			stone.mesh = pillar
			stone.position = Vector3(at.x, 1.3, at.y)
			stone.rotation = Vector3(0.06 * side, 0.3, 0.12 * side)
			stone.material_override = _surface(Color("738a83"), Color("354b4b"), 0.1)
			add_child(stone)
			var rune := MeshInstance3D.new()
			var gem := PrismMesh.new()
			gem.size = Vector3(0.22, 0.7, 0.13)
			rune.mesh = gem
			rune.position = stone.position + Vector3(0, 0.45, 0.6)
			var glow := Clearing._flat(Color("78c5c1"))
			glow.emission_enabled = true
			glow.emission = Color("4b949b")
			rune.material_override = glow
			add_child(rune)
