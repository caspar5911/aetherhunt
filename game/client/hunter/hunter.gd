extends CharacterBody3D
## The hunter's body: moves with the stick relative to the camera, turns to face where it goes (the monster while
## guarding; attacks turn it through the simulation), walks in by itself when attack is pressed out of reach
## (`approach`, set by the hunt controller; the stick always takes over), dodges, dashes and gets knocked back.
## What is allowed (dodges, attacks, guard, being hit) is decided by the combat simulation (`combat`); this node only
## moves the body and shows it. Role-specific authored motion drives the visible humanoid rig.

const MotionCatalog := preload("res://client/hunter/motion_catalog.gd")
const MotionPresenter := preload("res://client/hunter/motion_presenter.gd")
const MOTION_ROLES := {&"vanguard":"sword_and_shield",&"staff":"aether_staff",&"hammer":"crusher",&"gun":"marksman"}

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
## The hunter's model (CC0 Quaternius "Hooded Adventurer", see docs/ASSET_LICENSES.md): replaces the capsule; the
## rules and every movement stay the same. Animations follow what the hunter does.
const MODEL_PATH := "res://assets/models/aether/hunter.glb"
const VIEW := preload("res://client/monster/bristleback_view.gd") # (for the shared ink-outline pass)
## The Marksman carries her own model (CC0 Quaternius "Animated Woman"): the rifle hero.
const MODEL_PATHS := {"aether/hunter.glb": ["sword_and_shield", "aether_staff", "crusher"], "hunter_marksman.glb": ["marksman"]}
const MODEL_SCALE := 1.4 # (a little larger than life: it reads better from the high MOBA camera)
var _motion: RefCounted
var _authored_weapon := false
var _gear_view: RefCounted
var _framing_bounds: RefCounted
var _motion_role := "sword_and_shield"
var _model: Node3D
var _model_player: AnimationPlayer
var _model_anims := {}
var _model_mats: Array[StandardMaterial3D] = []
var _base_emission := {}
var _model_shield: MeshInstance3D
var _oneshot := ""
var _oneshot_until := 0.0
var _model_playing := ""
var _clock := 0.0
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
	_attach_model()
	if _gear_view!=null and combat!=null:apply_gear_identity(combat.kit.get("gear",preload("res://simulation/gear_identity.gd").empty()))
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
			if controller != null and controller.get("sound") != null:
				controller.sound.play("dodge")
		&"face":
			var f: Vector2 = e.facing
			rotation.y = atan2(-f.x, -f.y)
		&"move_started":
			_play_swing(e.move, int(e.get(&"step", 0)))
			_model_oneshot(e.move, int(e.get(&"step", 0)))
			if controller != null and controller.get("sound") != null and e.move != &"bulwark_slam":
				controller.sound.play("swing")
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
			if _motion!=null:
				_motion.contact(e.move,int(combat.move.get("step",0)),controller.sim.tick if controller else int(e.get("tick",0)),combat)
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
			rotation.x = 0.0 if _model!=null else -PI / 2.2
		&"back_to_camp":
			if _motion!=null:_motion.reset()
			rotation.x = 0.0
			global_position = Vector3(e.at.x, 0.2, e.at.y)
			velocity = Vector3.ZERO


func _start_dodge() -> void:
	_model_oneshot(&"dodge", 0)
	var dir := _stick_direction()
	if dir.length() < 0.1:
		dir = global_transform.basis.z # (backwards from where the hunter faces)
	_dodge_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	if combat != null and combat.kit.has("blink_distance"):
		var start := Vector2(global_position.x,global_position.z)
		var motion := Vector2(_dodge_dir.x,_dodge_dir.z) * float(combat.kit.blink_distance)
		var monster = controller.sim.monster
		var blockers: Array = monster.obstacles.duplicate()
		for foe in controller.sim.opponents():
			if foe.state!=&"dead":blockers.append({"centre":foe.pos,"radius":foe.data.body_radius})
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
		if (child is MeshInstance3D or child == _sword or child == _model) and child != _shield:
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
	if _motion!=null:
		_motion.hit_stop(ms)
		return
	if _swing and _swing.is_running():
		_swing.pause()
		get_tree().create_timer(ms / 1000.0, true, false, true).timeout.connect(func() -> void:
			if _swing:
				_swing.play())


func _flash(c: Color) -> void:
	var mats: Array = [_body_mat] + _model_mats
	for m in mats:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.8 if m == _body_mat else 0.45
	get_tree().create_timer(0.12).timeout.connect(func() -> void:
		for m in mats:
			var base: Array = _base_emission.get(m.get_instance_id(), [false, Color.BLACK, 1.0])
			m.emission_enabled = base[0]
			m.emission = base[1]
			m.emission_energy_multiplier = base[2])
	if c.r > 0.9 and c.g < 0.5:
		_model_oneshot(&"hit", 0) # (a red flash is a hit: flinch)


## Puts the model on (once): hides the capsule, head and greybox weapon; a shield on the left wrist for Sword and
## Shield, the model's sword swapped for a staff for the Aether Staff.
func _attach_model() -> void:
	var path := MODEL_PATH
	for file in MODEL_PATHS: # (the Marksman carries her own model)
		if combat != null and combat.kit.get("geometry") != null and String(combat.kit.id) in MODEL_PATHS[file]:
			path = "res://assets/models/" + file
	if combat!=null:
		_motion_role=MOTION_ROLES.get(combat.kit.get("geometry",&"vanguard"),"sword_and_shield")
		var candidate: String=MotionCatalog.DATA[_motion_role].path
		if ResourceLoader.exists(candidate):
			path=candidate
			_authored_weapon=true
	if _model != null or not ResourceLoader.exists(path):
		return
	_model = (load(path) as PackedScene).instantiate()
	_model.scale = Vector3.ONE * MODEL_SCALE
	_model.rotation.y = PI # (the model faces +Z; the hunter's forward is -Z)
	add_child(_model)
	for child in get_children():
		if child is MeshInstance3D and child != _shield and (child.mesh is CapsuleMesh or child.mesh is SphereMesh):
			child.visible = false
	_sword.visible = false
	_shield.visible = false
	var staff: bool = combat != null and combat.kit.get("geometry") == &"staff"
	var hammer: bool = combat != null and combat.kit.get("geometry") == &"hammer"
	var skeleton: Skeleton3D = null
	for n in _all_nodes(_model):
		if n is AnimationPlayer:
			_model_player = n
		elif n is Skeleton3D:
			skeleton = n
		elif n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.name=="Shield" and _authored_weapon:_model_shield=mi
			if mi.name == "Sword" and hammer and not _authored_weapon:
				# (the Crusher's hammer: the model's sword becomes a haft with a massive head —
				# original geometry, no asset needed)
				var size := mi.mesh.get_aabb().size
				var long_axis := size.y >= size.x and size.y >= size.z
				var haft := BoxMesh.new()
				haft.size = Vector3(size.x * 0.25, size.y * 1.3, size.z * 0.25) if long_axis else Vector3(size.x * 1.3, 0.06, size.z * 0.25)
				mi.mesh = haft
				var wood := StandardMaterial3D.new()
				wood.albedo_color = Color("6b4a2f")
				wood.roughness = 0.9
				mi.material_override = wood
				var head := MeshInstance3D.new()
				var block := PrismMesh.new()
				var extent := maxf(size[size.max_axis_index()], 0.0001)
				block.size = Vector3(0.7, 0.45, 0.65) * extent
				head.mesh = block
				var steel := StandardMaterial3D.new()
				steel.albedo_color = Color("8b8f98")
				steel.metallic = 0.55
				steel.roughness = 0.4
				head.material_override = steel
				head.position = Vector3(0, size.y * 0.55, 0) if long_axis else Vector3(size.x * 0.55, 0, 0)
				mi.add_child(head)
				continue
			if mi.name == "Sword" and staff and not _authored_weapon:
				var rod := BoxMesh.new()
				var size := mi.mesh.get_aabb().size
				var axis := size.max_axis_index()
				var extent := maxf(size[axis], 0.0001)
				var dimensions := Vector3.ONE * extent * 0.06
				dimensions[axis] = extent * 1.65
				rod.size = dimensions
				mi.mesh = rod
				var glow := StandardMaterial3D.new()
				glow.albedo_color = Color("80dcea")
				glow.emission_enabled = true
				glow.emission = Color("80dcea")
				glow.emission_energy_multiplier = 0.6
				mi.material_override = glow
				var crystal := MeshInstance3D.new()
				var gem := SphereMesh.new()
				var length := maxf(rod.size.x, maxf(rod.size.y, rod.size.z))
				gem.radius = length * 0.12
				gem.height = length * 0.32
				gem.radial_segments = 6
				gem.rings = 3
				crystal.mesh = gem
				crystal.position = Vector3(rod.size.x*.48,0,0) if rod.size.x == length else (Vector3(0,rod.size.y*.48,0) if rod.size.y == length else Vector3(0,0,rod.size.z*.48))
				crystal.material_override = glow
				mi.add_child(crystal)
				continue
			for s in mi.mesh.get_surface_count():
				var base := mi.mesh.surface_get_material(s)
				if base is StandardMaterial3D:
					var m: StandardMaterial3D = base.duplicate()
					if base.resource_name=="Head_Authored":m.vertex_color_use_as_albedo=true
					if not _authored_weapon and combat != null and combat.kit.get("geometry") == &"gun":
						var palette := {"Grey":Color("275c68"),"White":Color("dedfd2"),"Brown":Color("263c4b"),"Orange":Color("c9a66b")}
						if palette.has(base.resource_name):m.albedo_color=palette[base.resource_name]
					if not (_authored_weapon and (mi.name in ["Sword","Shield","Rifle"] or base.resource_name.begins_with("Craft_") or base.resource_name=="Vanguard_AetherCore")):
						m.roughness = 0.82
						m.metallic = 0.0
					m.rim_enabled = true
					m.rim = 0.25
					m.rim_tint = 0.4
					m.next_pass = VIEW._ink_pass() if mi.skin==null else null # Separate inflated skin surfaces cause dark self-overlap at joints.
					mi.set_surface_override_material(s, m)
					_model_mats.append(m)
					_base_emission[m.get_instance_id()] = [m.emission_enabled, m.emission, m.emission_energy_multiplier]
	if _model_player != null:
		for full in _model_player.get_animation_list():
			var short := String(full).get_slice("|", String(full).get_slice_count("|") - 1)
			_model_anims[short] = full
			if short in ["Idle", "Idle_Sword", "Idle_Gun", "Run", "Walk"]:
				_model_player.get_animation(full).loop_mode = Animation.LOOP_LINEAR
	if _model_shield==null and skeleton != null and not staff and (combat == null or bool(combat.kit.get("guard_enabled",true))) and skeleton.find_bone("Wrist.L") >= 0:
		var wrist := BoneAttachment3D.new()
		wrist.bone_name = "Wrist.L"
		skeleton.add_child(wrist)
		_model_shield = MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.36 # (metres: the node's scale below cancels the skeleton's own internal scale)
		disc.bottom_radius = 0.36
		disc.height = 0.06
		disc.radial_segments = 16
		_model_shield.mesh = disc
		var k: float = wrist.global_transform.basis.get_scale().x if wrist.is_inside_tree() else MODEL_SCALE
		_model_shield.scale = Vector3.ONE / maxf(k, 0.0001)
		_model_shield.rotation = Vector3(0, 0, PI / 2.0)
		_model_shield.position = Vector3(0.08, 0.05, 0) / maxf(k, 0.0001)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("c8913a")
		sm.metallic = 0.3
		_model_shield.material_override = sm
		_model_mats.append(sm)
		wrist.add_child(_model_shield)
		var boss := MeshInstance3D.new()
		var jewel := SphereMesh.new()
		jewel.radius = 0.13
		jewel.height = 0.12
		jewel.radial_segments = 8
		jewel.rings = 4
		boss.mesh = jewel
		boss.position.y = 0.07
		var jm := StandardMaterial3D.new()
		jm.albedo_color = Color("58c5d1")
		jm.emission_enabled = true
		jm.emission = Color("286c83")
		boss.material_override = jm
		_model_shield.add_child(boss)
	if not _authored_weapon and skeleton != null and combat != null and combat.kit.get("geometry") == &"gun" and skeleton.find_bone("Wrist.R") >= 0:
		# (the Marksman's rifle: a CC0 Quaternius Sniper Rifle bolted to the wrist bone)
		var wrist := BoneAttachment3D.new()
		wrist.bone_name = "Wrist.R"
		skeleton.add_child(wrist)
		var gun := MeshInstance3D.new()
		var rifle := (load("res://assets/models/marksman_rifle.glb") as PackedScene).instantiate()
		gun.add_child(rifle)
		var k: float = wrist.global_transform.basis.get_scale().x if wrist.is_inside_tree() else MODEL_SCALE
		# (the rifle asset carries an internal ×100 node: 7.24 m as loaded — total scale ≈0.15 gives a ~1.1 m rifle)
		gun.scale = Vector3.ONE / maxf(k, 0.0001) * 0.15
		gun.rotation = Vector3(0, PI / 2.0, 0) # (the barrel runs along the asset's X: turn it into the grip's forward)
		gun.position = Vector3(0.02, 0.1, 0.16) / maxf(k, 0.0001)
		wrist.add_child(gun)

	if _authored_weapon and _model_player!=null and skeleton!=null and combat!=null:
		_motion=MotionPresenter.new()
		_motion.setup(_model_player,skeleton,_model_anims,combat.kit,_motion_role,MotionCatalog.DATA[_motion_role])
		_motion.sync(combat,controller.sim.tick if controller else 0,0.0,Vector3.ZERO,MODEL_SCALE)
		_model_playing=_motion.playing

	if _authored_weapon and skeleton!=null:
		var profiles := preload("res://client/camera/monster_framing.gd")
		if profiles.HUNTERS.has(_motion_role):_framing_bounds=preload("res://client/camera/framing_bounds.gd").new(_model,skeleton,profiles.HUNTERS[_motion_role])

	if _authored_weapon and skeleton!=null:_gear_view=preload("res://client/hunter/gear_view.gd").new(self,_model,skeleton)


func apply_gear_identity(identity: Dictionary) -> bool:
	return _gear_view!=null and combat!=null and _gear_view.apply(identity,String(combat.kit.id))


func get_framing_points() -> Array[Vector3]:
	var points: Array[Vector3]=[]
	var box: AABB=_framing_bounds.world_bounds() if _framing_bounds!=null else AABB(global_position+Vector3(-.65,0,-.65),Vector3(1.3,2.8,1.3))
	for i in 8:points.append(box.get_endpoint(i))
	if _gear_view!=null:points.append_array(_gear_view.framing_points())
	return points


func get_head_framing_points() -> Array[Vector3]:
	var points: Array[Vector3]=[]
	if _framing_bounds==null:return points
	var box: AABB=_framing_bounds.head_bounds()
	for i in 8:points.append(box.get_endpoint(i))
	if _gear_view!=null:points.append_array(_gear_view.framing_points())
	return points


## A one-off animation for a move (swing, bash, cast, roll, flinch); locomotion resumes after it.
func _model_oneshot(move: StringName, step: int) -> void:
	if _motion!=null:
		var tick: int=controller.sim.tick if controller else 0
		if move==&"dodge":_motion.dodge(tick,.18 if combat.kit.has("blink_distance") else dodge_time)
		elif move==&"hit":_motion.flinch(tick)
		else:_motion.begin_move(move,step,tick)
		return
	if _model_player == null:
		return
	var gun: bool = combat != null and combat.kit.get("geometry") in [&"staff", &"gun"]
	var name := "Sword_Slash"
	match move:
		&"hit":
			name = "HitRecieve"
		&"dodge":
			name = "Roll"
		&"shield_charge":
			name = "Punch_Left" if not gun else "Gun_Shoot"
		&"chain":
			name = "Gun_Shoot" if gun else ("Punch_Left" if step == 2 else "Sword_Slash")
		&"cleave":
			name = "Gun_Shoot" if gun else "Sword_Slash"
		&"bulwark_slam":
			name = "Sword_Slash"
		_:
			name = "Gun_Shoot" if gun else "Sword_Slash"
	if not _model_anims.has(name):
		return
	var length: float = _model_player.get_animation(_model_anims[name]).length
	var speed := 1.8 if name in ["Sword_Slash", "Gun_Shoot", "Punch_Left"] else 1.3
	_oneshot = name
	_oneshot_until = _clock + length / speed
	_model_player.play(_model_anims[name], 0.05, speed)
	_model_playing = name


func _process(delta: float) -> void:
	_clock += delta
	if _motion!=null and combat!=null:
		var local_velocity: Vector3=global_transform.basis.inverse()*Vector3(velocity.x,0,velocity.z)
		_motion.sync(combat,controller.sim.tick if controller else roundi(_clock*60),delta,local_velocity,MODEL_SCALE,controller!=null and controller.sim.result!=&"")
		_model_playing=_motion.playing
		return
	if _model_player == null or combat == null:
		return
	if combat.is_downed():
		if _model_playing != "Death" and _model_anims.has("Death"):
			_model_playing = "Death"
			_model_player.play(_model_anims["Death"], 0.1)
		return
	if _oneshot != "" and _clock < _oneshot_until:
		return
	_oneshot = ""
	var moving := Vector2(velocity.x, velocity.z).length() > 0.6
	var gun: bool = combat.kit.get("geometry") in [&"staff", &"gun"]
	var want := "Run" if moving else ("Idle_Gun" if gun else "Idle_Sword")
	if want != _model_playing and _model_anims.has(want):
		_model_playing = want
		_model_player.play(_model_anims[want], 0.12)


static func _all_nodes(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all_nodes(c))
	return out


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
