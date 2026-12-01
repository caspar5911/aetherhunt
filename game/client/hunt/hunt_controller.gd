extends Node
## Runs the hunt simulation on the physics tick: gathers the hunter's input (position, facing, actions pressed since
## the last tick with their aim, guard and attack held), steps the simulation, and hands the events to whoever shows
## them (the hunter, the monster view, effects, HUD) through the `sim_event` signal. Runs before the bodies move
## (priority -10).
## MOBA controls live here on the client side: a skill dragged on screen becomes a world aim; attack pressed or held
## out of reach walks the hunter in (`hunter.approach`) until the swing can connect. Any stick input takes over.

const HuntSim := preload("res://simulation/hunt_sim.gd")
const Steering := preload("res://simulation/steering.gd")

signal sim_event(event: Dictionary)

const HUNTER_ID := 1
const STICK_TAKES_OVER := 0.2 # (stick tilt that cancels walking in)

var sim: RefCounted
var hunter: Node3D
var _pending: Array = []
var _walk_in_to_attack := false # (attack was tapped out of reach: walk in, then swing once)
var _arena_radius := 24.0


func setup(monster_data: Dictionary, kit: Dictionary, the_hunter: Node3D, seed_value: int, monster_start: Vector2,
		obstacles: Array, arena_radius: float, camp: Vector2) -> void:
	sim = HuntSim.new(monster_data, kit, [HUNTER_ID], seed_value, monster_start)
	sim.monster.obstacles = obstacles
	sim.monster.arena_radius = arena_radius
	sim.camp = camp
	_arena_radius = arena_radius
	hunter = the_hunter
	hunter.combat = sim.hunters[HUNTER_ID]
	hunter.controller = self


func _ready() -> void:
	process_physics_priority = -10
	Controls.action_pressed.connect(_on_action)
	Controls.inputs_reset.connect(_on_inputs_reset)


func _exit_tree() -> void:
	if Controls.action_pressed.is_connected(_on_action):
		Controls.action_pressed.disconnect(_on_action)
	Controls.inputs_reset.disconnect(_on_inputs_reset)


func _on_inputs_reset() -> void:
	_pending.clear()
	_walk_in_to_attack = false
	if is_instance_valid(hunter):
		hunter.approach = false
		if hunter.combat != null:
			hunter.combat.queued = &""


func _on_action(action: StringName) -> void:
	match action:
		&"attack":
			if in_reach():
				_pending.append(&"attack")
			else:
				_walk_in_to_attack = true
		&"skill_1", &"skill_2", &"ultimate":
			# (the aim keeps the drag's length: the ultimate lands that far along its leap range)
			var screen := Controls.take_aim(action)
			var aim := world_aim(screen) * clampf(screen.length(), 0.0, 1.0)
			if action == &"ultimate":
				var me := Vector2(hunter.global_position.x, hunter.global_position.z)
				aim = (ultimate_landing(screen) - me) / float(hunter.combat.kit.ultimate.leap_max)
			_pending.append({action = action, aim = aim})
		&"dodge":
			_walk_in_to_attack = false
			_pending.append(&"dodge")


## A screen direction (x right, y down) as a direction on the ground, given the camera; zero stays zero (assisted).
func world_aim(screen: Vector2) -> Vector2:
	if screen.length() < 0.01:
		return Vector2.ZERO
	var cam := get_viewport().get_camera_3d()
	var d := Steering.world_direction(screen.normalized(), cam.global_rotation.y if cam else 0.0)
	return Vector2(d.x, d.z).normalized()


## Resolve the same collision-aware landing for the preview and the local-authority cast.
## A future online authority must resolve its own world collisions rather than trusting a client's landing.
func ultimate_landing(screen: Vector2) -> Vector2:
	var me := Vector2(hunter.global_position.x, hunter.global_position.z)
	var leap := float(hunter.combat.kit.ultimate.leap_max)
	var aim := world_aim(screen)
	var desired := me
	if aim != Vector2.ZERO:
		desired += aim * leap * clampf(screen.length(), 0.0, 1.0)
	else:
		var to: Vector2 = sim.monster.pos - me
		if to.length() > 0.01:
			desired += to.normalized() * clampf(to.length() - float(sim.monster.data.body_radius), 0.0, leap)
	if hunter.combat.kit.ultimate.get("family") == &"delayed":
		return desired
	return hunter.safe_leap_landing(desired, _arena_radius)


func monster() -> RefCounted:
	return sim.monster


func in_reach() -> bool:
	return sim.monster.state != &"dead" and sim.monster.reach_gap(Vector2(hunter.global_position.x, hunter.global_position.z)) <= float(hunter.combat.kit.get("basic_reach", HuntSim.REACH))


func _physics_process(_delta: float) -> void:
	if sim == null or sim.result != &"":
		_pending.clear()
		_walk_in_to_attack = false
		hunter.approach = false
		return
	var held := Controls.is_held(&"attack")
	if Controls.get_move().length() > STICK_TAKES_OVER:
		_walk_in_to_attack = false
	var reach := in_reach()
	if _walk_in_to_attack and reach:
		_walk_in_to_attack = false
		_pending.append(&"attack")
	hunter.approach = (held or _walk_in_to_attack) and not reach and sim.monster.state != &"dead"
	var fwd: Vector3 = -hunter.global_transform.basis.z
	var input := {pos = Vector2(hunter.global_position.x, hunter.global_position.z), facing = Vector2(fwd.x, fwd.z),
		actions = _pending.duplicate(), guard = Controls.is_held(&"guard"), attack_held = held}
	_pending.clear()
	for e in sim.step({HUNTER_ID: input}):
		sim_event.emit(e)
