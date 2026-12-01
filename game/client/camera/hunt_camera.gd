extends Camera3D
## The hunt camera: angled above and behind the hunter, following smoothly. Lock-on keeps the hunter and the locked
## monster both in frame and pulls back for big monsters (each lockable node has a "size" meta in metres).
## Zoom with the mouse wheel or a pinch (later); clamped to a comfortable range.

signal lock_changed(target: Node3D)

@export var distance := 11.0
@export var pitch_degrees := 50.0
@export var follow_speed := 8.0
@export var min_zoom := 0.7
@export var max_zoom := 1.4
@export var lock_range := 30.0
## The camera never goes further from the arena centre than this (0 = no limit): keeps the trees out of the way.
@export var bounds_radius := 0.0

var follow: Node3D = null
var target: Node3D = null
var zoom := 1.0
var _yaw := 0.0
var _focus := Vector3.ZERO


func _ready() -> void:
	fov = 50.0
	Controls.action_pressed.connect(_on_action)
	if follow:
		_focus = follow.global_position
		_place(1.0)


func _exit_tree() -> void:
	if Controls.action_pressed.is_connected(_on_action):
		Controls.action_pressed.disconnect(_on_action)


func _on_action(action: StringName) -> void:
	if action == &"lock_on":
		toggle_lock()


## Locks onto the nearest lockable within range, or lets go if already locked. Returns the new target.
func toggle_lock() -> Node3D:
	if is_instance_valid(target):
		_set_target(null)
		return null
	var best: Node3D = null
	var best_d := lock_range
	for n in get_tree().get_nodes_in_group(&"lockable"):
		var node := n as Node3D
		if node == null or follow == null:
			continue
		var d := node.global_position.distance_to(follow.global_position)
		if d < best_d:
			best = node
			best_d = d
	_set_target(best)
	return best


func _set_target(t: Node3D) -> void:
	target = t
	if follow and "lock_target" in follow:
		follow.lock_target = t
	lock_changed.emit(t)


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
	var dist := distance * zoom
	if is_instance_valid(target):
		var to_target := target.global_position - follow.global_position
		to_target.y = 0.0
		# (look from behind the hunter towards the monster; frame the point between them; pull back for big ones)
		if to_target.length() > 0.5:
			_yaw = lerp_angle(_yaw, atan2(-to_target.x, -to_target.z), blend * 0.6)
		var size := float(target.get_meta(&"size", 2.0))
		want_focus = follow.global_position.lerp(target.global_position, 0.4) + Vector3(0, 1.0 + size * 0.15, 0)
		dist = maxf(dist, 7.0 + size * 2.2 + to_target.length() * 0.35)
	_focus = _focus.lerp(want_focus, blend)
	var pitch := deg_to_rad(pitch_degrees)
	var back := Vector3(sin(_yaw), 0.0, cos(_yaw)) # (behind = opposite of the forward direction)
	var p := _focus + back * cos(pitch) * dist + Vector3.UP * sin(pitch) * dist
	# (stay inside the tree line: near the edge the camera comes in over the hunter instead of hiding behind trees)
	var flat := Vector2(p.x, p.z)
	if bounds_radius > 0.0 and flat.length() > bounds_radius:
		flat = flat.normalized() * bounds_radius
		p = Vector3(flat.x, p.y, flat.y)
	global_position = p
	look_at(_focus, Vector3.UP)
