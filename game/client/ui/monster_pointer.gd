extends Control
## Open hunting grounds: when the hunted monster is off screen, an arrow at the screen's edge points to it with its
## distance; the name of the area the hunter is in shows at the top. Clearing lunges can also leave the screen,
## so tracking arrows work in both worlds. Redrawn every frame, cheaply.

var camera: Camera3D
var hunter: Node3D
var monster_view: Node3D
var world: RefCounted
var monster_name := "Monster"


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
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string_outline(font, Vector2((size.x - w) / 2.0, 70), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.6))
		draw_string(font, Vector2((size.x - w) / 2.0, 70), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 0.9))
	var target := monster_view.global_position + Vector3(0, 1.5, 0)
	var on_screen := not camera.is_position_behind(target)
	var p := camera.unproject_position(target)
	var margin := 40.0
	var safe := Rect2(Vector2(margin, 90), size - Vector2(margin * 2.0, 90 + margin))
	if on_screen and safe.has_point(p):
		return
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
	var side := Vector2(-dir.y, dir.x)
	var col := Color(1.0, 0.75, 0.3, 0.95)
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * 26.0 + side * 14.0, tip - dir * 26.0 - side * 14.0]), col)
	var metres := int(round(me.distance_to(Vector2(monster_view.global_position.x, monster_view.global_position.z))))
	var text := "%s %d m" % [monster_name, metres]
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var at := (tip - dir * 46.0 - Vector2(tw / 2.0, -5.0)).clamp(Vector2(8, 96), size - Vector2(tw + 8, 8))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.6))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
