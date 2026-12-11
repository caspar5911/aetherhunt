extends Node3D
## Other monsters roaming the open forest while you hunt: the forest feels alive, and the next fight is in sight.
## Each roamer is a monster simulation of its own, stepped with no hunters (so it only grazes and wanders) and shown by
## the normal monster view. Roamers are never the hunt's target: they cannot be hit, so while a fight is on they keep
## away from the hunter, and their bodies are not solid. After a win the debrief's NEXT sends the hunter after the
## nearest one: a new hunt (its own saved record) starts with that monster where it stands, still unaware, so the
## hunter walks up to it. Only species the profile has unlocked roam (duplicates allowed: a new hunter sees Bristlebacks).

const MonsterSim := preload("res://simulation/monster_sim.gd")
const MonsterView := preload("res://client/monster/bristleback_view.gd")
const Registry := preload("res://content/content_registry.gd")
const Content := preload("res://content/progression_content.gd")

const COUNT := 2
const KEEP_AWAY := 16.0 # (metres: during a fight a roamer this close turns and wanders off to a far area)
const SPAWN_AREAS := [&"grove", &"hollow", &"nest", &"meadow"] # (never the camp)

var world: RefCounted
var tier := ""
var hunter: Node3D
var fight_on := true # (main clears this once the hunt's monster is down)
var roamers: Array = [] # [{species, sim, view}]
var _tick := 0
var _rng := RandomNumberGenerator.new()


## The species a profile may meet roaming (the same gates as the hunt-preparation screen).
static func unlocked(profile: Dictionary) -> Array:
	var out: Array = []
	for species in Content.SPECIES:
		if int(profile.get("wins", 0)) >= int(Content.RANK_GATES.get(species, 0)):
			out.append(species)
	return out


## Fresh roamers for a forest visit, placed in areas away from `avoid` points (the hunter and the hunt's monster).
static func generate(the_world: RefCounted, profile: Dictionary, avoid: Array, count: int, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool := unlocked(profile)
	var out: Array = []
	var areas: Array = SPAWN_AREAS.duplicate()
	for i in count:
		# Choose the body before its position: bounds alone don't account for rocks or landmark footprints.
		var choices: Array = pool.filter(func(s): return not out.any(func(r): return r.species == s))
		if choices.is_empty():
			choices = pool
		var species: String = choices[rng.randi_range(0, choices.size() - 1)]
		var radius: float = Registry.monster(species).body_radius
		var best := Vector2.INF
		var best_score := -1.0
		for area_id in areas:
			var a: Dictionary = the_world.area(area_id)
			if a.is_empty():
				continue
			for attempt in 8:
				var p: Vector2 = (a.centre as Vector2) + Vector2.from_angle(rng.randf() * TAU) * float(a.radius) * 0.45
				if not the_world.inside(p, radius):
					continue
				if the_world.obstacles.any(func(o): return p.distance_to(o.centre) < radius + float(o.radius) + 0.05):
					continue
				var score := INF
				for q in avoid:
					score = minf(score, p.distance_to(q))
				if score > best_score:
					best_score = score
					best = p
		if best == Vector2.INF:
			continue
		avoid = avoid + [best]
		out.append({species = species, pos = best})
	return out


func setup(the_world: RefCounted, the_tier: String, entries: Array, the_hunter: Node3D, seed_value: int) -> void:
	world = the_world
	tier = the_tier
	hunter = the_hunter
	_rng.seed = seed_value
	for i in entries.size():
		_add(entries[i].species, entries[i].pos, seed_value + 101 * (i + 1))


func _add(species: String, at: Vector2, seed_value: int) -> void:
	var data: Dictionary = Registry.monster(species, tier)
	if data.is_empty():
		data = Registry.monster(species)
	if data.is_empty():
		return
	var sim := MonsterSim.new(data, seed_value, at)
	sim.world = world
	var view := MonsterView.new()
	view.definition = data
	view.name = "Roamer%d" % roamers.size()
	view.position = Vector3(at.x, 0.0, at.y)
	view.sim = sim
	add_child(view)
	# (not solid, not a target, no shadow: scenery that moves, until it becomes the hunt)
	view.collision_layer = 0
	view.collision_mask = 0
	view.remove_from_group(&"lockable")
	for mesh in view.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (a tag, so a roamer is never mistaken for the hunt's target: "roaming" during a fight, "next" after it)
	var tag := Label3D.new()
	tag.name = "RoamerTag"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.fixed_size = true
	tag.pixel_size = 0.0011
	tag.font_size = 26
	tag.outline_size = 10
	tag.outline_modulate = Color(0.04, 0.06, 0.08, 0.9)
	tag.position = Vector3(0, 4.2 if float(data.get("hover", 0.0)) > 0.0 else 3.4, 0)
	view.add_child(tag)
	roamers.append({species = species, sim = sim, view = view, tag = tag})


## Where everyone is now: what the next hunt carries over ({species, pos}).
func entries(except: Dictionary = {}) -> Array:
	var out: Array = []
	for r in roamers:
		if r != except:
			out.append({species = r.species, pos = r.sim.pos})
	return out


## The roamer nearest to a point ({} when none).
func nearest(p: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for r in roamers:
		var d: float = (r.sim.pos as Vector2).distance_to(p)
		if d < best_d:
			best = r
			best_d = d
	return best


func display_name(r: Dictionary) -> String:
	return String(r.view.definition.get("name", String(r.species).capitalize()))


func _physics_process(_delta: float) -> void:
	_tick += 1
	var me := Vector2.INF
	if is_instance_valid(hunter):
		me = Vector2(hunter.global_position.x, hunter.global_position.z)
	for r in roamers:
		var sim: RefCounted = r.sim
		sim.step(_tick, [])
		if fight_on and me != Vector2.INF and _tick % 20 == 0 and (sim.pos as Vector2).distance_to(me) < KEEP_AWAY:
			_wander_off(sim, me)


## Send a roamer to the area farthest from the hunter (it walks there along the paths).
func _wander_off(sim: RefCounted, me: Vector2) -> void:
	var best := {}
	var best_d := -1.0
	for a in world.areas:
		if a.id == world.camp_area:
			continue
		var d: float = (a.centre as Vector2).distance_to(me)
		if d > best_d:
			best = a
			best_d = d
	if best.is_empty() or (sim.roam_to as Vector2).distance_to(best.centre) < 1.0 and sim.state == &"roam":
		return
	sim.roam_to = best.centre
	sim.state = &"roam"


func _process(delta: float) -> void:
	var me := Vector2.INF
	if is_instance_valid(hunter):
		me = Vector2(hunter.global_position.x, hunter.global_position.z)
	for r in roamers:
		r.view.sync(_tick, delta)
		var tag: Label3D = r.tag
		tag.visible = me != Vector2.INF and (r.sim.pos as Vector2).distance_to(me) < 30.0
		tag.text = ("%s · roaming" if fight_on else "%s · next hunt") % display_name(r)
		tag.modulate = Color("c9d6da") if fight_on else Color("f3d79e")
