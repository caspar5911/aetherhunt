extends CharacterBody3D
## The hunter's body: moves with the stick relative to the camera, turns to face where it goes (the monster while
## guarding; attacks turn it through the simulation), walks in by itself when attack is pressed out of reach
## (`approach`, set by the hunt controller; the stick always takes over), dodges, dashes and gets knocked back.
## What is allowed (dodges, attacks, guard, being hit) is decided by the combat simulation (`combat`); this node only
## moves the body and shows it. Greybox: a capsule with a sword and a shield.

const Steering := preload("res://simulation/steering.gd")

signal dodged

@export var run_speed := 5.5
@export var acceleration := 40.0
@export var turn_speed := 14.0
@export var dodge_distance := 4.0
@export var dodge_time := 0.24

var combat: RefCounted = null # (simulation/hunter_combat.gd, set by the hunt controller)
var controller: Node = null
var target: Node3D = null # (the hunt's target, set automatically: the monster)
var approach := false # (walk towards the target: attack held or tapped out of reach)
var dodges: RefCounted:
	get:
		return combat.dodges if combat else null
var _dodge_left := 0.0
var _dodge_dir := Vector3.ZERO
var _knockback := Vector3.ZERO
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _sword: Node3D
var _shield: Node3D
var _body_mat: StandardMaterial3D
var _swing: Tween
var _swing_paused_until := 0
var _leap_t := -1.0 # (seconds into Bulwark Slam's leap; -1 = not leaping)
var _shield_bubble: MeshInstance3D
var _body_shape: CollisionShape3D
var _leap_over: PhysicsBody3D
const WorldRules := preload("res://simulation/world_rules.gd")


func _ready() -> void:
	add_to_group(&"hunters")
	_build_body()


func configure_appearance() -> void:
	if combat != null and combat.kit.get("geometry") == &"staff":
		_shield.hide()
		var blade: MeshInstance3D = _sword.get_child(0)
		var shaft := BoxMesh.new()
		shaft.size = Vector3(0.12,2.1,0.12)
		blade.mesh = shaft
		blade.position = Vector3(0,0.4,0)
		blade.material_override = _flat(Color("80dcea"))

func is_invulnerable() -> bool:
	return combat != null and combat.is_invulnerable(controller.sim.tick if controller else 0)


## Simulation events for this hunter.
func on_sim_event(e: Dictionary) -> void:
	match e.type:
		&"dodged_start":
			_start_dodge()
		&"face":
			var f: Vector2 = e.facing
			rotation.y = atan2(-f.x, -f.y)
		&"move_started":
			_play_swing(e.move, int(e.get(&"step", 0)))
			if e.move == &"bulwark_slam":
				_leap_t = 0.0
				_dodge_left = 0.0
				_knockback = Vector3.ZERO
				if target is PhysicsBody3D:
					_leap_over = target
					add_collision_exception_with(_leap_over)
		&"shielded":
			_shield_bubble.visible = true
		&"shield_absorbed":
			_flash(Color(0.6, 0.85, 1.0))
		&"strike":
			if e.move == &"bulwark_slam":
				_leap_t = -1.0
				velocity.x = 0.0
				velocity.z = 0.0
				if is_instance_valid(_leap_over):
					remove_collision_exception_with(_leap_over)
				_leap_over = null
		&"hit", &"guarded":
			_knockback = Vector3(e.knockback.x, 0.0, e.knockback.y)
			_flash(Color(1.0, 0.35, 0.3) if e.type == &"hit" else Color(0.8, 0.85, 1.0))
		&"perfect_guard", &"perfect_dodge":
			_flash(Color(1.0, 0.95, 0.6))
		&"downed":
			rotation.x = -PI / 2.2
		&"back_to_camp":
			rotation.x = 0.0
			global_position = Vector3(e.at.x, 0.2, e.at.y)
			velocity = Vector3.ZERO


func _start_dodge() -> void:
	var dir := _stick_direction()
	if dir.length() < 0.1:
		dir = global_transform.basis.z # (backwards from where the hunter faces)
	_dodge_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	if combat != null and combat.kit.has("blink_distance"):
		var start := Vector2(global_position.x,global_position.z)
		var motion := Vector2(_dodge_dir.x,_dodge_dir.z) * float(combat.kit.blink_distance)
		var monster = controller.sim.monster
		var blockers: Array = monster.obstacles + [{"centre":monster.pos,"radius":monster.data.body_radius}]
		var end: Vector2 = monster.world.sweep(start,motion,0.45,blockers)
		global_position.x = end.x
		global_position.z = end.y
		combat.pos = end
		velocity = Vector3.ZERO
		_dodge_left = 0.0
		dodged.emit()
		return
	_dodge_left = dodge_time
	dodged.emit()


func _stick_direction() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var yaw := cam.global_rotation.y if cam else 0.0
	return Steering.world_direction(Controls.get_move(), yaw)


## Keeps the body on the hunting ground's walkable area (the forest has no wall colliders: its edge is the rule's
## shape, so the body is put back on its nearest legal point, which slides it along the edge).
func _stay_on_ground() -> void:
	if controller == null or controller.world == null or controller.world.walled:
		return
	var p := Vector2(global_position.x, global_position.z)
	if not controller.world.inside(p, 0.45):
		var q: Vector2 = controller.world.clamp_point(p, 0.45)
		global_position.x = q.x
		global_position.z = q.y


## Vault the hunted monster, but not scenery or the arena wall, and never finish inside a collider.
## Preview and cast both use this query. Body physics applies the same exception only during the leap.
func safe_leap_landing(desired: Vector2, world: RefCounted) -> Vector2:
	var start := Vector2(global_position.x, global_position.z)
	var end: Vector2 = world.clamp_point(desired, 0.5)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _body_shape.shape
	query.transform = _body_shape.global_transform
	query.transform.origin.y += 0.05 # Ignore the floor the grounded capsule is already standing on.
	query.margin = 0.02
	var excluded: Array[RID] = [get_rid()]
	if target is PhysicsBody3D:
		excluded.append(target.get_rid())
	query.exclude = excluded
	var motion := end - start
	query.motion = Vector3(motion.x, 0, motion.y)
	var space := get_world_3d().direct_space_state
	var sweep := space.cast_motion(query)
	if not sweep.is_empty() and sweep[0] < 1.0:
		end = start + motion * maxf(0.0, sweep[0] - 0.01)
	# The route may cross the monster; the destination must be unoccupied, including by the monster.
	query.exclude = [get_rid()]
	query.motion = Vector3.ZERO
	var base := _body_shape.global_transform
	base.origin.y += 0.05
	var steps := maxi(1, ceili(start.distance_to(end) / 0.1))
	for i in range(steps + 1):
		var candidate := end.lerp(start, float(i) / steps)
		query.transform = base
		query.transform.origin += Vector3(candidate.x - start.x, 0, candidate.y - start.y)
		if space.intersect_shape(query, 1).is_empty():
			return candidate
	return start


func _physics_process(delta: float) -> void:
	var horizontal: Vector3
	var walk_k: float = combat.move_scale() if combat else 1.0
	var dash: Vector2 = combat.dash_velocity() if combat else Vector2.ZERO
	if _dodge_left > 0.0:
		_dodge_left -= delta
		horizontal = _dodge_dir * (dodge_distance / dodge_time)
	elif dash != Vector2.ZERO:
		horizontal = Vector3(dash.x, 0.0, dash.y)
	else:
		var dir := _stick_direction()
		if dir.length() < 0.1 and approach and is_instance_valid(target):
			var goal := target.global_position
			if controller != null and controller.world != null:
				# (follow the forest's paths when the monster is round a corner, instead of walking into the trees)
				var me := Vector2(global_position.x, global_position.z)
				var way: Vector2 = controller.world.next_waypoint(me, Vector2(goal.x, goal.z), 0.45)
				goal = Vector3(way.x, global_position.y, way.y)
			dir = goal - global_position
			dir.y = 0.0
			dir = dir.normalized()
		var wish := dir * run_speed * walk_k
		horizontal = Vector3(velocity.x, 0.0, velocity.z).move_toward(wish, acceleration * delta)
	horizontal += _knockback
	_knockback = _knockback.move_toward(Vector3.ZERO, 30.0 * delta)
	velocity = Vector3(horizontal.x, velocity.y - _gravity * delta if not is_on_floor() else 0.0, horizontal.z)
	move_and_slide()
	_stay_on_ground()
	var lift := _leap_arc(delta)
	if _shield_bubble.visible and (combat == null or combat.shield_hp <= 0.0 or controller.sim.tick >= combat.shield_until):
		_shield_bubble.visible = false
	if combat == null or (combat.state != &"windup" and combat.state != &"dash" and not combat.is_downed()):
		_face(delta, horizontal - _knockback)
	# (the shield: raised while guarding; otherwise at rest, its forward position left to the bash animation)
	var guard_up: bool = combat != null and combat.guarding
	_shield.position.x = -0.35 if guard_up else -0.5
	_shield.position.y = (1.15 if guard_up else 1.05) + lift
	if guard_up:
		_shield.position.z = -0.45
	elif not (_swing and _swing.is_running()):
		_shield.position.z = -0.15


func _face(delta: float, horizontal: Vector3) -> void:
	var look := horizontal
	if combat and combat.guarding and is_instance_valid(target) and _dodge_left <= 0.0:
		look = target.global_position - global_position # (the shield faces the monster)
	look.y = 0.0
	if look.length() < 0.05:
		return
	var target_yaw := atan2(-look.x, -look.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))


## Bulwark Slam's leap: the body's meshes rise and fall over the leap (the collision body stays on the ground, so the
## simulation's position is unchanged).
func _leap_arc(delta: float) -> float:
	var lift := 0.0
	if _leap_t >= 0.0 and combat:
		_leap_t += delta
		var k := clampf(_leap_t / float(combat.kit.ultimate.leap_time), 0.0, 1.0)
		lift = sin(k * PI) * 2.2
	for child in get_children():
		if (child is MeshInstance3D or child == _sword) and child != _shield:
			child.set_meta(&"base_y", child.get_meta(&"base_y", child.position.y))
			child.position.y = float(child.get_meta(&"base_y")) + lift
	return lift # (the shield is placed by the caller, with this lift)


## A quick swing of the sword (or a bash of the shield) for a move. Visual only.
func _play_swing(move_name: StringName, step: int) -> void:
	if _swing:
		_swing.kill()
	_swing = create_tween()
	var pivot := _sword
	if move_name == &"shield_charge" or (move_name == &"chain" and step == 2):
		pivot = _shield
		_swing.tween_property(pivot, ^"position:z", -0.75, 0.1)
		_swing.tween_property(pivot, ^"position:z", -0.15, 0.2)
		return
	var wide := move_name == &"cleave"
	pivot.rotation.y = 1.1 if wide else 0.7
	_swing.tween_property(pivot, ^"rotation:y", -1.3 if wide else -0.8, 0.16 if wide else 0.11)
	_swing.tween_property(pivot, ^"rotation:y", 0.0, 0.2)


## Hit-stop for the hunter's own swing: freezes the swing for a moment (visual only; the simulation keeps running).
func hit_stop(ms: int) -> void:
	if _swing and _swing.is_running():
		_swing.pause()
		get_tree().create_timer(ms / 1000.0, true, false, true).timeout.connect(func() -> void:
			if _swing:
				_swing.play())


func _flash(c: Color) -> void:
	_body_mat.emission_enabled = true
	_body_mat.emission = c
	_body_mat.emission_energy_multiplier = 0.8
	get_tree().create_timer(0.12).timeout.connect(func() -> void: _body_mat.emission_enabled = false)


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	_body_shape = shape
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.8
	body.mesh = mesh
	body.position.y = 0.9
	_body_mat = _flat(Color("3b6ea8"))
	body.material_override = _body_mat
	add_child(body)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.28
	hm.height = 0.56
	head.mesh = hm
	head.position = Vector3(0, 1.95, 0)
	head.material_override = _flat(Color("f1c9a5"))
	add_child(head)
	# (the sword swings around a pivot at the hand)
	_sword = Node3D.new()
	_sword.position = Vector3(0.45, 1.0, -0.1)
	add_child(_sword)
	var blade := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.1, 0.1, 1.1)
	blade.mesh = sm
	blade.position = Vector3(0.1, 0.0, -0.6)
	blade.material_override = _flat(Color("d9dde3"))
	_sword.add_child(blade)
	_shield = MeshInstance3D.new()
	var shm := CylinderMesh.new()
	shm.top_radius = 0.42
	shm.bottom_radius = 0.42
	shm.height = 0.08
	(_shield as MeshInstance3D).mesh = shm
	_shield.position = Vector3(-0.5, 1.05, -0.15)
	_shield.rotation = Vector3(PI / 2.0, 0.0, 0.0)
	(_shield as MeshInstance3D).material_override = _flat(Color("c8913a"))
	add_child(_shield)
	_shield_bubble = MeshInstance3D.new()
	var bub := SphereMesh.new()
	bub.radius = 1.05
	bub.height = 2.1
	_shield_bubble.mesh = bub
	_shield_bubble.position.y = 1.0
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.5, 0.8, 1.0, 0.22)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_bubble.material_override = bm
	_shield_bubble.visible = false
	add_child(_shield_bubble)


static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m
