extends Camera3D
## The hunt camera, MOBA style: a fixed angle from above (it never turns, so "up" on the stick and on a skill drag is
## always "up" on screen), following the hunter smoothly. With a target (the monster, set automatically by the hunt)
## it frames both: the focus leans towards the target and the camera pulls back for big monsters and long distances
## (each target node has a "size" meta in metres). Zoom with the mouse wheel; clamped to a comfortable range.

@export var distance := 12.0
@export var pitch_degrees := 55.0
@export var follow_speed := 8.0
@export var min_zoom := 0.7
@export var max_zoom := 1.4
## Beyond this distance the target no longer pulls the framing (the hunter stays centred).
@export var frame_range := 22.0
## The camera never goes further from the arena centre than this (0 = no limit): keeps the trees out of the way.
@export var bounds_radius := 0.0

var follow: Node3D = null
var target: Node3D = null
var zoom := 1.0
var _focus := Vector3.ZERO
var _dist := 12.0


func _ready() -> void:
	fov = 50.0
	if follow:
		_focus = follow.global_position
		_place(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom - 0.08, min_zoom, max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + 0.08, min_zoom, max_zoom)


func _physics_process(delta: float) -> void:
	_place(clampf(follow_speed * delta, 0.0, 1.0))


func _place(blend: float) -> void:
	if follow == null:
		return
	var want_focus := follow.global_position + Vector3(0, 1.0, 0)
	var want_dist := distance * zoom
	if is_instance_valid(target):
		var to_target := target.global_position - follow.global_position
		to_target.y = 0.0
		var d := to_target.length()
		if d < frame_range:
			# (lean towards the monster and pull back so both fit; less lean as it gets far, so the hunter stays on screen)
			var size := float(target.get_meta(&"size", 2.0))
			var lean := 0.35 * clampf(1.0 - d / frame_range, 0.0, 1.0) + 0.1
			want_focus = follow.global_position.lerp(target.global_position, lean) + Vector3(0, 1.0 + size * 0.1, 0)
			want_dist = maxf(want_dist, (8.0 + size * 1.6 + d * 0.3) * zoom)
	_focus = _focus.lerp(want_focus, blend)
	_dist = lerpf(_dist, want_dist, blend * 0.5)
	var pitch := deg_to_rad(pitch_degrees)
	var back := Vector3(0.0, 0.0, 1.0) # (fixed: the camera always looks north, down -Z)
	var p := _focus + back * cos(pitch) * _dist + Vector3.UP * sin(pitch) * _dist
	# (stay inside the tree line: near the edge the camera comes in over the hunter instead of hiding behind trees)
	var flat := Vector2(p.x, p.z)
	if bounds_radius > 0.0 and flat.length() > bounds_radius:
		flat = flat.normalized() * bounds_radius
		p = Vector3(flat.x, p.y, flat.y)
	global_position = p
	look_at(_focus, Vector3.UP)
