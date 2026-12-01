extends SceneTree
## The open hunting ground (Emerald Forest): its shape rules, through the authority, and in the real scene.
## Usage: godot --headless --path game -s res://tests/open_world.gd   (exit code 0 = passed)

const Worlds := preload("res://content/worlds.gd")
const Session := preload("res://network/authority_session.gd")
const MONSTER_R := 1.5
const HUNTER_R := 0.45

var failed := 0


func check(ok: bool, label: String) -> void:
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failed += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	shape_rules()
	far_from_origin()
	clearing_is_unchanged()
	authority_movement()
	await real_scene()
	print("Open world: %d failed" % failed)
	quit(0 if failed == 0 else 1)


func shape_rules() -> void:
	var w = Worlds.make(&"emerald_forest")
	check(w != null and w.areas.size() >= 5, "the forest has its areas (camp, meadow, grove, hollow, nest)")
	for a in w.areas:
		check(w.area_route(&"camp", a.id).size() > 0, "%s is reachable from camp" % a.id)
	check(w.area_route(&"grove", &"hollow") == [&"grove", &"meadow", &"hollow"] or w.area_route(&"grove", &"hollow").size() == 3,
		"grove to hollow goes through one area (%s)" % str(w.area_route(&"grove", &"hollow")))
	# every path carries the monster from centre to centre, around any rock (rules sweep, monster size)
	for p in w.paths:
		var a: Vector2 = w.area(p.a).centre
		var b: Vector2 = w.area(p.b).centre
		var end: Vector2 = w.sweep(a, b - a, MONSTER_R, w.obstacles)
		check(end.distance_to(b) < 1.0, "the monster can walk %s → %s (ends %.1f m short)" % [p.a, p.b, end.distance_to(b)])
	for rock in w.obstacles:
		check(w.inside(rock.centre, float(rock.radius)), "rock at %s stands on walkable ground" % str(rock.centre))
	# walls: a long push out of the meadow stops on the ground; a diagonal push slides along the edge
	var meadow: Vector2 = w.area(&"meadow").centre
	var out: Vector2 = w.sweep(meadow, Vector2(80, 0), HUNTER_R, [])
	check(w.inside(out, HUNTER_R) and out.x < meadow.x + 18.5, "a push east out of the meadow stops at its edge (x %.1f)" % out.x)
	var at_edge := meadow + Vector2(17.0, 0)
	var slid: Vector2 = w.sweep(at_edge, Vector2(3, -3), HUNTER_R, [])
	check(slid.distance_to(at_edge) > 1.5 and w.inside(slid, HUNTER_R), "pushing into the edge at an angle slides along it (%.1f m)" % slid.distance_to(at_edge))
	var rock: Dictionary = w.obstacles[0]
	var before: Vector2 = rock.centre + Vector2(-3.0, 0.3)
	var past: Vector2 = w.sweep(before, Vector2(6, 0), HUNTER_R, w.obstacles)
	check(past.x > rock.centre.x + 1.0, "running into a rock slides around it (x %.1f, rock at %.1f)" % [past.x, rock.centre.x])
	check(not w.inside(Vector2(60, 60), 0.0) and w.inside(w.clamp_point(Vector2(60, 60), HUNTER_R), HUNTER_R),
		"a point far outside clamps back onto the ground")
	check(w.area_of(w.camp) == &"camp" and w.area_of(w.nest) == &"nest", "camp and nest are named areas")


## Far from the origin (the nest is ~46 m north) nothing may snap a body back towards the middle: leap landing,
## Blink, knockback and the monster's push-out all stay where they belong (the old circle rules would not).
func far_from_origin() -> void:
	var w = Worlds.make(&"emerald_forest")
	var nest: Vector2 = w.nest
	var spot := nest + Vector2(4, 2)
	check(w.clamp_point(spot, 0.5) == spot, "a leap landing in the nest stays in the nest")
	var blink: Vector2 = w.sweep(spot, Vector2(-5, 0), HUNTER_R, w.obstacles)
	check(blink.distance_to(spot + Vector2(-5, 0)) < 0.01, "a Blink across the nest goes the full distance")
	var knock: Vector2 = w.sweep(spot, Vector2(0, -3), HUNTER_R, w.obstacles)
	check(knock.distance_to(spot + Vector2(0, -3)) < 0.01, "a knockback in the nest is not clamped")
	var pushed: Array = w.push_out(spot, MONSTER_R, w.obstacles)
	check((pushed[0] as Vector2).distance_to(spot) < 0.01 and not pushed[1], "the monster's push-out leaves it in the nest")
	var body := {"centre": spot, "radius": MONSTER_R}
	var land: Vector2 = w.landing_contact(spot + Vector2(0.3, 0), body, HUNTER_R, w.obstacles, Vector2.RIGHT)
	check(land.distance_to(spot) >= MONSTER_R + HUNTER_R - 0.01 and land.distance_to(nest) < 13.0,
		"landing on the monster in the nest steps out beside it, still in the nest")
	check(w.camera_point(spot) == spot, "the camera may follow into the nest")


## The clearing world is the original circle: same sweep as the old rules, same start points.
func clearing_is_unchanged() -> void:
	var c = Worlds.make(&"clearing")
	var rules := preload("res://simulation/world_rules.gd")
	var rocks: Array = rules.clearing_layout().rocks
	var a: Vector2 = c.sweep(Vector2(0, 5), Vector2(30, 0), HUNTER_R, rocks)
	var b: Vector2 = rules.sweep(Vector2(0, 5), Vector2(30, 0), HUNTER_R, 24.0, rocks)
	check(a == b, "the clearing sweeps exactly like the original circle rules")
	check(c.camp == Vector2(0, 10) and c.monster_start == Vector2(0, -9) and c.walled, "the clearing keeps its start points and walls")


func authority_movement() -> void:
	var s = Session.new({"world_id": "emerald_forest", "seed": 3})
	check(s.configured and s.world.id == &"emerald_forest", "the authority builds the forest from its id")
	check(s.sim.monster.pos == s.world.monster_start and s.sim.camp == s.world.camp, "it starts the monster in Fern Hollow and hunters at camp")
	s.sim.monster.paused = true
	var id: int = s.join("a").actor_id
	check(s.world.area_of(s.sim.hunters[id].pos) == &"camp", "a joining hunter appears in camp")
	# run east for 6 s from camp: the camp's edge stops it on the ground
	var seq := 1
	for t in 360:
		if t % 5 == 0:
			s.submit(id, {"seq": seq, "move": [1, 0], "guard": false, "attack_held": false, "action": "", "aim": [0, 0]})
			seq += 1
		s.step()
	var p: Vector2 = s.sim.hunters[id].pos
	check(s.world.inside(p, HUNTER_R), "the authority keeps a running hunter on the ground (%s)" % str(p))
	# then north along the path into the meadow
	for t in 360:
		if t % 5 == 0:
			s.submit(id, {"seq": seq, "move": [0, -1], "guard": false, "attack_held": false, "action": "", "aim": [0, 0]})
			seq += 1
		s.step()
	p = s.sim.hunters[id].pos
	check(s.world.area_of(p) == &"meadow" or p.y < 28.0, "running north follows the path out of camp (%s, %s)" % [str(p), s.world.area_of(p)])
	var c = Session.new({"seed": 3})
	check(c.world.id == &"clearing" and c.sim.camp == Vector2(0, 8) and c.sim.monster.pos == Vector2.ZERO,
		"without a world id the authority is the original clearing with its original start points")


func real_scene() -> void:
	root.size = Vector2i(1280, 720)
	var controls: Node = root.get_node(^"Controls")
	var main: Node = load("res://client/main.tscn").instantiate()
	main.world_id = "emerald_forest"
	main.seed_value = 5
	root.add_child(main)
	await physics_frame
	main.controller.sim.monster.paused = true
	var w = main.world
	var view: Node = main.get_node(^"World")
	check(view.tree_count > 150, "the forest is drawn with a deep tree line (%d trees, MultiMesh)" % view.tree_count)
	var hunter: Node3D = main.hunter
	var at := Vector2(hunter.global_position.x, hunter.global_position.z)
	check(w.area_of(at) == &"camp", "the hunter starts in camp")
	# run north for 8 s: out of camp along the path into the meadow
	controls.touch_move = Vector2(0, -1)
	for i in 480:
		await physics_frame
	at = Vector2(hunter.global_position.x, hunter.global_position.z)
	check(w.area_of(at) == &"meadow", "running north reaches the Sunlit Meadow (%s)" % str(at))
	# then far east for 6 s: the meadow's edge holds the body on the ground
	controls.touch_move = Vector2(1, 0)
	for i in 360:
		await physics_frame
	controls.touch_move = Vector2.ZERO
	at = Vector2(hunter.global_position.x, hunter.global_position.z)
	check(w.inside(at, 0.46), "the edge keeps the hunter on the ground (%s)" % str(at))
	var cam: Camera3D = main.camera
	var cam_flat := Vector2(cam.global_position.x, cam.global_position.z)
	check(w.inside(cam_flat, -w.camera_margin - 0.01), "the camera stays over the ground")
	controls.release_all()
	main.queue_free()
	await process_frame
