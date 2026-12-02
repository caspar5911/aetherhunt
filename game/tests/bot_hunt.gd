extends SceneTree
## Bot playtests: scripted hunters play the real hunt scene through the Controls layer only (stick and buttons, as a
## player would). They may *read* the screen (the monster's state and its telegraph on the ground), never change it.
##   careless: holds ATTACK (auto-walks in and swings), taps Cleave when ready,
##             never moves, dodges or guards                                     → must LOSE (the fight is not trivial)
##   skilled:  reads each telegraph, steps or dodges out at the last moment,
##             attacks from the side in openings, uses skills when ready,
##             drag-aims Shield Charge at the monster                            → must WIN in time (it is fair)
## Usage: godot --headless --fixed-fps 60 --path game -s res://tests/bot_hunt.gd [-- seeds=1,2,3] [world=emerald_forest]
## In the open forest the hunt starts at camp with the monster roaming far away: the skilled bot follows the paths
## to it (the same waypoint rule the monster uses) and must still win within FOREST_LIMIT_SECONDS.
## Logs per run: result, fight time, faints, hits taken per attack, parts broken, staggers; and wall vs sim time.

const Geo := preload("res://simulation/geometry.gd")
const LIMIT_SECONDS := 300.0
const FOREST_LIMIT_SECONDS := 360.0

var _failures: Array[String] = []
var _log: Dictionary = {}
var progress_test_path := ""
var progress_capture_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return fallback


func _world() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("world="):
			return a.substr(6)
	return "clearing"


func _seeds() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			return Array(a.substr(6).split(",")).map(func(s): return int(s))
	return [7]


func _run() -> void:
	var controls: Node = root.get_node(^"Controls")
	for seed_value in _seeds():
		for bot in [&"careless", &"skilled"]:
			var r: Dictionary = await _hunt(controls, bot, seed_value)
			print("%-8s seed %-3d %-6s in %5.1f s | faints %d | hits taken %s | dodged %d (perfect %d) | parts broken %s | staggers %d | moves %s | wall %.1f s%s"
				% [bot, seed_value, r.result, r.seconds, r.faints, str(r.hits), r.dodged, r.perfect, str(r.broken), r.staggers,
				str(r.moves), r.wall, (" | forest " + str(r.forest)) if not r.forest.is_empty() else ""])
			if bot == &"careless" and r.result == &"won":
				_failures.append("seed %d: the careless bot won: the fight is too easy" % seed_value)
			if bot == &"skilled" and r.result != &"won":
				_failures.append("seed %d: the skilled bot did not win (%s in %.0f s): too hard or unfair" % [seed_value, r.result, r.seconds])
			if r.stuck:
				_failures.append("seed %d %s: a stuck state (%s)" % [seed_value, bot, r.stuck])
	for f in _failures:
		printerr("FAIL " + f)
	print("%d failed" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _hunt(controls: Node, bot: StringName, seed_value: int) -> Dictionary:
	var main: Node = load("res://client/main.tscn").instantiate()
	main.seed_value = seed_value
	main.world_id = _world()
	main.species_id = _arg("species", "bristleback")
	main.weapon_id = _arg("weapon", "sword_and_shield")
	main.tier_id = _arg("tier", "")
	main.trial_id = _arg("trial", "")
	main.progress_path = progress_test_path
	root.add_child(main)
	await physics_frame
	var sim: RefCounted = main.controller.sim
	var stats := {result = &"", seconds = 0.0, faints = 0, hits = {}, dodged = 0, perfect = 0, broken = [], staggers = 0,
		wall = 0.0, stuck = "", moves = {}, forest = {}}
	main.controller.sim_event.connect(_count.bind(stats))
	var started := Time.get_ticks_msec()
	var hunter: Node3D = main.hunter
	var camera: Camera3D = main.camera
	var dodged_for := -1
	var last_attack := -100
	var last_pos := Vector2.ZERO
	var still_ticks := 0
	if bot == &"careless":
		controls.press(&"attack") # (and never lets go)
	var limit := FOREST_LIMIT_SECONDS if main.world.open else LIMIT_SECONDS
	while sim.result == &"" and sim.tick < int(limit * 60.0):
		await physics_frame
		var m = sim.monster
		var me := Vector2(hunter.global_position.x, hunter.global_position.z)
		var h = sim.hunters[1]
		var want := Vector2.ZERO # (the world direction the bot wants to move)
		var radius := 0.45 + 0.35
		var threatened := false
		if bot == &"skilled" and m.state == &"windup":
			var shape: Dictionary = m.attack_shape()
			if Geo.touches(shape, me, radius):
				threatened = true
				var left: int = m.state_until - sim.tick
				var away := _escape(shape, me, m.pos)
				if left <= 8 and dodged_for != m.state_until and h.dodges.charges > 0:
					want = away
					_stick(controls, camera, want)
					controls.press(&"dodge")
					controls.release(&"dodge")
					dodged_for = m.state_until
					continue
				want = away # (time to spare: run out of it)
		if m.state == &"active" and m.attack == &"charge" and bot == &"skilled":
			var lane_dir: Vector2 = m.facing
			var side := signf(Geo.right_of(lane_dir).dot(me - m.pos))
			want = Geo.right_of(lane_dir) * (side if side != 0.0 else 1.0)
			threatened = true
		if not threatened and bot == &"careless":
			if h.aether_ready():
				controls.press(&"ultimate") # (mashes the ULT the moment it is full)
				controls.release(&"ultimate")
			elif h.cleave_cd.ready() and sim.in_reach(me):
				controls.press(&"skill_1")
				controls.release(&"skill_1")
		elif not threatened:
			# (attack from the side, just behind the shoulder: out of the tusk sweep's arc)
			var side := signf(Geo.right_of(m.facing).dot(me - m.pos))
			var spot := Geo.to_world(m.pos, m.facing, Vector2((side if side != 0.0 else 1.0) * 2.6, 0.0))
			# (round a corner in the forest: head for the next waypoint along the paths)
			var head: Vector2 = main.world.next_waypoint(me, spot, 0.45)
			var to := head - me
			want = to.normalized() if to.length() > 0.6 else Vector2.ZERO
			var close := me.distance_to(m.pos) < 4.2
			if close and m.state != &"windup" and sim.tick - last_attack >= 12:
				var opening: bool = m.state == &"staggered" or m.state == &"exhausted" or m.state == &"recover"
				if h.aether_ready() and opening:
					# (saves the ULT for an opening; dragged towards the monster, half the ring)
					controls.cast(&"ultimate", _screen(camera, m.pos - me) * 0.5)
				elif h.cleave_cd.ready():
					controls.press(&"skill_1")
					controls.release(&"skill_1")
				elif h.charge_cd.ready() and opening:
					# (dragged on screen towards the monster, as a player aims it)
					controls.cast(&"skill_2", _screen(camera, m.pos - me))
				else:
					controls.press(&"attack")
					controls.release(&"attack")
				last_attack = sim.tick
		_stick(controls, camera, want)
		# (a stuck check: the hunter should never be frozen for long while it wants to move and nothing stops it)
		if want.length() > 0.1 and h.move_scale() > 0.5 and me.distance_to(last_pos) < 0.01:
			still_ticks += 1
			if still_ticks > 240:
				stats.stuck = "the hunter could not move for 4 s at %s" % str(me)
		else:
			still_ticks = 0
		last_pos = me
	controls.release_all()
	await _after_hunt(main, stats)
	stats.result = sim.result if sim.result != &"" else &"timeout"
	stats.seconds = sim.tick / 60.0
	stats.faints = sim.faints
	stats.wall = (Time.get_ticks_msec() - started) / 1000.0
	if main.progression != null: stats.profile = main.progression.profile.duplicate(true)
	if not progress_capture_dir.is_empty() and sim.result == &"won":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(progress_capture_dir+"/rewards.png")
	main.queue_free()
	await process_frame
	return stats


## A hook for tests built on the bots: runs after the hunt ends, before the scene is freed. Nothing by default.
func _after_hunt(_main: Node, _stats: Dictionary) -> void:
	pass


func _count(e: Dictionary, stats: Dictionary) -> void:
	if e.type in [&"fleeing", &"resting", &"woke", &"lost_interest", &"roaming", &"noticed", &"back_to_camp"]:
		stats.forest[e.type] = stats.forest.get(e.type, 0) + 1
	match e.type:
		&"move_started":
			stats.moves[e.move] = stats.moves.get(e.move, 0) + 1
		&"hit", &"guarded":
			stats.hits[e.attack] = stats.hits.get(e.attack, 0) + 1
		&"dodged", &"perfect_dodge":
			stats.dodged += 1
			if e.type == &"perfect_dodge":
				stats.perfect += 1
		&"part_broken":
			stats.broken.append(String(e.part))
		&"staggered":
			stats.staggers += 1


## Which way out of an attack shape: sideways out of a lane, away from a sector's or circle's centre.
func _escape(shape: Dictionary, me: Vector2, monster_pos: Vector2) -> Vector2:
	match shape.kind:
		&"lane":
			var r := Geo.right_of(shape.facing)
			var side := signf(r.dot(me - shape.start))
			return r * (side if side != 0.0 else 1.0)
		&"sector", &"circle":
			var c: Vector2 = shape.centre
			var away := me - c
			return away.normalized() if away.length() > 0.01 else (me - monster_pos).normalized()
	return Vector2.ZERO


## Points the touch stick in a world direction (the inverse of simulation/steering.gd).
func _stick(controls: Node, camera: Camera3D, world: Vector2) -> void:
	controls.touch_move = _screen(camera, world)


## A world direction on the ground as a screen direction (x right, y down), given the camera's yaw.
func _screen(camera: Camera3D, world: Vector2) -> Vector2:
	if world.length() < 0.01:
		return Vector2.ZERO
	var yaw := camera.global_rotation.y
	var forward := Vector2(-sin(yaw), -cos(yaw))
	var right := Vector2(cos(yaw), -sin(yaw))
	var d := world.normalized()
	return Vector2(d.dot(right), -d.dot(forward))
