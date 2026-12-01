extends RefCounted
## Turning stick input into a world direction, independent of nodes, so it can be tested.


## A stick vector (x right, y down, as Godot reports it) in the camera's frame becomes a direction on the ground.
## `camera_yaw` is the camera's rotation around the up axis in radians. The result has length 0..1.
static func world_direction(stick: Vector2, camera_yaw: float) -> Vector3:
	var s := stick.limit_length(1.0)
	if s.length() < 0.001:
		return Vector3.ZERO
	# Forward on screen (stick up, y < 0) is the camera's forward on the ground (-Z rotated by yaw).
	var forward := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
	var right := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	return right * s.x + forward * -s.y


## Combines keyboard/gamepad and touch sticks: the stronger one wins, the result never exceeds length 1.
static func combine(a: Vector2, b: Vector2) -> Vector2:
	return (a if a.length() >= b.length() else b).limit_length(1.0)


## A dead zone with rescaling: tiny thumb drift is ignored, but full tilt is still full speed.
static func dead_zone(v: Vector2, zone: float = 0.15) -> Vector2:
	var l := v.length()
	if l <= zone:
		return Vector2.ZERO
	return v.normalized() * clampf((l - zone) / (1.0 - zone), 0.0, 1.0)
