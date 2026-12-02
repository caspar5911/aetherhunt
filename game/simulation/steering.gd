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


## A dead zone with a smooth response curve (feel study docs/FEEL_STUDY.md 2.1): tiny thumb drift is ignored,
## then the speed ramps in smoothly (no pop at the zone's edge), and full tilt arrives at ~85% of the travel so
## the last bit of stick travel is forgiving rather than lost.
const DEAD_ZONE := 0.14
const FULL_AT := 0.85

static func dead_zone(v: Vector2, zone: float = DEAD_ZONE) -> Vector2:
	var l := v.length()
	if l <= zone:
		return Vector2.ZERO
	var t := clampf((l - zone) / (FULL_AT - zone), 0.0, 1.0)
	return v.normalized() * (t * t * (3.0 - 2.0 * t))
