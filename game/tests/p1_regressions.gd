extends SceneTree
## Real-scene regressions for mobile gesture cancellation and Bulwark Slam's landing.

var failures: Array[String] = []
var events: Array = []


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	print(("ok   " if ok else "FAIL ") + message)
	if not ok:
		failures.append(message)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func touch(index: int, at: Vector2, pressed: bool, canceled: bool = false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	e.canceled = canceled
	root.push_input(e, true)
	await frames(2)


func drag(index: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = at
	root.push_input(e, true)
	await frames(2)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	var controls: Node = root.get_node(^"Controls")
	var main: Node = load("res://client/main.tscn").instantiate()
	main.seed_value = 7
	root.add_child(main)
	var sim = main.controller.sim
	sim.monster.paused = true
	main.controller.sim_event.connect(func(e: Dictionary): events.append(e))
	await frames(5)
	var ui: Control = main.touch
	var hunter = main.hunter
	var c = hunter.combat
	var ult: Vector2 = ui._button_rect(3)[0]
	var stick := Vector2(160, 580)
	c.gain_aether(100.0)
	await touch(0, ult, true)
	await drag(0, ult + Vector2(-120, 0))
	await touch(0, ult + Vector2(-120, 0), false, true)
	check(c.aether == 100.0 and not events.any(func(e): return e.type == &"move_started"),
		"an OS-canceled touch spends no ultimate charge and casts nothing")
	controls.release_all()
	await frames(65)
	c.state = &"idle"
	c.gain_aether(100.0)
	events.clear()

	# Canceling the ultimate leaves the earned gauge intact.
	await touch(0, ult, true)
	await drag(0, ui._cancel_rect()[0])
	await touch(0, ui._cancel_rect()[0], false)
	check(c.aether == 100.0 and not events.any(func(e): return e.type == &"move_started"),
		"canceling the ultimate spends no charge and casts nothing")

	# Android may deliver the old finger-up only after focus returns. It must not finish the old cast.
	await touch(0, ult, true)
	await drag(0, ult + Vector2(-120, 0))
	await touch(1, stick, true)
	await drag(1, stick + Vector2(60, 0))
	controls.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await touch(0, ult + Vector2(-120, 0), false)
	await frames(2)
	check(c.aether == 100.0 and not events.any(func(e): return e.type == &"move_started"),
		"a late finger-up after focus loss cannot cast the old ultimate")
	await touch(2, stick, true)
	await drag(2, stick + Vector2(60, 0))
	check(controls.touch_move.x > 0.5, "a fresh joystick finger works after focus loss without the old finger-up")
	controls.release_all()
	await touch(1, stick, false)
	await touch(2, stick, false)

	# A quick release queued before a physics step must also be discarded on pause.
	events.clear()
	c.state = &"idle"
	c.gain_aether(100.0)
	controls.cast(&"ultimate", Vector2(-0.5, 0))
	controls.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(2)
	check(c.aether == 100.0 and not events.any(func(e): return e.type == &"move_started"),
		"pausing discards an ultimate already queued for the next physics tick")
	await frames(65)

	# The simulation can already have buffered a skill during a basic swing's recovery.
	hunter.global_position = Vector3(0, 0.2, -3.6)
	hunter.velocity = Vector3.ZERO
	c.state = &"idle"
	await frames(4)
	controls.press(&"attack")
	controls.release(&"attack")
	for i in 30:
		await frames(1)
		if c.state == &"recover":
			break
	controls.cast(&"skill_1", Vector2.ZERO)
	await frames(2)
	check(c.queued == &"skill_1", "fixture: Cleave is buffered during basic-chain recovery")
	events.clear()
	controls.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(65)
	check(c.cleave_cd.ready() and not events.any(func(e): return e.type == &"move_started" and e.move == &"cleave"),
		"pausing also cancels skills already buffered in the combat simulation")

	# Clear ground far from rocks and the monster. Half range is a 3 m leap to x=3.
	c.state = &"idle"
	c.gain_aether(100.0)
	hunter.global_position = Vector3(0, 0.2, 4)
	hunter.velocity = Vector3.ZERO
	await frames(4)
	events.clear()
	controls.cast(&"ultimate", Vector2(0.5, 0))
	await frames(65)
	var slams := events.filter(func(e): return e.type == &"strike" and e.move == &"bulwark_slam")
	check(slams.size() == 1, "one cast produces exactly one slam")
	if slams.size() == 1:
		check((slams[0].shape.centre as Vector2).distance_to(Vector2(3, 4)) < 0.12,
			"the slam hits the advertised landing spot (3, 4): %s" % str(slams[0].shape.centre))
	check(Vector2(hunter.global_position.x, hunter.global_position.z).distance_to(Vector2(3, 4)) < 0.15,
		"the hunter stays at the landing spot instead of sliding after the slam: %s" % str(hunter.global_position))
	check(absf(hunter._sword.position.y - 1.0) < 0.01, "the hunter's visual leap returns to ground level")
	check(c.shield_hp > 0.0 and hunter._shield_bubble.visible, "the landed shield is visible on the hunter")

	# A ready ultimate can follow a dodge immediately; the old dodge must not steer its leap.
	c.gain_aether(100.0)
	controls.press(&"dodge")
	controls.release(&"dodge")
	await frames(3)
	var leap_from := Vector2(hunter.global_position.x, hunter.global_position.z)
	events.clear()
	controls.cast(&"ultimate", Vector2(0.5, 0))
	await frames(65)
	var followup := events.filter(func(e): return e.type == &"strike" and e.move == &"bulwark_slam")
	check(followup.size() == 1 and (followup[0].shape.centre as Vector2).distance_to(leap_from + Vector2(3, 0)) < 0.35,
		"an ultimate immediately after a dodge still lands where aimed")

	# Leap over the monster to an open destination, rather than dashing into its ground collider.
	# Move it away from the clearing's seeded decorative rocks for an isolated collision fixture.
	sim.monster.pos = Vector2(0, 0)
	controls.release_all()
	c.state = &"idle"
	c.gain_aether(100.0)
	hunter.global_position = Vector3(3, 0.2, 0)
	hunter.velocity = Vector3.ZERO
	await frames(4)
	var advertised: Vector2 = main.aim.landing_spot(Vector2(-1, 0))
	check(advertised.distance_to(Vector2(-3, 0)) < 0.1, "an open destination across the monster remains available: %s" % str(advertised))
	var occupied: Vector2 = main.aim.landing_spot(Vector2(-0.5, 0))
	check(occupied.x > 1.6 and occupied.x <= 3.0, "an occupied landing inside the monster is pulled back to open ground")
	events.clear()
	controls.cast(&"ultimate", Vector2(-1, 0))
	await frames(65)
	var over_monster := events.filter(func(e): return e.type == &"strike" and e.move == &"bulwark_slam")
	check(over_monster.size() == 1 and (over_monster[0].shape.centre as Vector2).distance_to(advertised) < 0.15,
		"a leap over the monster hits its advertised open landing circle")

	# Solid scenery stops a leap; the preview and cast must agree about that restriction.
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1, 3, 4)
	collider.shape = box
	wall.add_child(collider)
	wall.position = Vector3(2, 1.5, 4)
	root.add_child(wall)
	hunter.global_position = Vector3(0, 0.2, 4)
	hunter.velocity = Vector3.ZERO
	c.state = &"idle"
	c.gain_aether(100.0)
	await frames(4)
	var blocked: Vector2 = main.aim.landing_spot(Vector2(1, 0))
	check(blocked.x > 0.0 and blocked.x < 1.2, "the landing preview stops before a solid obstacle")
	events.clear()
	controls.cast(&"ultimate", Vector2(1, 0))
	await frames(65)
	var at_wall := events.filter(func(e): return e.type == &"strike" and e.move == &"bulwark_slam")
	check(at_wall.size() == 1 and (at_wall[0].shape.centre as Vector2).distance_to(blocked) < 0.15,
		"an obstructed leap lands at its shortened preview instead of sliding along the obstacle")
	wall.queue_free()
	await frames(2)

	# Hunt end resets touch ownership as well as input state; restart must start with a fresh gauge.
	await touch(5, stick, true)
	main.restart()
	await frames(8)
	var fresh: Node
	for child in root.get_children():
		if child.get_script() == load("res://client/main.gd"):
			fresh = child
	check(is_instance_valid(fresh) and fresh.hunter.combat.aether == 0.0, "restarting creates a fresh hunt with an empty gauge")
	check(controls.touch_move == Vector2.ZERO and controls.aiming.is_empty(), "restarting clears gesture state")
	print("%d failed" % failures.size())
	quit(0 if failures.is_empty() else 1)
