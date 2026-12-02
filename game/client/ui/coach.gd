extends Control
## The first-hunt coach: five one-line hints that teach the fight by doing — move, strike, dodge,
## aim a skill, grab loot. Shown only to a hunter with no wins yet; each hint clears the moment
## the player does the thing. Pure step machine (unit-tested) + a small draw pass.

const ThemeKit := preload("res://client/ui/theme_kit.gd")

const STEPS := [
	{key = "move", text = "Drag the left stick to move"},
	{key = "attack", text = "Hold ATTACK to keep hitting"},
	{key = "dodge", text = "Dodge out of the orange warning flashes"},
	{key = "skill", text = "Drag a skill button to aim it"},
	{key = "loot", text = "Walk over loot to grab it"},
]

var step := 0
var done := false
var _flash := 0.0 # (a brief bright tick when a step completes)
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font


## Feed a sim event; returns true when the event advanced the coach.
func on_event(e: Dictionary, hunter_id: int) -> bool:
	if done or e.is_empty():
		return false
	var key: String = STEPS[step].key
	var hit: bool = key == "attack" and e.type == &"strike" and e.hunter == hunter_id \
		or key == "dodge" and e.type == &"dodged_start" and e.hunter == hunter_id \
		or key == "skill" and e.type == &"move_started" and e.hunter == hunter_id \
			and e.move is Dictionary and int(e.move.get(&"step", 0)) == 0
	if hit:
		_advance()
	return hit


## The movement step clears when the hunter actually moves (polled: the stick never emits an event).
func observe_motion(moving: bool) -> bool:
	if done or STEPS[step].key != "move":
		return false
	if moving:
		_advance()
		return true
	return false


func observe_loot() -> bool:
	if done or STEPS[step].key != "loot":
		return false
	_advance()
	return true


func _advance() -> void:
	step += 1
	_flash = 0.6
	if step >= STEPS.size():
		done = true
		step = STEPS.size()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
	if done or _font == null:
		return
	queue_redraw()


func _draw() -> void:
	if done:
		return
	var s := size
	var text: String = STEPS[step].text
	var fs := 21
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 44.0
	var box := Rect2(Vector2(s.x / 2.0 - w / 2.0, 108.0), Vector2(w, 44.0))
	draw_rect(box, Color(0.05, 0.09, 0.08, 0.82))
	draw_rect(box, Color(ThemeKit.GOLD, 0.9), false, 2.0)
	draw_string(_font, box.position + Vector2(22.0, 29.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ThemeKit.TEXT)
	# (progress dots: one per hint, filled up to the current step)
	for i in STEPS.size():
		var at := Vector2(s.x / 2.0 - (STEPS.size() - 1) * 9.0 + i * 18.0, box.end.y + 16.0)
		draw_circle(at, 4.0, ThemeKit.GOLD if i <= step else Color(1, 1, 1, 0.25))
