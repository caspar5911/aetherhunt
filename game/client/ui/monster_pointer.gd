extends Control
## Open hunting grounds: when the hunted monster is off screen, an arrow at the screen's edge points to it with its
## distance; the name of the area the hunter is in shows at the top. Clearing lunges can also leave the screen,
## so tracking arrows work in both worlds. Redrawn every frame, cheaply.

var camera: Camera3D
var hunter: Node3D
var monster_view: Node3D
var world: RefCounted
var monster_name := "Monster"
var top_clearance := 92.0
var bottom_span := Vector2.ZERO
var _location_style := preload("res://client/ui/theme_kit.gd").box(Color(.025,.07,.1,.8),8,Color("45616a"),1,0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if world == null or camera == null or not is_instance_valid(monster_view):
		return
	var font := ThemeDB.fallback_font
	var me := Vector2(hunter.global_position.x, hunter.global_position.z)
	var area_id: StringName = world.area_of(me) if world.open else &""
	if area_id != &"":
		var label: String = world.area(area_id).name
		var label_rect := location_rect(label)
		draw_style_box(_location_style,label_rect)
		draw_string(font,label_rect.position+Vector2(12,16),label,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color(1,1,.9))
	var target := monster_view.global_position + Vector3(0, 1.5, 0)
	var on_screen := not camera.is_position_behind(target)
	var p := get_global_transform_with_canvas().affine_inverse()*camera.unproject_position(target)
	var metres := int(round(me.distance_to(Vector2(monster_view.global_position.x,monster_view.global_position.z))))
	var text := "%s %d m" % [monster_name,metres]
	var layout := tracking_layout(p,on_screen,text)
	if layout.is_empty():return
	var tip: Vector2=layout.tip;var dir: Vector2=layout.dir;var at: Vector2=layout.at
	var side := Vector2(-dir.y,dir.x)
	draw_colored_polygon(PackedVector2Array([tip,tip-dir*26+side*14,tip-dir*26-side*14]),Color(1,.75,.3,.95))
	draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,15,4,Color(0,0,0,.6))
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)


func tracking_layout(p: Vector2,on_screen: bool,text: String) -> Dictionary:
	var font := ThemeDB.fallback_font
	var margin := 40.0
	var top := maxf(112,top_clearance+18)
	var safe := Rect2(Vector2(margin,top),size-Vector2(margin*2,top+margin))
	if on_screen and safe.has_point(p):return {}
	# (off screen: an arrow on the edge of the safe area, in the monster's direction from the screen centre)
	var centre := size / 2.0
	var dir := (p - centre).normalized() if on_screen else -(p - centre).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.UP
	var t := INF
	for axis in 2:
		if absf(dir[axis]) > 0.0001:
			var lo: float = safe.position[axis] - centre[axis]
			var hi: float = safe.end[axis] - centre[axis]
			t = minf(t, (hi if dir[axis] > 0.0 else lo) / dir[axis])
	var tip := centre + dir * t
	# (keep clear of the thumbs: the button cluster bottom-right and the joystick bottom-left)
	if tip.x > size.x * 0.55 and tip.y > size.y * 0.42:
		tip.y = size.y * 0.42
	elif tip.x < size.x * 0.3 and tip.y > size.y * 0.55:
		tip.y = size.y * 0.55
	var tw := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	if tip.y>size.y*.55:
		var span := bottom_span if bottom_span.y>bottom_span.x else Vector2(size.x*.27,size.x*.58)
		var low := span.x+tw*.5+4;var high := span.y-tw*.5-4
		if high>low:tip.x=clampf(tip.x-dir.x*46,low,high)+dir.x*46
		else:tip.y=minf(tip.y,size.y*.42)
	var at := (tip-dir*46-Vector2(tw*.5,-5)).clamp(Vector2(8,top+6),size-Vector2(tw+8,8))
	var text_rect := Rect2(at-Vector2(0,font.get_ascent(15)),Vector2(tw,font.get_ascent(15)+font.get_descent(15))).grow(4)
	return {tip=tip,dir=dir,at=at,text_rect=text_rect}


func location_rect(label: String) -> Rect2:
	var width := ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+24
	return Rect2((size.x-width)*.5,size.y-26,width,22)
