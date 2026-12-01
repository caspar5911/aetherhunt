extends RefCounted
## One hunt: a monster and its hunters, stepped together on the fixed tick. The client (and later the server) feeds
## each hunter's input every tick and gets back events to show. Same seed + same inputs = same hunt.
## Input per hunter: {pos: Vector2, facing: Vector2, actions: Array, guard: bool, attack_held: bool}.
## Each action is a StringName (&"attack", &"skill_1", &"skill_2", &"dodge") or {action, aim}: aim is a world direction
## (Vector2) for a skill dragged to aim, or absent/zero for a tap (assisted: it turns to the monster if close).
## attack_held: the attack button is held: when the hunter is free and the monster within reach, the next swing starts.

const MonsterSim := preload("res://simulation/monster_sim.gd")
const HunterCombat := preload("res://simulation/hunter_combat.gd")
const Geo := preload("res://simulation/geometry.gd")

const HUNTER_RADIUS := 0.45
const ASSIST_RANGE := 8.0 # (a tapped attack or skill this close turns the hunter to face the monster: assisted aim)
const REACH := 1.7 # (within this of the monster's nearest part, a basic swing connects: "in reach")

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
	# Sample every body before resolving actions, so ally shielding uses this tick's positions regardless of ID order.
	for hid in hunters:
		var inp: Dictionary = inputs.get(hid, {})
		hunters[hid].pos = inp.get(&"pos", hunters[hid].pos)
		hunters[hid].facing = (inp.get(&"facing", hunters[hid].facing) as Vector2).normalized()
	# hunters: position, facing, actions; strikes land on the monster
	for hid in hunters:
		var h = hunters[hid]
		var inp: Dictionary = inputs.get(hid, {})
		if h.is_downed():
			if tick >= h.downed_until:
				h.return_to_camp()
				events.append({type = &"back_to_camp", hunter = hid, at = camp})
			continue
		var actions: Array[StringName] = []
		var aim := Vector2.ZERO
		var ultimate_aim := Vector2.ZERO
		var has_ultimate_aim := false
		for a in inp.get(&"actions", []):
			if a is Dictionary:
				actions.append(StringName(a.action))
				if a.action == &"ultimate" and a.get(&"aim") is Vector2:
					ultimate_aim = (a.aim as Vector2).limit_length(1.0)
					has_ultimate_aim = true # An explicit zero means land in place; a plain action is assisted.
				if a.get(&"aim") is Vector2 and (a.aim as Vector2).length() > 0.01:
					aim = (a.aim as Vector2).normalized()
			else:
				actions.append(StringName(a))
		if bool(inp.get(&"attack_held", false)) and h.state == &"idle" and not actions.has(&"attack") \
				and in_reach(h.pos):
			actions.append(&"attack")
		if actions.has(&"ultimate"):
			var leap := float(h.kit.ultimate.leap_max)
			if has_ultimate_aim:
				h.ult_target = h.pos + ultimate_aim * leap
			else:
				# (tap: land just short of the monster's body, within the leap range)
				var to: Vector2 = monster.pos - h.pos
				h.ult_target = h.pos + to.normalized() * clampf(to.length() - float(monster.data.body_radius), 0.0, leap) \
					if to.length() > 0.01 else h.pos
		if (actions.has(&"attack") or actions.has(&"skill_1") or actions.has(&"skill_2") or actions.has(&"ultimate")) \
				and (h.state == &"idle" or (actions.has(&"ultimate") and h.can_ultimate())):
			var to: Vector2 = monster.pos - h.pos
			if actions.has(&"ultimate"):
				if h.aether_ready() and h.ult_target.distance_to(h.pos) > 0.01:
					h.facing = (h.ult_target - h.pos).normalized() # (it leaps the way it faces)
					events.append({type = &"face", hunter = hid, facing = h.facing})
			elif aim != Vector2.ZERO:
				h.facing = aim
				events.append({type = &"face", hunter = hid, facing = h.facing})
			elif to.length() < ASSIST_RANGE and to.length() > 0.01:
				h.facing = to.normalized()
				events.append({type = &"face", hunter = hid, facing = h.facing})
		for e in h.step(tick, actions, bool(inp.get(&"guard", false))):
			events.append(e)
			if e.type == &"strike":
				if e.move == &"bulwark_slam":
					for ally in hunters.values():
						if not ally.is_downed() and Geo.touches(e.shape, ally.pos, 0.0):
							ally.shield_hp = float(h.kit.ultimate.shield)
							ally.shield_until = tick + HunterCombat.ticks(float(h.kit.ultimate.shield_time))
							events.append({type = &"shielded", hunter = ally.id, amount = ally.shield_hp})
				for r in monster.take_strike(e, tick):
					events.append(r)
					if e.move == &"bulwark_slam":
						continue # The ultimate never charges itself, even when it breaks a part.
					if r.type == &"part_hit":
						h.gain_aether(float(r.damage) * float(h.kit.ultimate.per_damage))
					elif r.type == &"part_broken":
						h.gain_aether(float(h.kit.ultimate.per_break))
	# the monster acts; its hits are resolved by each hunter (dodge, guard, hit)
	var bodies: Array = []
	for hid in hunters:
		var h = hunters[hid]
		bodies.append({id = hid, pos = h.pos, radius = HUNTER_RADIUS, alive = not h.is_downed()})
	for e in monster.step(tick, bodies):
		if e.type == &"monster_hits":
			var res: Dictionary = hunters[e.hunter].receive_hit(e, e.from, tick)
			events.append(res)
			if res.type == &"perfect_dodge" or res.type == &"perfect_guard":
				hunters[e.hunter].gain_aether(float(hunters[e.hunter].kit.ultimate.per_perfect))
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


## Is a hunter standing here close enough for a basic swing to connect?
func in_reach(p: Vector2) -> bool:
	return monster.state != &"dead" and monster.reach_gap(p) <= REACH
