extends Node
## Runs the hunt simulation on the physics tick: gathers the hunter's input (position, facing, actions pressed since
## the last tick, guard held), steps the simulation, and hands the events to whoever shows them (the hunter, the
## monster view, effects, HUD) through the `sim_event` signal. Runs before the bodies move (priority -10).

const HuntSim := preload("res://simulation/hunt_sim.gd")

signal sim_event(event: Dictionary)

const HUNTER_ID := 1

var sim: RefCounted
var hunter: Node3D
var _pending: Array[StringName] = []


func setup(monster_data: Dictionary, kit: Dictionary, the_hunter: Node3D, seed_value: int, monster_start: Vector2,
		obstacles: Array, arena_radius: float, camp: Vector2) -> void:
	sim = HuntSim.new(monster_data, kit, [HUNTER_ID], seed_value, monster_start)
	sim.monster.obstacles = obstacles
	sim.monster.arena_radius = arena_radius
	sim.camp = camp
	hunter = the_hunter
	hunter.combat = sim.hunters[HUNTER_ID]
	hunter.controller = self


func _ready() -> void:
	process_physics_priority = -10
	Controls.action_pressed.connect(_on_action)


func _exit_tree() -> void:
	if Controls.action_pressed.is_connected(_on_action):
		Controls.action_pressed.disconnect(_on_action)


func _on_action(action: StringName) -> void:
	if action in [&"attack", &"skill_1", &"skill_2", &"dodge"]:
		_pending.append(action)


func monster() -> RefCounted:
	return sim.monster


func _physics_process(_delta: float) -> void:
	if sim == null or sim.result != &"":
		_pending.clear()
		return
	var fwd: Vector3 = -hunter.global_transform.basis.z
	var input := {pos = Vector2(hunter.global_position.x, hunter.global_position.z), facing = Vector2(fwd.x, fwd.z),
		actions = _pending.duplicate(), guard = Controls.is_held(&"guard")}
	_pending.clear()
	for e in sim.step({HUNTER_ID: input}):
		sim_event.emit(e)
