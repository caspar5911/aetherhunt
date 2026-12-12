extends Control
## Touch controls, MOBA style (like the big mobile MOBAs):
## - a joystick wherever the left thumb lands (a faint resting stick shows where);
## - a big ATTACK button (hold to keep attacking; out of reach the hunter walks in by itself);
## - skills around it: tap = cast at the target; press and drag = aim (a blue shape on the ground), release = cast,
##   release over the ✕ = cancel (no cooldown spent);
## - Dodge and Guard (hold) further left. Sizes follow the screen height: big enough for a thumb on a phone.
## Multi-touch: each finger is tracked by its index, so moving, attacking and aiming at once works.
## With `emulate_touch_from_mouse` on, a desktop mouse drives it too (for testing).

const Glyphs := preload("res://client/ui/ability_glyphs.gd")

const LEFT_ZONE := 0.5 # (a touch on the left half that misses every button starts the joystick)
## A skill dragged less than this many pixels is a tap: assisted aim. Scaled with the screen (about 3% of the
## short edge, clamped) so it feels the same on every device (feel study docs/FEEL_STUDY.md 2.3).
const DRAG_DEADZONE_MIN := 14.0
const DRAG_DEADZONE_MAX := 40.0

## Buttons: action, label, centre offset from the bottom-right corner and diameter, both in units of the ATTACK button's
## diameter (`_unit()`).
const BUTTONS := [
	[&"attack", "ATTACK", Vector2(-0.72, -0.72), 1.0],
	[&"skill_1", "Cleave", Vector2(-1.72, -0.6), 0.66],
	[&"skill_2", "Charge", Vector2(-1.43, -1.43), 0.66],
	[&"ultimate", "ULT", Vector2(-0.63, -1.72), 0.7],
	[&"dodge", "Dodge", Vector2(-2.85, -0.55), 0.6],
	[&"guard", "Guard", Vector2(-2.6, -1.62), 0.56],
]
const CANCEL := [Vector2(-1.0, -2.75), 0.8] # (shown only while aiming; big enough for a hurried thumb)

## Optional: returns readiness for an action: 1 = ready, 0..1 = cooling down (drawn as a ring), below 0 = locked.
var readiness: Callable = Callable()
var kit: Dictionary = {}
var excluded_rects: Array[Rect2] = []

func label_for(action: StringName) -> String:
	match action:
		&"skill_1": return str(kit.get("cleave",{}).get("label","Cleave"))
		&"skill_2": return str(kit.get("shield_charge",{}).get("label","Charge"))
		&"ultimate": return str(kit.get("ultimate",{}).get("label","ULT"))
		&"dodge": return str(kit.get("dodge_label","Dodge"))
	for b in BUTTONS:
		if b[0] == action: return b[1]
	return ""

func action_visible(action: StringName) -> bool:
	return action != &"guard" or bool(kit.get("guard_enabled",true))

var _stick_finger := -1
var _stick_base := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _button_fingers := {} # finger index -> action (held buttons)
var _aim_finger := -1
var _aim_action := &""
var _aim_centre := Vector2.ZERO
var _aim_pos := Vector2.ZERO
var _ready_last := {} # action -> last readiness seen (to spot the moment a cooldown ends)
var _ready_flash := {} # action -> wall-clock msec until which the ready flash is drawn
var _denied := {} # action -> wall-clock msec until which the refusal shake is drawn
const DENY_MS := 350

## A press the rules refused (cooldown, busy, displaced, camp...): a short red shake on that button,
## so a tap never vanishes without the player seeing it.
func deny(action: StringName) -> void:
	if action_visible(action):
		_denied[action] = Time.get_ticks_msec() + DENY_MS
		queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT) # (anchors alone left it 0×0: buttons drawn off screen)
	mouse_filter = Control.MOUSE_FILTER_IGNORE # (touch arrives through _input; let the 3D world see the rest)


## The ATTACK button's diameter: about a quarter of the screen height (about 17 mm on a typical phone).
func _unit() -> float:
	return clampf(minf(size.x, size.y) * 0.24, 110.0, 260.0)


func stick_radius() -> float:
	return _unit() * 0.55


## The tap-vs-drag threshold in pixels, from the current screen size.
func drag_deadzone() -> float:
	return clampf(minf(size.x, size.y) * 0.03, DRAG_DEADZONE_MIN, DRAG_DEADZONE_MAX)


## [centre, radius] of button i.
func _button_rect(i: int) -> Array:
	var b: Array = BUTTONS[i]
	var u := _unit()
	return [size + (b[2] as Vector2) * u, u * 0.5 * float(b[3])]


## Camera feet stay between the resting stick and the actual visible button cluster.
func foot_region() -> Rect2:
	var left := maxf(size.x*.27,_unit()*1.6+8)
	var right := size.x*.58
	for i in BUTTONS.size():
		if not action_visible(BUTTONS[i][0]):continue
		var button := _button_rect(i)
		right=minf(right,float(button[0].x)-float(button[1])-8)
	if right<=left:return Rect2(.27,.32,.31,.51) # unusably narrow reports retain a finite fallback
	return Rect2(left/maxf(size.x,1),.32,(right-left)/maxf(size.x,1),.51)


func _cancel_rect() -> Array:
	var u := _unit()
	return [size + (CANCEL[0] as Vector2) * u, u * 0.5 * float(CANCEL[1])]


func _button_at(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in BUTTONS.size():
		if not action_visible(BUTTONS[i][0]):
			continue
		var r := _button_rect(i)
		var d := p.distance_to(r[0])
		if d <= float(r[1]) * 1.12 and d < best_d:
			best = i
			best_d = d
	return best


func _ready_of(action: StringName) -> float:
	return 1.0 if not readiness.is_valid() else float(readiness.call(action))


## The current aim as a screen vector: direction, and length 0..1 = how far across the aim ring (the ultimate lands
## that far along its leap range). Zero while still within the tap dead zone.
func _aim_dir() -> Vector2:
	var v := _aim_pos - _aim_centre
	return Vector2.ZERO if v.length() < drag_deadzone() else (v / (_unit() * 1.1)).limit_length(1.0)


func _over_cancel(p: Vector2) -> bool:
	var r := _cancel_rect()
	return p.distance_to(r[0]) <= float(r[1]) * 1.2


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_touch_down(t.index, get_global_transform_with_canvas().affine_inverse()*t.position)
		else:
			_touch_up(t.index, get_global_transform_with_canvas().affine_inverse()*t.position, t.canceled)
		queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_finger:
			_stick_pos = get_global_transform_with_canvas().affine_inverse()*d.position
			var v := (_stick_pos - _stick_base) / stick_radius()
			Controls.touch_move = v.limit_length(1.0)
			# (the base follows a thumb that wanders too far, so the stick never "sticks" at the rim)
			if (_stick_pos - _stick_base).length() > stick_radius() * 1.6:
				_stick_base = _stick_pos - (_stick_pos - _stick_base).normalized() * stick_radius() * 1.6
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif d.index == _aim_finger:
			_aim_pos = get_global_transform_with_canvas().affine_inverse()*d.position
			Controls.aiming = {action = _aim_action, dir = _aim_dir(), cancel = _over_cancel(_aim_pos)}
			queue_redraw()
			get_viewport().set_input_as_handled()


func _touch_down(index: int, p: Vector2) -> void:
	if not Rect2(Vector2.ZERO,size).has_point(p):return
	for rect in excluded_rects:
		if rect.has_point(p):
			return
	var i := _button_at(p)
	if i >= 0:
		var action: StringName = BUTTONS[i][0]
		get_viewport().set_input_as_handled()
		var ready := _ready_of(action)
		if ready < 0.0:
			return # (locked: not in this build yet)
		if action in Controls.AIMED:
			if _aim_finger >= 0 or ready < 1.0:
				return # (one aim at a time; a skill on cooldown cannot be aimed)
			_aim_finger = index
			_aim_action = action
			_aim_centre = _button_rect(i)[0]
			_aim_pos = p
			Controls.aiming = {action = action, dir = Vector2.ZERO, cancel = false}
			return
		_button_fingers[index] = action
		Controls.press(action)
	elif p.x < size.x * LEFT_ZONE and _stick_finger < 0:
		_stick_finger = index
		_stick_base = p
		_stick_pos = p
		get_viewport().set_input_as_handled()


func _touch_up(index: int, p: Vector2, canceled: bool = false) -> void:
	if index == _aim_finger:
		_aim_pos = p
		var cancelled := canceled or _over_cancel(p)
		var dir := _aim_dir()
		var action := _aim_action
		_aim_finger = -1
		_aim_action = &""
		Controls.aiming = {}
		if not cancelled:
			Controls.cast(action, dir)
	if _button_fingers.has(index):
		Controls.release(_button_fingers[index])
		_button_fingers.erase(index)
	if index == _stick_finger:
		_stick_finger = -1
		Controls.touch_move = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var sr := stick_radius()
	if _stick_finger >= 0:
		draw_circle(_stick_base, sr, Color(1, 1, 1, 0.12))
		draw_arc(_stick_base, sr, 0.0, TAU, 48, Color(1, 1, 1, 0.45), 2.5, true)
		draw_circle(_stick_base + (_stick_pos - _stick_base).limit_length(sr), sr * 0.4, Color(1, 1, 1, 0.55))
	else:
		# (resting stick: shows where the thumb goes; it appears wherever the thumb lands on the left half)
		var rest := Vector2(_unit() * 1.05, size.y - _unit() * 0.95)
		draw_circle(rest, sr, Color(0.025, 0.10, 0.14, 0.5))
		draw_arc(rest, sr, 0.0, TAU, 48, Color(0.45, 0.78, 0.78, 0.45), 2.0, true)
		draw_circle(rest, sr * 0.4, Color(0.3, 0.6, 0.64, 0.5))
	for i in BUTTONS.size():
		if not action_visible(BUTTONS[i][0]):
			continue
		var r := _button_rect(i)
		var action: StringName = BUTTONS[i][0]
		var c: Vector2 = r[0]
		var deny_k := clampf(float(int(_denied.get(action, 0)) - Time.get_ticks_msec()) / float(DENY_MS), 0.0, 1.0)
		c.x += sin(Time.get_ticks_msec() / 22.0) * 6.0 * deny_k
		var rad: float = r[1]
		var ready := _ready_of(action)
		var held := Controls.is_held(action) or action == _aim_action
		var locked := ready < 0.0
		var accent := Color("e8c78a") if action in [&"attack", &"ultimate"] else Color("75d2d1")
		draw_circle(c + Vector2(0, 4), rad + 4, Color(0.01, 0.025, 0.04, 0.55))
		draw_circle(c, rad, Color("102b36") if not held else Color("245968"))
		draw_circle(c + Vector2(0, -rad * 0.08), rad * 0.88, Color("1d404b"))
		draw_arc(c, rad - 6, PI * 1.1, PI * 1.9, 32, Color(0.5, 0.8, 0.8, 0.28), 2.0, true)
		_skill_icon(action, c + Vector2(0, -rad * 0.22), rad * 0.43, accent)

		if not locked and ready < 1.0:
			# (cooling down: a dark cover and a progress ring)
			draw_circle(c, rad, Color(0, 0, 0, 0.45))
			draw_arc(c, rad - 4.0, -PI / 2.0, -PI / 2.0 + TAU * ready, 48, Color(1, 0.86, 0.45, 0.95), 6.0, true)
		var rim := accent if not locked else Color("52646c")
		draw_arc(c, rad, 0.0, TAU, 48, rim, 3.5 if action == &"attack" else 3.0, true)
		var flash_until: int = _ready_flash.get(action, 0)
		if flash_until > 0:
			# (just ready again: a fading bright rim)
			var k := clampf(float(flash_until - Time.get_ticks_msec()) / 400.0, 0.0, 1.0)
			draw_arc(c, rad + 4.0, 0.0, TAU, 48, Color(1.0, 0.95, 0.6, 0.85 * k), 5.0, true)
		if deny_k > 0.0:
			draw_arc(c, rad + 3.0, 0.0, TAU, 48, Color(1.0, 0.32, 0.28, 0.9 * deny_k), 5.0, true)
		if action == &"ultimate" and ready >= 1.0:
			# (ready: a pulsing gold glow, so a full gauge is noticed mid-fight)
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
			draw_arc(c, rad + 5.0 + pulse * 4.0, 0.0, TAU, 48, Color(1, 0.82, 0.3, 0.5 + 0.4 * pulse), 5.0, true)
		var label: String = label_for(action)
		var fs := clampi(int(rad*.28),14,22)
		var lines := Glyphs.label_lines(font,label,fs,rad*1.65)
		var baseline := rad*(.72 if lines.size()==1 else .50)
		for line in lines:
			var w := font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
			draw_string(font,c+Vector2(-w*.5,baseline),line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color(1,1,1,.35 if locked else 1))
			baseline+=fs*1.02
	if _aim_finger >= 0:
		_draw_aim(font)


## While aiming: a ring around the skill showing the drag range, the knob under the thumb, and the ✕ cancel spot.
func _draw_aim(font: Font) -> void:
	var reach := _unit() * 1.1
	var cancelling := _over_cancel(_aim_pos)
	draw_arc(_aim_centre, reach, 0.0, TAU, 64, Color(0.55, 0.8, 1.0, 0.5), 3.0, true)
	var knob := _aim_centre + (_aim_pos - _aim_centre).limit_length(reach)
	draw_circle(knob, _unit() * 0.16, Color(1, 0.4, 0.35, 0.8) if cancelling else Color(0.55, 0.8, 1.0, 0.8))
	var cr := _cancel_rect()
	var cc: Vector2 = cr[0]
	var crad: float = cr[1]
	draw_circle(cc, crad, Color(0.85, 0.2, 0.15, 0.85) if cancelling else Color(0.1, 0.12, 0.1, 0.6))
	draw_arc(cc, crad, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 3.0, true)
	var k := crad * 0.42 # (the ✕, drawn: the fallback font has no ✕ glyph)
	draw_line(cc + Vector2(-k, -k), cc + Vector2(k, k), Color.WHITE, 5.0, true)
	draw_line(cc + Vector2(-k, k), cc + Vector2(k, -k), Color.WHITE, 5.0, true)
	var fs := int(crad * 0.34)
	var w := font.get_string_size("Cancel", HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	draw_string(font, cc + Vector2(-w / 2.0, crad + fs + 4.0), "Cancel", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _enter_tree() -> void:
	# (held highlights follow keyboard and gamepad presses too; redrawn only when something changes, not every frame)
	Controls.action_pressed.connect(_on_action_changed)
	Controls.action_released.connect(_on_action_changed)
	Controls.inputs_reset.connect(_on_inputs_reset)


func _exit_tree() -> void:
	Controls.action_pressed.disconnect(_on_action_changed)
	Controls.action_released.disconnect(_on_action_changed)
	Controls.inputs_reset.disconnect(_on_inputs_reset)


## A paused app may never receive the old fingers' release events. Forget their ownership and any unfinished cast.
func _on_inputs_reset() -> void:
	_stick_finger = -1
	_button_fingers.clear()
	_aim_finger = -1
	_aim_action = &""
	queue_redraw()


func _on_action_changed(_action: StringName) -> void:
	queue_redraw()


func _process(_delta: float) -> void:
	# (only while something is cooling down or flashing, so the rings fill smoothly; otherwise no redraws)
	if not readiness.is_valid():
		return
	var redraw := false
	for b in BUTTONS:
		var a: StringName = b[0]
		var r := float(readiness.call(a))
		if a != &"ultimate" and float(_ready_last.get(a, r)) < 1.0 and r >= 1.0:
			# (a skill just came back: a quick rim flash, so the player notices without looking)
			_ready_flash[a] = Time.get_ticks_msec() + 400
		_ready_last[a] = r
		if (r >= 0.0 and r < 1.0) or (a == &"ultimate" and r >= 1.0): # (charging rings, and the ready glow pulses)
			redraw = true
	var now := Time.get_ticks_msec()
	for a in _denied.keys():
		if now > int(_denied[a]):
			_denied.erase(a)
		redraw = true
	for a in _ready_flash.keys():
		if now > int(_ready_flash[a]):
			_ready_flash.erase(a)
		else:
			redraw = true
	if redraw:
		queue_redraw()


## The visual family follows the actual kit; hit targets and gestures remain independent.
func _skill_icon(action: StringName,c: Vector2,s: float,color: Color) -> void:
	draw_texture_rect(Glyphs.texture_for(kit,action),Rect2(c-Vector2.ONE*s,Vector2.ONE*s*2),false,color)
