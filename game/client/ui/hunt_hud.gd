extends Control
## The hunt HUD: the monster's name and health bar (with a rage mark), the hunter's health and Resolve, the faints left,
## and the end screen (hunt complete / hunt failed) with Restart. Reads the simulation; draws only when values change.

const HEAD_CLEARANCE := 92.0 # boss panel ends at84; four-pixel guard allowance leaves four pixels clear
const Glyphs := preload("res://client/ui/ability_glyphs.gd")
const ThemeKit := preload("res://client/ui/theme_kit.gd")
const Status := preload("res://client/ui/combat_status.gd")

signal restart_requested
signal upgrades_requested
signal next_requested
var debrief: Control
var report := {}

var sim: RefCounted # (simulation/hunt_sim.gd)
var hunter_id := 1
var _last := ""
var _status := {}
var _portrait: Texture2D
var _panel := ThemeKit.box(Color(.025,.07,.1,.92),12,Color("45616a"),1)
var _boss_panel := ThemeKit.box(Color(.025,.07,.1,.90),12,Color("97815b"),1)
var _rage_panel := ThemeKit.box(Color(.09,.035,.035,.93),12,Color("c36a57"),1)
var _portrait_frame := ThemeKit.box(Color("182f38"),9,ThemeKit.GOLD,1,0)
var _chip := ThemeKit.box(Color("0d222c"),5,Color("3b5962"),1,0)
var _result := &""
var _restart_rect := Rect2()
var reward_text := ""
## After a win the end screen waits this long, so the loot can burst out and fly to the hunter first.
var won_screen_delay_ms := 2600
var _result_seen_at := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if sim!=null:
		_status=Status.snapshot(sim,hunter_id)
		var path := "res://assets/ui/portraits/"+String(sim.monster.data.id)+".png"
		if ResourceLoader.exists(path):_portrait=load(path)
	debrief=preload("res://client/ui/hunt_debrief.gd").new()
	add_child(debrief)
	debrief.replay_requested.connect(func():restart_requested.emit())
	debrief.upgrades_requested.connect(func():upgrades_requested.emit())
	debrief.next_requested.connect(func():next_requested.emit())


func _process(_delta: float) -> void:
	if sim == null:
		return
	var next := Status.snapshot(sim,hunter_id)
	var key := var_to_str(next)+str(size)+String(sim.result)
	if key != _last:
		_last=key;_status=next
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
	if sim==null or _status.is_empty():return
	var font := ThemeDB.fallback_font
	var layout := Status.layout(size)
	var boss: Rect2=layout.boss;var bar: Rect2=layout.boss_bar;var portrait := Rect2(boss.position+Vector2(8,10),Vector2(54,54))
	draw_style_box(_rage_panel if _status.rage else _boss_panel,boss)
	draw_style_box(_portrait_frame,portrait)
	if _portrait!=null:draw_texture_rect(_portrait,portrait.grow(-3),false,Color.WHITE)
	var name := _fit_text(font,String(_status.name),20,bar.size.x-(88 if _status.rage else 0))
	_text(font,Vector2(bar.position.x,26),name,20,ThemeKit.TEXT,false)
	if _status.rage:_text(font,Vector2(bar.end.x-76,26),"ENRAGED",14,Color("f2aa8d"),false)
	_bar(bar,float(_status.monster_fraction),Color("c86f57") if _status.rage else ThemeKit.GOLD)
	_draw_parts(font,layout.parts,_status.parts)
	# Selected weapon identity, health, active shield, Resolve and shared faint allowance.
	var panel: Rect2=layout.hunter
	draw_style_box(_panel,panel)
	var icon := Rect2(24,27,42,42)
	draw_texture_rect(Glyphs.texture_for(sim.hunters[hunter_id].kit,&"attack"),icon,false,ThemeKit.GOLD)
	_text(font,Vector2(78,36),_fit_text(font,String(_status.kit_name),15,145),15,ThemeKit.TEXT,false)
	var hp := "%d / %d" % [_status.hp,_status.max_hp]
	_text(font,Vector2(304-font.get_string_size(hp,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x,36),hp,14,ThemeKit.TEXT,false)
	_bar(layout.hunter_bar,float(_status.health),Color("74bfb4"))
	if float(_status.shield)>0:
		draw_rect(Rect2(78,42,224*float(_status.shield),3),Color("a0dbed"))
	_text(font,Vector2(78,84),"Faints",14,ThemeKit.MUTED,false)
	for i in int(_status.faints_allowed):
		var at := Vector2(132+i*15,79)
		if i<int(_status.faints):draw_circle(at,4.5,ThemeKit.GOLD)
		else:draw_arc(at,4.5,0,TAU,16,ThemeKit.MUTED,1.5,true)
	var count: int=_status.resolve_max
	if count>0:
		var first := 314-(count-1)*14
		_text(font,Vector2(first-56,84),"Resolve",14,ThemeKit.MUTED,false)
		for i in count:
			var at := Vector2(first+i*14,79)
			var diamond := PackedVector2Array([at+Vector2(0,-4),at+Vector2(4,0),at+Vector2(0,4),at+Vector2(-4,0),at+Vector2(0,-4)])
			if i<int(_status.resolve):draw_colored_polygon(diamond,Color("a0d7db"))
			else:draw_polyline(diamond,Color("64818a"),1.5,true)
	if _status.downed:_text(font,Vector2(size.x*.5,size.y*.35),"Downed: back to camp soon...",28,Color("f2aa8d"),true)

func _draw_parts(font: Font,area: Rect2,rows: Array) -> void:
	if rows.is_empty():return
	var width := (area.size.x-(rows.size()-1)*6)/rows.size()
	for i in rows.size():
		var row: Dictionary=rows[i]
		var rect := Rect2(area.position+Vector2(i*(width+6),0),Vector2(width,area.size.y))
		draw_style_box(_chip,rect)
		var accent := ThemeKit.GOLD if row.broken else Color("87bfbc")
		draw_rect(Rect2(rect.position+Vector2(3,rect.size.y-3),Vector2((width-6)*float(row.progress),2)),accent)
		var at := rect.position+Vector2(10,10)
		if row.broken:draw_polyline(PackedVector2Array([at+Vector2(-4,0),at+Vector2(-1,3),at+Vector2(5,-4)]),accent,2,true)
		else:draw_polyline(PackedVector2Array([at+Vector2(0,-4),at+Vector2(4,0),at+Vector2(0,4),at+Vector2(-4,0),at+Vector2(0,-4)]),accent,1.5,true)
		_text(font,rect.position+Vector2(20,15),_fit_text(font,String(row.label),14,width-25),14,accent if row.broken else ThemeKit.TEXT,false)

func _fit_text(font: Font,text: String,fs: int,width: float) -> String:
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<=width:return text
	while not text.is_empty() and font.get_string_size(text+"...",HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>width:text=text.left(-1)
	return text+"..."


const GOLD := Color(0.95, 0.78, 0.32)


func _bar(r: Rect2,k: float,colour: Color) -> void:
	draw_rect(r.grow(2),Color("07171f"))
	var width := r.size.x*clampf(k,0,1)
	draw_rect(Rect2(r.position,Vector2(width,r.size.y)),colour)
	draw_rect(Rect2(r.position,Vector2(width,2)),colour.lightened(.3))
	for quarter in [1,2,3]:
		var x: float=r.position.x+r.size.x*float(quarter)/4
		draw_line(Vector2(x,r.position.y),Vector2(x,r.end.y),Color(0,0,0,.24),1)
	draw_rect(r.grow(2),colour.darkened(.15),false,1)


func _text(font: Font, at: Vector2, s: String, fs: int, c: Color, centred: bool) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at - Vector2(w / 2.0 if centred else 0.0, 0.0)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 2, Color(0, 0, 0, 0.8))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
