extends Node3D
## Loot on the ground, MOBA style: no Carve button. A broken part drops a shard where it broke; the fallen monster
## bursts into a pile of gems. Walk over loot (or wait: it flies to you on its own after a moment, so nothing is ever
## lost) and it flies into your bag with a "+N item" pop-up. Saving stays in the rules: part and win rewards are
## saved the moment they happen; picking up the fallen monster's pile triggers the once-per-hunt carve bonus.

signal collected(items: Dictionary, is_carcass: bool)

const PICKUP_RADIUS := 2.4 # (metres: walk this close and it is yours)
const AUTO_AFTER_PART := 8.0 # (seconds before a part shard flies to the hunter anyway)
const AUTO_AFTER_CARCASS := 1.6 # (the win pile comes to you quickly: the end screen follows)
const COLOURS := {&"part": Color(0.95, 0.55, 0.25), &"common": Color(0.55, 0.85, 0.45), &"rare": Color(0.55, 0.65, 1.0),
	&"essence": Color(0.95, 0.5, 1.0), &"bonus": Color(1.0, 0.85, 0.35), &"card": Color(0.98, 0.95, 0.8)}

var hunter: Node3D
var _drops: Array = [] # [{node, items, carcass, age, auto, flying}]


## Drops loot at a ground point: one gem per item kind, scattered in a little burst.
func spawn(at: Vector3, items: Dictionary, carcass: bool) -> void:
	if items.is_empty():
		return
	var pile := Node3D.new()
	pile.position = Vector3(at.x, 0.0, at.z)
	add_child(pile)
	var i := 0
	for id in items:
		var gem := MeshInstance3D.new()
		var mesh: PrimitiveMesh = PrismMesh.new() if i % 2 == 0 else SphereMesh.new()
		if mesh is PrismMesh:
			(mesh as PrismMesh).size = Vector3(0.7, 0.85, 0.7)
		else:
			(mesh as SphereMesh).radius = 0.4
			(mesh as SphereMesh).height = 0.8
			(mesh as SphereMesh).radial_segments = 8
			(mesh as SphereMesh).rings = 4
		gem.mesh = mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = _colour(String(id))
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.35 # (a glow that keeps the colour: stronger washed it out to white)
		gem.material_override = m
		pile.add_child(gem)
		# (a little pop out from the spot, landing in a ring)
		var a := TAU * float(i) / float(maxi(1, items.size())) + 0.4
		var land := Vector3(cos(a), 0.45, sin(a)) * (1.1 if carcass else 0.4) + Vector3(0, 0.45, 0)
		gem.position = Vector3(0, 1.2, 0)
		var tw := gem.create_tween()
		tw.tween_property(gem, ^"position", land + Vector3(0, 0.9, 0), 0.18).set_ease(Tween.EASE_OUT)
		tw.tween_property(gem, ^"position", land, 0.22).set_ease(Tween.EASE_IN)
		i += 1
	# (a coloured beam of light over the pile, so loot is easy to spot from across a clearing)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.35
	cyl.height = 6.0
	cyl.radial_segments = 8
	beam.mesh = cyl
	beam.position.y = 3.0
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(_best_colour(items), 0.35)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pile.add_child(beam)
	_drops.append({node = pile, items = items.duplicate(), carcass = carcass, age = 0.0,
		auto = AUTO_AFTER_CARCASS if carcass else AUTO_AFTER_PART, flying = false})


## The beam takes the colour of the best thing in the pile (essence > rare > part > common).
func _best_colour(items: Dictionary) -> Color:
	for kind in ["essence", "rare", "part"]:
		for id in items:
			var c := _colour(String(id))
			if c == COLOURS[StringName(kind)]:
				return c
	return COLOURS[&"common"]


func _colour(id: String) -> Color:
	if id == "carve_bonus":
		return COLOURS[&"bonus"]
	if id.ends_with("_card"):
		return COLOURS[&"card"]
	for kind in [&"part", &"common", &"rare"]:
		if id.ends_with("_" + String(kind)):
			return COLOURS[kind]
	return COLOURS[&"essence"]


func pending() -> int:
	return _drops.size()


func _process(delta: float) -> void:
	if hunter == null:
		return
	var me := hunter.global_position
	for d in _drops.duplicate():
		var pile: Node3D = d.node
		d.age += delta
		for gem in pile.get_children():
			if gem.mesh is CylinderMesh:
				continue # (the beam stands still)
			gem.rotation.y += delta * 2.5
		if d.flying:
			continue
		var near := Vector2(pile.global_position.x - me.x, pile.global_position.z - me.z).length() <= PICKUP_RADIUS
		if near or d.age >= d.auto:
			_fly(d)


## Flies the pile into the hunter, then reports it collected.
func _fly(d: Dictionary) -> void:
	d.flying = true
	var pile: Node3D = d.node
	var tw := pile.create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(hunter):
			pile.global_position = pile.global_position.lerp(hunter.global_position + Vector3(0, 1.2, 0), k)
			pile.scale = Vector3.ONE * (1.0 - 0.7 * k), 0.0, 1.0, 0.35)
	tw.tween_callback(func() -> void:
		_drops.erase(d)
		collected.emit(d.items, d.carcass)
		pile.queue_free())
