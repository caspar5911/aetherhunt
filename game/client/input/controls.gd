extends Node
## Controls (autoload): the one place where keys, gamepad and touch become hunter intents.
## Game code asks `Controls.get_move()` and listens to `action_pressed` / `action_released`; it never reads raw devices.

signal action_pressed(action: StringName)
signal action_released(action: StringName)
signal inputs_reset

const Steering := preload("res://simulation/steering.gd")

## Every hunter action. Keys and gamepad buttons are bound below; touch buttons call press()/release() or cast().
## There is no lock-on: the hunt targets the monster automatically (MOBA style).
const ACTIONS: Array[StringName] = [&"attack", &"skill_1", &"skill_2", &"ultimate", &"dodge", &"guard", &"revive"]
## Skills that can be dragged to aim on touch (keys and gamepad cast them with assisted aim).
const AIMED: Array[StringName] = [&"skill_1", &"skill_2", &"ultimate"]

## The touch joystick writes here (-1..1 each axis, y down).
var touch_move := Vector2.ZERO
## While a finger drags a skill to aim: {action, dir (screen, x right / y down, length 0..1 = how far it was dragged;
## zero = not dragged far yet, assisted),
## cancel (over the cancel spot)}. Empty when nobody is aiming. The aim indicator draws from this.
var aiming: Dictionary = {}
var _held := {}
var _aims := {}


func _ready() -> void:
	_bind_defaults()


## The stick direction from every source: keyboard/gamepad or the touch joystick, length 0..1.
## Both go through the same dead zone and response curve (feel study docs/FEEL_STUDY.md 2.1).
func get_move() -> Vector2:
	var pad := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return Steering.combine(Steering.dead_zone(pad), Steering.dead_zone(touch_move))


func is_held(action: StringName) -> bool:
	return _held.get(action, false)


## Touch buttons (and tests) call these; keys and gamepad come through _unhandled_input.
func press(action: StringName) -> void:
	if _held.get(action, false):
		return
	_held[action] = true
	action_pressed.emit(action)


func release(action: StringName) -> void:
	if not _held.get(action, false):
		return
	_held[action] = false
	action_released.emit(action)


## A skill released after a drag: casts it towards `aim` (a screen direction; zero = assisted aim at the target).
func cast(action: StringName, aim: Vector2) -> void:
	_aims[action] = aim
	press(action)
	release(action)


## The aim that came with the last press of `action` (zero when it was a plain tap or a key). Read once.
func take_aim(action: StringName) -> Vector2:
	var a: Vector2 = _aims.get(action, Vector2.ZERO)
	_aims.erase(action)
	return a


## Lets go of everything (pause, focus lost, scene change): no stuck inputs.
func release_all() -> void:
	touch_move = Vector2.ZERO
	aiming = {}
	_aims.clear()
	for action in _held.keys():
		release(action)
	inputs_reset.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		return # (touch is handled by the touch controls)
	for action in ACTIONS:
		if event.is_action_pressed(action, false, true):
			press(action)
		elif event.is_action_released(action, true):
			release(action)


func _bind_defaults() -> void:
	var keys := {
		&"move_left": [KEY_A, KEY_LEFT], &"move_right": [KEY_D, KEY_RIGHT],
		&"move_up": [KEY_W, KEY_UP], &"move_down": [KEY_S, KEY_DOWN],
		&"attack": [KEY_J], &"skill_1": [KEY_K], &"skill_2": [KEY_L], &"ultimate": [KEY_I],
		&"dodge": [KEY_SPACE], &"guard": [KEY_SHIFT],
		&"revive": [KEY_R],
	}
	var buttons := {
		&"attack": JOY_BUTTON_X, &"skill_1": JOY_BUTTON_Y, &"skill_2": JOY_BUTTON_B, &"dodge": JOY_BUTTON_A,
		&"ultimate": JOY_BUTTON_RIGHT_STICK, &"guard": JOY_BUTTON_LEFT_SHOULDER,
		&"revive": JOY_BUTTON_RIGHT_SHOULDER,
	}
	var axes := {
		&"move_left": [JOY_AXIS_LEFT_X, -1.0], &"move_right": [JOY_AXIS_LEFT_X, 1.0],
		&"move_up": [JOY_AXIS_LEFT_Y, -1.0], &"move_down": [JOY_AXIS_LEFT_Y, 1.0],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for code in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			InputMap.action_add_event(action, e)
	for action in buttons:
		var b := InputEventJoypadButton.new()
		b.button_index = buttons[action]
		InputMap.action_add_event(action, b)
	for action in axes:
		var m := InputEventJoypadMotion.new()
		m.axis = axes[action][0]
		m.axis_value = axes[action][1]
		InputMap.action_add_event(action, m)
