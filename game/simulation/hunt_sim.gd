extends RefCounted
## One hunt: a monster and its hunters, stepped together on the fixed tick. The client (and later the server) feeds
## each hunter's input every tick and gets back events to show. Same seed + same inputs = same hunt.
## Input per hunter: {pos: Vector2, facing: Vector2, actions: Array[StringName] pressed this tick, guard: bool}.

const MonsterSim := preload("res://simulation/monster_sim.gd")
const HunterCombat := preload("res://simulation/hunter_combat.gd")
const Geo := preload("res://simulation/geometry.gd")

const HUNTER_RADIUS := 0.45
const ASSIST_RANGE := 7.0 # (an attack started this close turns the hunter to face the monster: tap = assisted aim)

var tick := 0
var monster: RefCounted
var hunters := {} # id -> HunterCombat
var faints := 0
var faints_allowed: int
var result := &"" # &"", &"won", &"failed"
var camp := Vector2(0, 8)


func _init(monster_data: Dictionary, kit: Dictionary, hunter_ids: Array, seed_value: int, monster_start: Vector2) -> void:
	monster = MonsterSim.new(monster_data, seed_value, monster_start)
	faints_allowed = int(kit.faints_allowed)
	for hid in hunter_ids:
		hunters[hid] = HunterCombat.new(kit, hid)


func step(inputs: Dictionary) -> Array:
	var events: Array = []
	if result != &"":
		return events
	tick += 1
	# hunters: position, facing, actions; strikes land on the monster
	for hid in hunters:
		var h = hunters[hid]
		var inp: Dictionary = inputs.get(hid, {})
		h.pos = inp.get(&"pos", h.pos)
		h.facing = (inp.get(&"facing", h.facing) as Vector2).normalized()
		if h.is_downed():
			if tick >= h.downed_until:
				h.return_to_camp()
				events.append({type = &"back_to_camp", hunter = hid, at = camp})
			continue
		var actions: Array = inp.get(&"actions", [])
		if (actions.has(&"attack") or actions.has(&"skill_1") or actions.has(&"skill_2")) and h.state == &"idle":
			var to: Vector2 = monster.pos - h.pos
			if to.length() < ASSIST_RANGE and to.length() > 0.01:
				h.facing = to.normalized()
				events.append({type = &"face", hunter = hid, facing = h.facing})
		for e in h.step(tick, actions, bool(inp.get(&"guard", false))):
			events.append(e)
			if e.type == &"strike":
				events.append_array(monster.take_strike(e, tick))
	# the monster acts; its hits are resolved by each hunter (dodge, guard, hit)
	var bodies: Array = []
	for hid in hunters:
		var h = hunters[hid]
		bodies.append({id = hid, pos = h.pos, radius = HUNTER_RADIUS, alive = not h.is_downed()})
	for e in monster.step(tick, bodies):
		if e.type == &"monster_hits":
			var res: Dictionary = hunters[e.hunter].receive_hit(e, e.from, tick)
			events.append(res)
			if res.get(&"downed", false):
				faints += 1
				events.append({type = &"downed", hunter = e.hunter, faints = faints, faints_allowed = faints_allowed})
		else:
			events.append(e)
	for e in events:
		if e.type == &"monster_dead":
			result = &"won"
	if result == &"" and faints >= faints_allowed:
		result = &"failed"
	if result != &"":
		events.append({type = &"hunt_over", result = result, tick = tick})
	return events
