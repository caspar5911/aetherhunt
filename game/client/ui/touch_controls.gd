extends Control
## Touch controls, MOBA style: a floating joystick wherever the left thumb lands, and an arc of action buttons on the
## right. Multi-touch: each finger is tracked by its index, so moving and attacking at once works.
## With `emulate_touch_from_mouse` on, a desktop mouse drives it too (for testing).

const JOYSTICK_RADIUS := 70.0
const LEFT_ZONE := 0.45 # (the left 45% of the screen starts the joystick)

## Buttons: action, label, offset from the bottom-right corner (in units of the attack button's size), size factor.
const BUTTONS := [
	[&"attack", "ATK", Vector2(-1.25, -1.25), 1.0],
	[&"skill_1", "1", Vector2(-3.05, -0.95), 0.62],
	[&"skill_2", "2", Vector2(-2.75, -2.55), 0.62],
	[&"ultimate", "ULT", Vector2(-1.35, -3.25), 0.66],
	[&"dodge", "DODGE", Vector2(-4.3, -0.7), 0.6],
	[&"guard", "GUARD", Vector2(-4.25, -2.1), 0.52],
	[&"lock_on", "LOCK", Vector2(-0.75, -4.6), 0.46],
]

## Optional: returns 0..1 readiness for an action (1 = ready), drawn as a fill on the button. Set by the hunt.
var readiness: Callable = Callable()
var _stick_finger := -1
var _stick_base := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _button_fingers := {} # finger index -> action


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT) # (anchors alone left it 0×0: buttons drawn off screen)
	mouse_filter = Control.MOUSE_FILTER_IGNORE # (touch arrives through _input; let the 3D world see the rest)


func _unit() -> float:
	return clampf(minf(size.x, size.y) * 0.13, 56.0, 120.0)


func _button_rect(i: int) -> Array:
	var b: Array = BUTTONS[i]
	var u := _unit()
	var centre := size + (b[2] as Vector2) * u
	return [centre, u * 0.5 * float(b[3])]


func _button_at(p: Vector2) -> int:
	for i in BUTTONS.size():
		var r := _button_rect(i)
		if p.distance_to(r[0]) <= float(r[1]) * 1.15:
			return i
	return -1


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			var i := _button_at(t.position)
			if i >= 0:
				_button_fingers[t.index] = BUTTONS[i][0]
				Controls.press(BUTTONS[i][0])
				get_viewport().set_input_as_handled()
			elif t.position.x < size.x * LEFT_ZONE and _stick_finger < 0:
				_stick_finger = t.index
				_stick_base = t.position
				_stick_pos = t.position
				get_viewport().set_input_as_handled()
		else:
			if _button_fingers.has(t.index):
				Controls.release(_button_fingers[t.index])
				_button_fingers.erase(t.index)
			if t.index == _stick_finger:
				_stick_finger = -1
				Controls.touch_move = Vector2.ZERO
		queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_finger:
			_stick_pos = d.position
			var v := (_stick_pos - _stick_base) / JOYSTICK_RADIUS
			Controls.touch_move = v.limit_length(1.0)
			# (the base follows a thumb that wanders too far, so the stick never "sticks" at the rim)
			if (_stick_pos - _stick_base).length() > JOYSTICK_RADIUS * 1.6:
				_stick_base = _stick_pos - (_stick_pos - _stick_base).normalized() * JOYSTICK_RADIUS * 1.6
			queue_redraw()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if _stick_finger >= 0:
		draw_circle(_stick_base, JOYSTICK_RADIUS, Color(1, 1, 1, 0.12))
		draw_arc(_stick_base, JOYSTICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.45), 2.0, true)
		draw_circle(_stick_base + (_stick_pos - _stick_base).limit_length(JOYSTICK_RADIUS), 30.0, Color(1, 1, 1, 0.55))
	for i in BUTTONS.size():
		var r := _button_rect(i)
		var held := Controls.is_held(BUTTONS[i][0])
		var c: Vector2 = r[0]
		var rad: float = r[1]
		draw_circle(c, rad, Color(0.1, 0.12, 0.1, 0.55 if not held else 0.8))
		var ready := 1.0 if not readiness.is_valid() else float(readiness.call(BUTTONS[i][0]))
		if ready < 1.0:
			# (cooling down: a dark cover that shrinks as it gets ready, and a progress ring)
			draw_circle(c, rad, Color(0, 0, 0, 0.45))
			draw_arc(c, rad - 3.0, -PI / 2.0, -PI / 2.0 + TAU * ready, 40, Color(1, 0.86, 0.45, 0.9), 4.0, true)
		draw_arc(c, rad, 0.0, TAU, 40, Color(1, 0.86, 0.45, 0.9) if held else Color(1, 1, 1, 0.6), 3.0, true)
		var label: String = BUTTONS[i][1]
		var fs := int(rad * (0.5 if label.length() <= 3 else 0.34))
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(font, c + Vector2(-w / 2.0, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _enter_tree() -> void:
	# (held highlights follow keyboard and gamepad presses too; redrawn only when something changes, not every frame)
	Controls.action_pressed.connect(_on_action_changed)
	Controls.action_released.connect(_on_action_changed)


func _exit_tree() -> void:
	Controls.action_pressed.disconnect(_on_action_changed)
	Controls.action_released.disconnect(_on_action_changed)


func _on_action_changed(_action: StringName) -> void:
	queue_redraw()


func _process(_delta: float) -> void:
	# (only while something is cooling down, so the rings fill smoothly; otherwise no redraws)
	if readiness.is_valid():
		for b in BUTTONS:
			if float(readiness.call(b[0])) < 1.0:
				queue_redraw()
				return
