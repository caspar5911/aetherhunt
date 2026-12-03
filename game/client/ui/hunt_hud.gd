extends Control
## The hunt HUD: the monster's name and health bar (with a rage mark), the hunter's health and Resolve, the faints left,
## and the end screen (hunt complete / hunt failed) with Restart. Reads the simulation; draws only when values change.

signal restart_requested
signal upgrades_requested
var debrief: Control
var report := {}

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
	debrief=preload("res://client/ui/hunt_debrief.gd").new()
	add_child(debrief)
	debrief.replay_requested.connect(func():restart_requested.emit())
	debrief.upgrades_requested.connect(func():upgrades_requested.emit())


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
	if _result!=&"" and not report.is_empty():debrief.present(report)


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
