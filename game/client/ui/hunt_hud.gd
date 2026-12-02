extends Control
## The hunt HUD: the monster's name and health bar (with a rage mark), the hunter's health and Resolve, the faints left,
## and the end screen (hunt complete / hunt failed) with Restart. Reads the simulation; draws only when values change.

signal restart_requested

var sim: RefCounted # (simulation/hunt_sim.gd)
var hunter_id := 1
var _last := ""
var _result := &""
var _restart_rect := Rect2()
var reward_text := ""
## After a win the end screen waits this long, so the loot can burst out and fly to the hunter first.
var won_screen_delay_ms := 2600
var _result_seen_at := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if sim == null:
		return
	var h = sim.hunters[hunter_id]
	var key := "%d|%d|%d|%d|%s|%s|%s|%d" % [int(sim.monster.hp), int(h.hp), h.resolve, sim.faints, str(sim.monster.is_enraged(sim.tick)), sim.result, str(size),
		int(h.shield_hp) if sim.tick < h.shield_until else 0]
	if key != _last:
		_last = key
		queue_redraw()
	if sim.result != &"" and _result_seen_at < 0:
		_result_seen_at = Time.get_ticks_msec()
	var wait := won_screen_delay_ms if sim.result == &"won" else 0
	var shown: StringName = sim.result if sim.result != &"" and Time.get_ticks_msec() - _result_seen_at >= wait else &""
	if shown != _result:
		_result = shown
		queue_redraw()
	if reward_text != "": queue_redraw()
	if _result != &"" and Time.get_ticks_msec() - _result_seen_at < (won_screen_delay_ms if _result == &"won" else 0) + 1400:
		queue_redraw() # (the end screen is animating: keep drawing)


func _input(event: InputEvent) -> void:
	if _result == &"":
		return
	var tap: bool = event is InputEventScreenTouch and event.pressed and _restart_rect.has_point(event.position)
	var key: bool = event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode in [KEY_R, KEY_ENTER, KEY_SPACE]
	if tap or key:
		get_viewport().set_input_as_handled()
		restart_requested.emit()


func _draw() -> void:
	if sim == null:
		return
	var font := ThemeDB.fallback_font
	var m = sim.monster
	draw_style_box(preload("res://client/ui/theme_kit.gd").box(Color(0.025,0.07,0.1,0.88), 12, Color("567b7e"), 1), Rect2(10,18,328,80))
	draw_style_box(preload("res://client/ui/theme_kit.gd").box(Color(0.025,0.07,0.1,0.84), 10, Color("a28b61"), 1), Rect2(size.x*.5-294,8,588,46))
	# the monster: name and bar, top centre
	var bw := minf(size.x * 0.5, 560.0)
	var bx := (size.x - bw) / 2.0
	var by := 18.0
	var rage: bool = m.is_enraged(sim.tick)
	_text(font, Vector2(size.x / 2.0, by + 2.0), String(m.data.name) + ("  ·  ENRAGED" if rage else ""), 20, Color(1.0, 0.55, 0.45) if rage else Color.WHITE, true)
	_bar(Rect2(bx, by + 10.0, bw, 14.0), m.hp / float(m.data.hp), Color(0.85, 0.25, 0.2) if rage else Color("d9b477"))
	# the hunter: health, Resolve pips, faints left, top left
	var h = sim.hunters[hunter_id]
	_bar(Rect2(16, 46, 260, 16), h.hp / h.max_hp, Color("6dc4b8"))
	if h.shield_hp > 0.0 and sim.tick < h.shield_until:
		# (Bulwark Slam's shield: a blue band over the health bar, its share of max health)
		draw_rect(Rect2(16, 42, 260.0 * clampf(h.shield_hp / h.max_hp, 0.0, 1.0), 6), Color(0.55, 0.85, 1.0, 0.95))
	_text(font, Vector2(20, 40), "Hunter  %d / %d" % [int(h.hp), int(h.max_hp)], 15, Color.WHITE, false)
	for i in int(h.kit.resolve_max):
		draw_circle(Vector2(290 + i * 18, 52), 6, Color(0.7, 0.9, 1.0) if i < h.resolve else Color(1, 1, 1, 0.2))
	var left: int = sim.faints_allowed - sim.faints
	_text(font, Vector2(20, 84), "Faints left", 15, Color(1, 0.9, 0.8), false)
	for i in sim.faints_allowed:
		# (drawn, not text: the fallback font has no ● glyph)
		if i < left:
			draw_circle(Vector2(112 + i * 18, 79), 6, Color(1.0, 0.85, 0.6))
		else:
			draw_arc(Vector2(112 + i * 18, 79), 6, 0.0, TAU, 16, Color(1, 1, 1, 0.4), 2.0)
	if h.is_downed():
		_text(font, Vector2(size.x / 2.0, size.y * 0.35), "Downed: back to camp soon…", 28, Color(1, 0.6, 0.5), true)
	# the end screen
	if _result != &"":
		# (the end screen plays in: the title slams in, the stats and rewards follow, the button last —
		# the money moment of a hunt, not a static wall of text)
		var t: float = (Time.get_ticks_msec() - _result_seen_at - (won_screen_delay_ms if _result == &"won" else 0)) / 1000.0
		var ease_out := func(k: float) -> float: return 1.0 - pow(clampf(1.0 - k, 0.0, 1.0), 3.0)
		var title_a: float = 1.0 if _result == &"lost" else clampf(t / 0.35, 0.0, 1.0)
		var dim: float = 0.55 * clampf(t / 0.4, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, dim))
		var won := _result == &"won"
		var ty: float = size.y * 0.38 - 26.0 * (1.0 - ease_out.call(title_a))
		_text(font, Vector2(size.x / 2.0, ty), "HUNT COMPLETE" if won else "HUNT FAILED", 54,
			Color(1.0, 0.85, 0.35, title_a) if won else Color(1.0, 0.45, 0.4, title_a), true)
		var line_a: float = clampf((t - 0.3) / 0.3, 0.0, 1.0) if won else 1.0
		if line_a > 0.0:
			var secs := int(sim.tick / 60.0)
			var broke: Array = m.broken.keys()
			var line := "Time %d:%02d  ·  Parts broken: %s" % [secs / 60, secs % 60, ", ".join(broke.map(func(p): return String(p).capitalize())) if not broke.is_empty() else "none"]
			_text(font, Vector2(size.x / 2.0, ty + 46.0), line, 20, Color(1, 1, 1, line_a), true)
		var reward_a: float = clampf((t - 0.55) / 0.35, 0.0, 1.0) if won else 1.0
		if reward_a > 0.0:
			_text(font, Vector2(size.x / 2.0, ty + 80.0 + 10.0 * (1.0 - reward_a)), reward_text, 17, Color(0.8, 1, 0.8, reward_a), true)
			if won and String(m.data.get("tier","")) == "alpha":
				_text(font, Vector2(size.x / 2.0, ty + 108.0), "Alpha bonus: double commons and a rare material", 17, Color(0.55, 0.75, 1.0, reward_a), true)
		var button_a: float = clampf((t - 0.9) / 0.3, 0.0, 1.0)
		_restart_rect = Rect2(size.x / 2.0 - 120.0, size.y * 0.55, 240.0, 64.0)
		if button_a > 0.0:
			# (the restart button: a dark panel with a gold trim and gold text, not a flat gold slab)
			draw_rect(_restart_rect, Color(0.1, 0.07, 0.04, 0.95 * button_a))
			draw_rect(_restart_rect, Color(GOLD, button_a), false, 3.0)
			draw_rect(_restart_rect.grow(-4.0), Color(0.95, 0.78, 0.32, 0.25 * button_a), false, 1.5)
			_text(font, _restart_rect.get_center() + Vector2(0, 9), "Hunt again", 26, Color(GOLD, button_a), true)


const GOLD := Color(0.95, 0.78, 0.32)


func _bar(r: Rect2, k: float, colour: Color) -> void:
	# (MOBA-style frame: a dark well, the fill with a bright top edge for depth, a gold trim around it)
	draw_rect(r.grow(3.0), Color(0.07, 0.05, 0.03, 0.88))
	var w := r.size.x * clampf(k, 0.0, 1.0)
	draw_rect(Rect2(r.position, Vector2(w, r.size.y)), colour)
	draw_rect(Rect2(r.position, Vector2(w, 2.5)), colour.lightened(0.35))
	draw_rect(r.grow(3.0), GOLD, false, 2.0)


func _text(font: Font, at: Vector2, s: String, fs: int, c: Color, centred: bool) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at - Vector2(w / 2.0 if centred else 0.0, 0.0)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.8))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
