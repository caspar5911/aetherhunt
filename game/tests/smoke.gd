extends SceneTree
## Smoke test: runs the real main scene headless and drives it through the Controls layer like a player would.
## Usage: godot --headless --path game -s res://tests/smoke.gd   (exit code 0 = passed)

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		_failures.append(what)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	var controls: Node = root.get_node_or_null(^"Controls")
	_check(controls != null, "the Controls autoload is loaded")
	if controls == null:
		quit(1)
		return
	var main: Node = load("res://client/main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	var hunter: Node3D = main.get_node(^"Hunter")
	var camera: Camera3D = main.get_node(^"HuntCamera")
	_check(hunter != null and camera != null, "the hunter and the camera exist")
	_check(main.get_viewport().get_camera_3d() == camera, "the hunt camera is the current camera")
	var touch: Control = main.get_node(^"UI/TouchControls")
	var view := main.get_viewport().get_visible_rect().size
	_check(touch.size.distance_to(view) < 1.0, "the touch controls cover the screen (%s on %s)" % [str(touch.size), str(view)])
	for i in touch.BUTTONS.size():
		var r: Array = touch._button_rect(i)
		var c: Vector2 = r[0]
		var inside := c.x - float(r[1]) >= 0.0 and c.y - float(r[1]) >= 0.0 and c.x + float(r[1]) <= view.x and c.y + float(r[1]) <= view.y
		_check(inside, "the %s button is fully on screen" % str(touch.BUTTONS[i][1]))
	var start := hunter.global_position
	_check(absf(start.y) < 0.3, "the hunter stands on the ground (y %.2f)" % start.y)

	# push the touch joystick right for one second: the hunter runs right (+X, the camera looks down -Z)
	controls.touch_move = Vector2(1, 0)
	await _frames(60)
	controls.touch_move = Vector2.ZERO
	var moved := hunter.global_position - start
	_check(moved.x > 3.0 and absf(moved.z) < 0.6, "the stick moves the hunter right (%s)" % str(moved))
	_check(absf(hunter.rotation.y - (-PI / 2.0)) < 0.25, "the hunter turned to face where it ran (yaw %.2f)" % hunter.rotation.y)

	# two dodges, then a third is refused until a charge comes back
	await _frames(30)
	var before := hunter.global_position
	controls.press(&"dodge")
	controls.release(&"dodge")
	_check(hunter.is_invulnerable(), "a dodge starts with an invulnerable window")
	await _frames(20)
	_check(hunter.global_position.distance_to(before) > 2.5, "the dodge carries the hunter (%.2f m)" % hunter.global_position.distance_to(before))
	controls.press(&"dodge")
	controls.release(&"dodge")
	await _frames(20)
	_check(hunter.dodges.charges == 0, "both dodge charges spent")
	_check(not hunter.dodge(), "a third dodge is refused")
	await _frames(80)
	_check(hunter.dodges.charges >= 1, "a charge comes back after the recharge time")

	# lock-on finds the stand-in Bristleback and the hunter turns to it; again lets go
	controls.press(&"lock_on")
	controls.release(&"lock_on")
	await _frames(40)
	_check(camera.target == main.get_node(^"TrainingBoar"), "lock-on finds the Bristleback")
	var to_boar: Vector3 = camera.target.global_position - hunter.global_position
	var facing := -hunter.global_transform.basis.z
	_check(Vector2(facing.x, facing.z).normalized().dot(Vector2(to_boar.x, to_boar.z).normalized()) > 0.9, "the locked hunter faces the monster")
	controls.press(&"lock_on")
	controls.release(&"lock_on")
	await _frames(2)
	_check(camera.target == null, "pressing lock-on again lets go")

	# the boundary keeps the hunter in the clearing: run at it in several directions; each run must reach the edge
	# (more than 20 m out: not stopped early by a rock or the monster) and stop there (less than 26 m)
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0.7, 0.7)]:
		hunter.global_position = Vector3(0, 0.2, 4)
		hunter.velocity = Vector3.ZERO
		controls.touch_move = dir
		await _frames(60 * 7)
		var r := Vector2(hunter.global_position.x, hunter.global_position.z).length()
		_check(r > 18.0 and r < 26.0, "running %s reaches the edge and stops there (%.1f m out)" % [str(dir), r])
	controls.touch_move = Vector2.ZERO

	# no stuck inputs: release_all clears the stick and held buttons
	controls.touch_move = Vector2(1, 1)
	controls.press(&"guard")
	controls.release_all()
	_check(controls.touch_move == Vector2.ZERO and not controls.is_held(&"guard"), "release_all lets go of everything")

	print("%d failed" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
