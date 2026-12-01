extends Node
## Controls (autoload): the one place where keys, gamepad and touch become hunter intents.
## Game code asks `Controls.get_move()` and listens to `action_pressed` / `action_released`; it never reads raw devices.

signal action_pressed(action: StringName)
signal action_released(action: StringName)

const Steering := preload("res://simulation/steering.gd")

## Every hunter action. Keys and gamepad buttons are bound below; touch buttons call press()/release().
const ACTIONS: Array[StringName] = [&"attack", &"skill_1", &"skill_2", &"ultimate", &"dodge", &"guard", &"lock_on"]

## The touch joystick writes here (-1..1 each axis, y down).
var touch_move := Vector2.ZERO
var _held := {}


func _ready() -> void:
	_bind_defaults()


## The stick direction from every source: keyboard/gamepad or the touch joystick, length 0..1.
func get_move() -> Vector2:
	var pad := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return Steering.combine(Steering.dead_zone(pad), touch_move)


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


## Lets go of everything (pause, focus lost, scene change): no stuck inputs.
func release_all() -> void:
	touch_move = Vector2.ZERO
	for action in _held.keys():
		release(action)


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
		&"dodge": [KEY_SPACE], &"guard": [KEY_SHIFT], &"lock_on": [KEY_TAB],
	}
	var buttons := {
		&"attack": JOY_BUTTON_X, &"skill_1": JOY_BUTTON_Y, &"skill_2": JOY_BUTTON_B, &"dodge": JOY_BUTTON_A,
		&"ultimate": JOY_BUTTON_RIGHT_STICK, &"guard": JOY_BUTTON_LEFT_SHOULDER, &"lock_on": JOY_BUTTON_RIGHT_SHOULDER,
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
