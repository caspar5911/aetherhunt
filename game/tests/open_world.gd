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
	monster_behaviour()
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
	# every path carries every monster from centre to centre, around any rock (rules sweep, each monster's size)
	var registry := preload("res://content/content_registry.gd")
	for species in preload("res://content/progression_content.gd").SPECIES:
		var radius := float(registry.monster(species).body_radius)
		for p in w.paths:
			var a: Vector2 = w.area(p.a).centre
			var b: Vector2 = w.area(p.b).centre
			var end: Vector2 = w.sweep(a, b - a, radius, w.obstacles)
			check(end.distance_to(b) < 1.0, "%s can walk %s → %s (ends %.1f m short)" % [species, p.a, p.b, end.distance_to(b)])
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


const MonsterSim := preload("res://simulation/monster_sim.gd")
const Bristleback := preload("res://content/bristleback.gd")


func _forest_monster(at: Vector2, seed_value: int = 4) -> RefCounted:
	var m := MonsterSim.new(Bristleback.DATA, seed_value, at)
	m.world = Worlds.make(&"emerald_forest")
	return m


func monster_behaviour() -> void:
	# roaming: unaware and alone, it wanders between areas along the paths, never into camp, never stuck
	var m = _forest_monster(Vector2(30, -18))
	var visited := {}
	var in_camp := false
	var still := 0
	var last: Vector2 = m.pos
	for t in range(1, 60 * 240):
		m.step(t, [])
		visited[m.world.nearest_area(m.pos)] = true
		in_camp = in_camp or m.world.in_camp(m.pos)
		still = still + 1 if m.pos.distance_to(last) < 0.001 and m.state == &"roam" else 0
		last = m.pos
		if still == 300:
			check(false, "a roaming monster is never stuck for 5 s (at %s)" % str(m.pos))
	check(visited.size() >= 3, "in 4 minutes it roams through several areas (%s)" % str(visited.keys()))
	check(not in_camp and not visited.has(&"camp"), "it never enters the camp")
	# weak: it routes round the forest to its nest (no straight way from the meadow), sleeps, heals a capped amount
	m = _forest_monster(Vector2(0, 10))
	m.aware = true
	var hunter := {id = 1, pos = Vector2(0, 26), radius = 0.45, alive = true}
	m.hp = m.max_hp * 0.32
	var fled := false
	for e in m.take_strike({hunter = 1, shape = {kind = &"circle", centre = m.pos + Vector2(0, 2), radius = 1.5},
			damage = m.max_hp * 0.05, stagger = 0.0}, 1):
		fled = fled or e.type == &"fleeing"
	check(fled and m.fleeing, "below 30% it flees")
	var rested_at := -1
	for t in range(2, 60 * 90):
		for e in m.step(t, [hunter]):
			if e.type == &"resting" and rested_at < 0:
				rested_at = t
		if rested_at > 0:
			break
	check(rested_at > 0 and m.pos.distance_to(m.world.nest) < 3.0,
		"it finds its way round to the nest and lies down (%.0f s, %.1f m from it)" % [rested_at / 60.0, m.pos.distance_to(m.world.nest)])
	var hp0: float = m.hp
	for t in range(rested_at + 1, rested_at + 60 * 30):
		m.step(t, [])
	check(m.hp > hp0 and m.hp - hp0 <= m.max_hp * 0.12 + 0.01, "resting heals, at most 12%% (%.0f → %.0f of %.0f)" % [hp0, m.hp, m.max_hp])
	check(m.state != &"resting", "and it wakes when the rest is over")
	m.hp = m.max_hp * 0.2
	var again := false
	for e in m.take_strike({hunter = 1, shape = {kind = &"circle", centre = m.pos + Vector2(0, 2), radius = 1.5},
			damage = 10.0, stagger = 0.0}, rested_at + 60 * 31):
		again = again or e.type == &"fleeing"
	check(not again, "it flees only once a hunt")
	# the Moss Golem (plates that regrow, a thrown boulder, root lines) roams, flees and rests the same way
	var golem_data: Dictionary = preload("res://content/content_registry.gd").monster("moss_golem")
	var g := MonsterSim.new(golem_data, 6, Vector2(-34, -14))
	g.world = Worlds.make(&"emerald_forest")
	for t in range(1, 60 * 60):
		g.step(t, [])
	check(g.pos.distance_to(Vector2(-34, -14)) > 5.0 and not g.world.in_camp(g.pos), "the Moss Golem roams too")
	g.aware = true
	g.hp = g.max_hp * 0.32
	var gt := 60 * 60
	for e in g.take_strike({hunter = 1, shape = {kind = &"circle", centre = g.pos + Vector2(0, 1.5), radius = 2.0},
			damage = g.max_hp * 0.05, stagger = 0.0}, gt):
		pass
	check(g.fleeing, "the Golem flees when weak (its plates break on the way: %s)" % str(g.broken.keys()))
	var g_rest := -1
	var g_hunter := {id = 1, pos = g.pos + Vector2(0, 6), radius = 0.45, alive = true}
	for t in range(gt + 1, gt + 60 * 120):
		for e in g.step(t, [g_hunter]):
			if e.type == &"resting" and g_rest < 0:
				g_rest = t
		if g_rest > 0:
			break
	check(g_rest > 0 and g.pos.distance_to(g.world.nest) < 3.0, "the Golem reaches its nest and rests (%s)" % str(g.pos))
	var woke := false
	for e in g.take_strike({hunter = 1, shape = {kind = &"circle", centre = g.pos + Vector2(0, 1.5), radius = 2.0},
			damage = 5.0, stagger = 0.0}, g_rest + 30):
		woke = woke or e.type == &"woke"
	check(woke and g.is_enraged(g_rest + 31), "woken by a hit, the Golem is enraged")
	for t in range(g_rest + 31, g_rest + 60 * 30):
		g.step(t, [{id = 1, pos = g.pos + Vector2(0, 3), radius = 0.45, alive = true}])
	check(g.state != &"dead" and g.hp > 0.0, "and fights on afterwards without errors (state %s)" % g.state)

	# the camp is safe: a hunter just inside it is never targeted or hit, and the monster gives up
	m = _forest_monster(Vector2(0, 28))
	m.aware = true
	var camper := {id = 1, pos = m.world.camp + Vector2(0, -m.world.camp_radius + 0.6), radius = 0.45, alive = true}
	var hits := 0
	var gave_up := false
	for t in range(1, 60 * 15):
		for e in m.step(t, [camper]):
			hits += 1 if e.type == &"monster_hits" else 0
			gave_up = gave_up or e.type == &"lost_interest"
	check(hits == 0, "a hunter standing in camp is never hit")
	check(gave_up, "the monster loses interest in a hunter who stays in camp")
	check(not m.world.in_camp(m.pos), "and it never steps into the camp")
	# ...and safe both ways: a hunter in camp cannot attack out of it (the bots found this: a careless player won
	# by hitting the monster from just inside the camp's edge)
	var HuntSim := preload("res://simulation/hunt_sim.gd")
	var hunt = HuntSim.new(Bristleback.DATA, preload("res://content/sword_and_shield.gd").DATA, [1], 3,
		m.world.camp + Vector2(0, -m.world.camp_radius - 2.6))
	hunt.monster.world = Worlds.make(&"emerald_forest")
	hunt.monster.paused = true
	var edge: Vector2 = hunt.monster.world.camp + Vector2(0, -hunt.monster.world.camp_radius + 0.5)
	var hp_before: float = hunt.monster.hp
	for t in 180:
		var acts: Array = [&"attack"] if t % 20 == 0 else []
		if t == 30:
			acts.append(&"skill_1")
		hunt.step({1: {pos = edge, facing = Vector2(0, -1), actions = acts, attack_held = true}})
	check(hunt.monster.hp == hp_before, "a hunter standing in camp cannot attack the monster from it")
	var outside: Vector2 = edge + Vector2(0, -1.0)
	for t in 120:
		hunt.step({1: {pos = outside, facing = Vector2(0, -1), attack_held = true}})
	check(hunt.monster.hp < hp_before, "one step out of camp, the same attacks land")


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
	var rendered_ground: MeshInstance3D
	for child in main.get_node("World").get_children():
		if child is MeshInstance3D and child.mesh is PlaneMesh:rendered_ground=child;break
	var render_box: AABB=rendered_ground.global_transform*rendered_ground.get_aabb()
	var render_rect := Rect2(Vector2(render_box.position.x,render_box.position.z),Vector2(render_box.size.x,render_box.size.z))
	check(render_rect.has_point(cam_flat), "the camera stays over the rendered ground")
	check(absf(cam.rotation.y)<.00001 and absf(cam.rotation.x+deg_to_rad(cam.pitch_degrees))<.00001, "the forest edge preserves fixed camera input orientation")
	controls.release_all()
	main.queue_free()
	await process_frame
