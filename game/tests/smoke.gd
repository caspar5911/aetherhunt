extends SceneTree
## Smoke test: runs the real hunt scene headless and drives it through the Controls layer like a player would.
## Usage: godot --headless --path game -s res://tests/smoke.gd   (exit code 0 = passed)

var _failures: Array[String] = []
var _events: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		_failures.append(what)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _tap(controls: Node, action: StringName) -> void:
	controls.press(action)
	controls.release(action)


## A real touch event, as a finger on the screen would send it.
func _touch(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = down
	root.push_input(e, true) # (headless has no display to deliver Input.parse_input_event)
	await _frames(2)


func _drag(index: int, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = to
	root.push_input(e, true) # (headless has no display to deliver Input.parse_input_event)
	await _frames(2)


func _run() -> void:
	var controls: Node = root.get_node_or_null(^"Controls")
	_check(controls != null, "the Controls autoload is loaded")
	if controls == null:
		quit(1)
		return
	root.size = Vector2i(1280, 720) # (a phone-shaped landscape screen: headless starts square)
	await process_frame
	var main: Node = load("res://client/main.tscn").instantiate()
	main.seed_value = 12345
	root.add_child(main)
	var sim: RefCounted = main.controller.sim
	sim.monster.paused = true # (movement checks first, with the Bristleback standing still from the first tick)
	await _frames(5)
	main.controller.sim_event.connect(func(e: Dictionary) -> void: _events.append(e))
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
	for i in touch.BUTTONS.size():
		for j in range(i + 1, touch.BUTTONS.size()):
			var a: Array = touch._button_rect(i)
			var b: Array = touch._button_rect(j)
			_check((a[0] as Vector2).distance_to(b[0]) >= float(a[1]) + float(b[1]),
				"the %s and %s buttons do not overlap" % [touch.BUTTONS[i][1], touch.BUTTONS[j][1]])
	var atk_r: float = touch._button_rect(0)[1]
	var short_side := minf(view.x, view.y)
	_check(atk_r * 2.0 >= minf(short_side * 0.22, 220.0),
		"the ATTACK button is big (%.0f px on a screen %s)" % [atk_r * 2.0, str(view)])
	var start := hunter.global_position
	_check(absf(start.y) < 0.3, "the hunter stands on the ground (y %.2f)" % start.y)

	# the stick moves the hunter right (+X: the camera looks down -Z) and the hunter turns to face it
	controls.touch_move = Vector2(1, 0)
	await _frames(60)
	controls.touch_move = Vector2.ZERO
	var moved := hunter.global_position - start
	_check(moved.x > 3.0 and absf(moved.z) < 0.6, "the stick moves the hunter right (%s)" % str(moved))
	_check(absf(hunter.rotation.y - (-PI / 2.0)) < 0.25, "the hunter turned to face where it ran (yaw %.2f)" % hunter.rotation.y)

	# touch drift under the dead zone must not move the hunter (the same filter as the gamepad stick)
	await _frames(20) # (let the glide from the full-tilt run above finish first)
	var still := hunter.global_position
	controls.touch_move = Vector2(0.05, 0)
	await _frames(30)
	_check(hunter.global_position.distance_to(still) < 0.3, "touch drift under the dead zone does not move the hunter (%.2f m)" % hunter.global_position.distance_to(still))
	controls.touch_move = Vector2.ZERO

	# dodges go through the simulation: two, then a third is refused until a charge comes back
	await _frames(30)
	var before := hunter.global_position
	_tap(controls, &"dodge")
	await _frames(2)
	_check(hunter.is_invulnerable(), "a dodge starts with an invulnerable window")
	await _frames(20)
	_check(hunter.global_position.distance_to(before) > 2.5, "the dodge carries the hunter (%.2f m)" % hunter.global_position.distance_to(before))
	_tap(controls, &"dodge")
	await _frames(20)
	_check(hunter.dodges.charges == 0, "both dodge charges spent")
	_events.clear()
	_tap(controls, &"dodge")
	await _frames(2)
	_check(_events.any(func(e): return e.type == &"refused" and e.action == &"dodge"), "a third dodge is refused")
	await _frames(80)
	_check(hunter.dodges.charges >= 1, "a charge comes back after the recharge time")

	# auto-target (MOBA style): the Bristleback is the target from the start; the camera never turns
	var boar: Node3D = main.get_node(^"Bristleback")
	_check(camera.target == boar and hunter.target == boar, "the Bristleback is targeted automatically")
	var yaw0 := camera.global_rotation.y

	# the boundary keeps the hunter in the clearing (each run reaches the edge and stops there)
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0.7, 0.7)]:
		hunter.global_position = Vector3(0, 0.2, 4)
		hunter.velocity = Vector3.ZERO
		controls.touch_move = dir
		await _frames(60 * 7)
		var r := Vector2(hunter.global_position.x, hunter.global_position.z).length()
		_check(r > 18.0 and r < 26.0, "running %s reaches the edge and stops there (%.1f m out)" % [str(dir), r])
	controls.touch_move = Vector2.ZERO

	# attacking: walk up to the standing Bristleback's head and strike; Cleave goes on cooldown
	hunter.global_position = Vector3(sim.monster.pos.x, 0.2, sim.monster.pos.y + 5.2)
	hunter.velocity = Vector3.ZERO
	await _frames(5)
	var hp0: float = sim.monster.hp
	_events.clear()
	_tap(controls, &"attack")
	await _frames(30)
	_tap(controls, &"skill_1")
	await _frames(40)
	_check(sim.monster.hp < hp0, "strikes damage the Bristleback (%.0f → %.0f)" % [hp0, sim.monster.hp])
	_check(_events.any(func(e): return e.type == &"part_hit"), "a strike lands on a part")
	_check(main._readiness(&"skill_1") < 1.0, "Cleave is cooling down after use")
	_check(main.get_node(^"UI/HUD") != null, "the HUD is up")
	await _frames(320) # (Cleave ready again)

	# a skill dragged to the right on screen strikes to the right in the world (+X), through real touch events
	hunter.global_position = Vector3(sim.monster.pos.x - 2.0, 0.2, sim.monster.pos.y + 4.0)
	hunter.velocity = Vector3.ZERO
	await _frames(5)
	_events.clear()
	var s1: Vector2 = touch._button_rect(1)[0]
	await _touch(0, s1, true)
	await _drag(0, s1 + Vector2(160, 0))
	_check(controls.aiming.get(&"action", &"") == &"skill_1", "dragging Cleave shows the aim")
	_check(main.aim.visible, "the aim indicator is on the ground")
	await _touch(0, s1 + Vector2(160, 0), false)
	await _frames(30)
	var cleaves := _events.filter(func(e): return e.type == &"strike" and e.move == &"cleave")
	_check(cleaves.size() == 1 and (cleaves[0].shape.facing as Vector2).dot(Vector2(1, 0)) > 0.95,
		"a Cleave dragged right strikes right (%s)" % (str(cleaves[0].shape.facing) if cleaves.size() == 1 else "no strike"))
	_check(controls.aiming.is_empty() and not main.aim.visible, "the aim clears after the cast")

	# dragging onto the cancel spot cancels: nothing cast, no cooldown spent
	_events.clear()
	var s2: Vector2 = touch._button_rect(2)[0]
	var cancel: Vector2 = touch._cancel_rect()[0]
	await _touch(1, s2, true)
	await _drag(1, cancel)
	_check(controls.aiming.get(&"cancel", false), "over the cancel spot the aim turns to cancel")
	await _touch(1, cancel, false)
	await _frames(20)
	_check(not _events.any(func(e): return e.type == &"move_started"), "a cancelled Shield Charge does nothing")
	_check(main._readiness(&"skill_2") >= 1.0, "and spends no cooldown")

	# the ULT: its gauge has been filling from the hits so far; full, a drag towards the monster leaps and slams
	var c = hunter.combat
	_check(c.aether > 0.0 and main._readiness(&"ultimate") >= 0.0, "hits fill the Aether gauge (%.0f / %.0f)" % [c.aether, float(c.kit.ultimate.aether_max)])
	c.gain_aether(1000.0)
	hunter.global_position = Vector3(sim.monster.pos.x + 6.0, 0.2, sim.monster.pos.y)
	hunter.velocity = Vector3.ZERO
	await _frames(5)
	_events.clear()
	var ult: Vector2 = touch._button_rect(3)[0]
	await _touch(3, ult, true)
	await _drag(3, ult + Vector2(-110, 0)) # (left, towards the monster; about half the ring)
	_check(main.aim.visible and main.aim._path.visible, "aiming the ULT shows the leap and the landing circle")
	var hp_before: float = sim.monster.hp
	var x_before := hunter.global_position.x
	await _touch(3, ult + Vector2(-110, 0), false)
	await _frames(50)
	_check(_events.any(func(e): return e.type == &"strike" and e.move == &"bulwark_slam"), "Bulwark Slam lands")
	_check(sim.monster.hp < hp_before, "and hurts the Bristleback (%.0f → %.0f)" % [hp_before, sim.monster.hp])
	_check(hunter.global_position.x < x_before - 1.5, "the hunter leapt towards it (x %.1f → %.1f)" % [x_before, hunter.global_position.x])
	_check(_events.any(func(e): return e.type == &"shielded") and c.aether == 0.0, "it shields the hunter and empties the gauge")
	await _frames(400) # (shield and cooldowns run out)

	# holding ATTACK out of reach walks the hunter in, then keeps swinging
	hunter.global_position = Vector3(sim.monster.pos.x + 7.0, 0.2, sim.monster.pos.y + 6.0)
	hunter.velocity = Vector3.ZERO
	await _frames(5)
	var far := hunter.global_position.distance_to(boar.global_position)
	_events.clear()
	var atk: Vector2 = touch._button_rect(0)[0]
	await _touch(2, atk, true)
	await _frames(60 * 4)
	await _touch(2, atk, false)
	var swings := _events.filter(func(e): return e.type == &"strike").size()
	_check(hunter.global_position.distance_to(boar.global_position) < far - 3.0,
		"holding ATTACK walks the hunter in (%.1f → %.1f m)" % [far, hunter.global_position.distance_to(boar.global_position)])
	_check(swings >= 4 and _events.any(func(e): return e.type == &"part_hit"), "and keeps swinging once in reach (%d swings)" % swings)
	_check(absf(camera.global_rotation.y - yaw0) < 0.01, "the camera never turned (MOBA: fixed angle)")

	# the Bristleback fights: it telegraphs before it attacks
	sim.monster.paused = false
	_events.clear()
	var telegraph_at := -1
	var hit_at := -1
	for i in 60 * 12:
		await physics_frame
		for e in _events:
			if e.type == &"telegraph" and telegraph_at < 0:
				telegraph_at = sim.tick
			if e.type in [&"hit", &"guarded", &"dodged", &"perfect_dodge", &"perfect_guard"] and hit_at < 0:
				hit_at = sim.tick
		_events.clear()
		if hit_at > 0:
			break
	_check(telegraph_at > 0, "the Bristleback telegraphs an attack")
	_check(telegraph_at > 0 and hit_at > telegraph_at, "its attack reaches the hunter after the telegraph (%d ticks of warning)" % (hit_at - telegraph_at))

	# no stuck inputs: release_all clears the stick and held buttons
	controls.touch_move = Vector2(1, 1)
	controls.press(&"guard")
	controls.release_all()
	_check(controls.touch_move == Vector2.ZERO and not controls.is_held(&"guard"), "release_all lets go of everything")

	# sound: the bank is an autoload with the looping bed configured (headless cannot start playback:
	# the Dummy driver has no output — the configuration is what we can verify here; a phone test hears it)
	var bank: Node = root.get_node_or_null(^"/root/SoundBank")
	_check(bank != null, "the SoundBank autoload is loaded")
	if bank != null:
		for loop_name in ["ambience", "music"]:
			var stream: AudioStreamWAV = bank._streams[loop_name]
			_check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s loops forward" % loop_name)
			_check((bank._players[loop_name] as AudioStreamPlayer).stream == stream, "%s's player has its stream" % loop_name)
		bank.play(&"hit")
		bank.play(&"does_not_exist") # (unknown names are silently ignored)
		bank.enabled = false
		bank.play(&"hit") # (a disabled bank is silent)
		bank.enabled = true

	print("%d failed" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
