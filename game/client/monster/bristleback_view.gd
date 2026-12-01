extends AnimatableBody3D
## Shows the Bristleback that the simulation runs: follows its position and facing, poses for each state (hoof scrape
## before a charge, head down before a sweep, rearing before a stomp, wobbling when staggered, panting when
## exhausted, a red glow in rage, tipping over when defeated), hides broken parts, and draws each attack's warning on
## the ground, filling up as the wind-up runs out. Greybox boxes for now; the real model replaces the meshes later.

const Geo := preload("res://simulation/geometry.gd")

var definition: Dictionary = {}
var plates := {}
var core_mesh: MeshInstance3D
var sim: RefCounted # (simulation/monster_sim.gd)
var _rig: Node3D # (everything that poses: pitched, rolled, bobbed)
var _head: Node3D
var _tusks: Array[Node3D] = []
var _mane: Node3D
var _mats: Array[StandardMaterial3D] = []
var _eyes: StandardMaterial3D
var _telegraph: MeshInstance3D
var _telegraph_fill: MeshInstance3D
var _tele_mat: StandardMaterial3D
var _fill_mat: StandardMaterial3D
var _tele_start := 0
var _tele_ticks := 1
var _tele_attack := &""
var _anim_paused_until := 0.0
var _t := 0.0


func _ready() -> void:
	add_to_group(&"lockable")
	set_meta(&"size", 5.5 if definition.get("geometry") == &"colossus" else 3.0)
	set_meta(&"display_name", definition.get("name","Bristleback"))
	sync_to_physics = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.2, 4.4)
	shape.shape = box
	shape.position.y = 1.1
	add_child(shape)
	_rig = Node3D.new()
	add_child(_rig)
	if definition.get("geometry") == &"colossus":
		_build_colossus()
	else:
		var body := _box(_rig, Vector3(2.4, 2.0, 4.0), Vector3(0, 1.3, 0), Color("7a5a44"))
		body.name = "Body"
		_head = Node3D.new()
		_head.position = Vector3(0, 1.4, -2.2)
		_rig.add_child(_head)
		_box(_head, Vector3(1.6, 1.4, 1.4), Vector3(0, 0, -0.3), Color("6a4c39"))
		_box(_head, Vector3(0.7, 0.5, 0.4), Vector3(0, -0.25, -1.1), Color("c9907a")) # (snout)
		for side in [-1.0, 1.0]:
			var tusk := _box(_head, Vector3(0.16, 0.16, 1.0), Vector3(side * 0.55, -0.35, -1.3), Color("ece3cf"))
			tusk.rotation.x = -0.35
			_tusks.append(tusk)
			var eye := _box(_head, Vector3(0.16, 0.16, 0.06), Vector3(side * 0.45, 0.25, -1.01), Color("1b1410"))
			if _eyes == null:
				_eyes = eye.material_override
			else:
				eye.material_override = _eyes
		_mats.erase(_eyes) # (the hit flash must not switch off the rage glow in its eyes)
		_mane = _box(_rig, Vector3(1.9, 0.7, 3.2), Vector3(0, 2.5, 0.1), Color("4a3b33"))
		for side in [-1.0, 1.0]:
			for z in [-1.3, 1.3]:
				_box(_rig, Vector3(0.55, 1.0, 0.55), Vector3(side * 0.85, 0.35, z), Color("5f4535"))
		_box(_rig, Vector3(0.18, 0.18, 0.7), Vector3(0, 1.8, 2.3), Color("5f4535")) # (tail)
	_tele_mat = _ground_mat(Color(1.0, 0.25, 0.15, 0.22))
	_fill_mat = _ground_mat(Color(1.0, 0.3, 0.1, 0.45))
	_telegraph = MeshInstance3D.new()
	_telegraph.material_override = _tele_mat
	_telegraph.top_level = true
	_telegraph.visible = false
	add_child(_telegraph)
	_telegraph_fill = MeshInstance3D.new()
	_telegraph_fill.material_override = _fill_mat
	_telegraph_fill.top_level = true
	_telegraph_fill.visible = false
	add_child(_telegraph_fill)


func _build_colossus() -> void:
	_box(_rig,Vector3(2.2,2.2,1.8),Vector3(0,2.1,0),Color("596b53"))
	_head = Node3D.new()
	_head.position = Vector3(0,3.7,0)
	_rig.add_child(_head)
	var face := _box(_head,Vector3(1.2,1.1,1),Vector3.ZERO,Color("7f946c"))
	_eyes = face.material_override
	for side in [-1.0,1.0]:
		_box(_rig,Vector3(0.8,1.5,0.8),Vector3(side*0.7,0.7,0),Color("495f43"))
		_box(_rig,Vector3(0.9,2.2,1),Vector3(side*1.7,2,0),Color("6f8167"))
	for part in definition.parts:
		if part.id == definition.core:
			core_mesh = _box(_rig,Vector3(0.7,0.9,0.3),Vector3(0,2.5,-1.01),Color("62e9ce"))
			continue
		var x := float(part.local.x)
		plates[part.id] = _box(_rig,Vector3(0.95,1.2,0.35),Vector3(x,2.4,-1.18),Color("95aa70"))
	_mane = Node3D.new()
	_rig.add_child(_mane)


func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = at
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.9
	mi.material_override = m
	_mats.append(m)
	parent.add_child(mi)
	return mi


static func _ground_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	return m


## Simulation events about the monster.
func on_sim_event(e: Dictionary, tick: int) -> void:
	match e.type:
		&"telegraph":
			_tele_start = tick
			_tele_ticks = int(e.ticks)
			_tele_attack = e.attack
			_telegraph.visible = true
			_telegraph_fill.visible = true
		&"attack_active", &"staggered", &"interrupted", &"monster_dead":
			_telegraph.visible = false
			_telegraph_fill.visible = false
		&"part_broken":
			if e.part == &"tusks":
				for t in _tusks:
					t.scale = Vector3(1, 1, 0.35) # (snapped short)
			elif e.part == &"mane":
				_mane.scale = Vector3(0.8, 0.45, 0.8)
		&"enraged":
			_set_rage(true)
		&"calmed":
			_set_rage(false)
		&"part_hit":
			_flash()


func _set_rage(on: bool) -> void:
	_eyes.emission_enabled = on
	_eyes.emission = Color(1.0, 0.2, 0.1)
	_eyes.emission_energy_multiplier = 3.0
	_eyes.albedo_color = Color(1.0, 0.25, 0.1) if on else Color("1b1410")


func _flash() -> void:
	for m in _mats:
		m.emission_enabled = true
		m.emission = Color(1, 1, 1)
		m.emission_energy_multiplier = 0.35
	get_tree().create_timer(0.07).timeout.connect(func() -> void:
		for m in _mats:
			m.emission_enabled = false)


## Hit-stop: the monster's pose holds still for a moment (visual only).
func hit_stop(ms: int) -> void:
	_anim_paused_until = _t + ms / 1000.0


func sync(tick: int, delta: float) -> void:
	if sim == null:
		return
	_t += delta
	var target := Vector3(sim.pos.x, 0.0, sim.pos.y)
	global_position = global_position.lerp(target, clampf(delta * 30.0, 0.0, 1.0)) if global_position.distance_to(target) < 3.0 else target
	rotation.y = atan2(-sim.facing.x, -sim.facing.y)
	if _t >= _anim_paused_until:
		_pose(tick)
	_update_telegraph(tick)
	for id in plates:
		plates[id].visible = not sim.broken.has(id)
	if core_mesh != null:
		core_mesh.visible = sim.part_available(definition.core)


func _pose(tick: int) -> void:
	var s: StringName = sim.state
	var pitch := 0.0
	var roll := 0.0
	var bob := 0.0
	var head_pitch := 0.0
	var k := float(tick - _tele_start) / float(maxi(1, _tele_ticks))
	if not sim.aware:
		# (grazing: head down, rooting about)
		head_pitch = 0.55 + sin(_t * 2.5) * 0.12
		_head.rotation.y = sin(_t * 0.9) * 0.3
	match s:
		&"approach", &"roam":
			bob = absf(sin(_t * (9.0 if s == &"approach" else 6.0))) * 0.12
		&"flee":
			bob = absf(sin(_t * 11.0)) * 0.16 # (a limping run home)
			roll = sin(_t * 5.5) * 0.06
			head_pitch = 0.3
		&"resting":
			# (asleep in the nest: low, slow breathing)
			bob = -0.35 + (sin(_t * 1.6) * 0.5 + 0.5) * 0.06
			head_pitch = 0.7
		&"windup":
			match sim.attack:
				&"charge":
					head_pitch = 0.35
					roll = sin(_t * 30.0) * 0.04 # (hoof scrape shudder)
					pitch = 0.08
				&"tusk_sweep":
					head_pitch = 0.45 * k
				&"stomp":
					pitch = -0.4 * k # (rears up)
		&"active":
			match sim.attack:
				&"charge":
					pitch = 0.12
					bob = absf(sin(_t * 16.0)) * 0.18
					head_pitch = 0.3
				&"tusk_sweep":
					_head.rotation.y = lerpf(_head.rotation.y, -0.9, 0.5)
				&"stomp":
					pitch = 0.1
		&"staggered":
			roll = sin(_t * 7.0) * 0.18
			head_pitch = 0.5
		&"exhausted":
			bob = (sin(_t * 6.0) * 0.5 + 0.5) * 0.08
			head_pitch = 0.55
		&"dead":
			roll = lerpf(_rig.rotation.z, PI / 2.0, 0.08)
	if sim.aware and not (s == &"active" and sim.attack == &"tusk_sweep"):
		_head.rotation.y = lerpf(_head.rotation.y, 0.0, 0.2)
	_rig.rotation.x = lerpf(_rig.rotation.x, -pitch, 0.25)
	_rig.rotation.z = roll if s == &"dead" else lerpf(_rig.rotation.z, roll, 0.4)
	_rig.position.y = bob
	_head.rotation.x = lerpf(_head.rotation.x, head_pitch, 0.25)


func _update_telegraph(tick: int) -> void:
	if not _telegraph.visible or sim.state != &"windup":
		_telegraph.visible = false
		_telegraph_fill.visible = false
		return
	var k := clampf(float(tick - _tele_start) / float(maxi(1, _tele_ticks)), 0.0, 1.0)
	var shape: Dictionary = sim.attack_shape(_tele_attack)
	_telegraph.mesh = _shape_mesh(shape, 1.0)
	_telegraph_fill.mesh = _shape_mesh(shape, k)
	_fill_mat.albedo_color.a = 0.25 + 0.4 * k


## A flat mesh of an attack shape on the ground; `fill` 0..1 grows it from its origin (the warning filling up).
static func _shape_mesh(shape: Dictionary, fill: float) -> Mesh:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_shape(im,shape,fill)
	im.surface_end()
	return im

static func _add_shape(im: ImmediateMesh, shape: Dictionary, fill: float) -> void:
	var y := 0.06 + fill * 0.01
	match shape.kind:
		&"cross":
			for arm in shape.arms:
				_add_shape(im,arm,fill)
		&"circle":
			var c: Vector2 = shape.centre
			var r := float(shape.radius) * fill
			for i in 32:
				var a0 := TAU * i / 32.0
				var a1 := TAU * (i + 1) / 32.0
				im.surface_add_vertex(Vector3(c.x, y, c.y))
				im.surface_add_vertex(Vector3(c.x + cos(a0) * r, y, c.y + sin(a0) * r))
				im.surface_add_vertex(Vector3(c.x + cos(a1) * r, y, c.y + sin(a1) * r))
		&"sector":
			var c: Vector2 = shape.centre
			var f: Vector2 = shape.facing
			var r := float(shape.radius) * fill
			var half := float(shape.half_angle)
			for i in 20:
				var d0 := f.rotated(-half + 2.0 * half * i / 20.0) * r
				var d1 := f.rotated(-half + 2.0 * half * (i + 1) / 20.0) * r
				im.surface_add_vertex(Vector3(c.x, y, c.y))
				im.surface_add_vertex(Vector3(c.x + d0.x, y, c.y + d0.y))
				im.surface_add_vertex(Vector3(c.x + d1.x, y, c.y + d1.y))
		&"lane":
			var s: Vector2 = shape.start
			var f: Vector2 = shape.facing
			var rt := Geo.right_of(f) * float(shape.half_width)
			var e := s + f * float(shape.length) * fill
			var quad := [s - rt, s + rt, e + rt, s - rt, e + rt, e - rt]
			for p in quad:
				im.surface_add_vertex(Vector3(p.x, y, p.y))
