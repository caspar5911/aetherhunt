extends RefCounted
## A big monster's brain and body on the fixed tick: picks a target, walks, winds up (telegraphed), attacks, recovers;
## takes strikes on its parts, breaks them, staggers, enrages, tires, dies. Pure rules with a seeded RNG: the same
## seed and the same hunter inputs always give the same fight (the future server runs exactly this).
## States: &"idle", &"approach", &"windup", &"active", &"recover", &"staggered", &"exhausted", &"dead".

const Geo := preload("res://simulation/geometry.gd")
const Status := preload("res://content/status_rules.gd")
const ClearingWorld := preload("res://simulation/world_clearing.gd")
const TICK := 1.0 / 60.0

var data: Dictionary
var entity_id := 0 # Stable within a field; a single boss retains ID0.
var rng := RandomNumberGenerator.new()
var pos := Vector2.ZERO
var facing := Vector2(0, 1)
var hp: float
var part_taken := {}
var broken := {}
var stagger_acc := 0.0
var stagger_threshold: float
var rage_acc := 0.0
var enraged_until := -1
var state := &"idle"
var state_until := 0
var attack := &""
var attack_data: Dictionary = {}
var charges_left := 0
var approach_since := 0
var regrow_at := -1
var rewarded_parts := {}
var status_meters := {}
var status_counts := {}
var status_until := {}
var burned_part := &""
var marked_target := Vector2.ZERO
var target := -1
var _hit_ids := {}
## The hunting ground (walls, scenery). Default: the original 24 m clearing with no rocks.
var world: RefCounted = ClearingWorld.new(24.0, [])
## While paused it stands still and does nothing (tests, and later the tutorial); it can still be hit.
var paused := false
## A hunt opens calmly: it grazes, unaware, until a hunter comes within `aware_range` or hits it.
var aware := false
## The world's scenery blockers ([{centre: Vector2, radius: float}]), kept as a shortcut for callers.
var obstacles: Array:
	get:
		return world.obstacles
	set(value):
		world.obstacles = value
var solid_hunters: Array = [] # Grounded bodies supplied each tick by a movement authority.
var use_world_sweep := false
var max_hp: float # (full health, after party scaling: for fleeing and the nest's healing cap)

# Open hunting grounds only (world.open): roaming, losing interest, fleeing to the nest and resting there.
var roam_to := Vector2.ZERO
var lost_since := -1 # (tick it last had no hunter in range while aware)
var fled := false # (it has fled once this hunt: it flees only once)
var met_hunters := false # (it has noticed hunters before this hunt: later notices are quick)
var fleeing := false # (heading to its nest: an older rule, no longer started; see last_stand)
var last_stand := false # (weak in the open: enraged to the end instead of fleeing)
var rest_until := -1
var heal_left := 0.0 # (what the nest may still heal this hunt)
var _last_pos := Vector2.ZERO
var _still_ticks := 0
const ROAM_SPEED := 0.55 # (of walk speed: an unhurried graze-and-wander)
const FLEE_SPEED := 1.8 # (of walk speed: it outruns a hunter on the way home, so fleeing is not free damage)


func _init(monster_data: Dictionary, seed_value: int, start: Vector2 = Vector2.ZERO) -> void:
	data = monster_data
	rng.seed = seed_value
	pos = start
	hp = float(data.hp)
	max_hp = hp
	stagger_threshold = float(data.stagger_threshold)
	for p in data.parts:
		part_taken[p.id] = 0.0


static func ticks(seconds: float) -> int:
	return maxi(1, roundi(seconds / TICK))


func is_enraged(tick: int) -> bool:
	return last_stand or tick < enraged_until


func _speed(tick: int) -> float:
	return (float(data.rage_speed) if is_enraged(tick) else 1.0) * (0.8 if status_meters.get("chill",0) > 0 else 1.0)


## Where a part is in the world now.
func part_centre(part: Dictionary) -> Vector2:
	return Geo.to_world(pos, facing, part.local)


## How far a point is from the monster's nearest part (its edge; negative = inside). Used for "within reach".
func reach_gap(p: Vector2) -> float:
	var best := INF
	for part in data.parts:
		best = minf(best, p.distance_to(part_centre(part)) - float(part.radius))
	return best


## The shape of the current (or a given) attack, from the monster's pose now.
func attack_shape(name: StringName = attack) -> Dictionary:
	var a: Dictionary = data.attacks[name]
	match a.shape:
		&"lane", &"ray":
			var length := float(a.speed) * float(a.active)
			if attack_data.get("cross",false):
				var arms := []
				for i in 4:
					arms.append(Geo.lane(pos,facing.rotated(i*PI/2),length,float(a.half_width)))
				return {kind=&"cross",centre=pos,arms=arms}
			return Geo.lane(pos, facing, length, float(a.half_width))
		&"sector":
			var r := float(a.radius_broken) if broken.has(&"tusks") else float(a.radius)
			return Geo.sector(Geo.to_world(pos, facing, Vector2(0, 2.0*float(data.get("geometry_scale",1.0)))), facing, r, deg_to_rad(float(a.half_angle_deg)))
		&"target_circle":
			return Geo.circle(marked_target,float(a.radius))
		&"circle", &"regrow":
			return Geo.circle(pos, float(a.radius))
	return {}


## One tick. `hunters`: [{id, pos: Vector2, radius: float, alive: bool}]. Returns events.
func step(tick: int, hunters: Array) -> Array:
	var events: Array = []
	if state == &"dead":
		return events
	if tick < int(status_until.get("burn",0)) and tick % 60 == 0:
		hp = maxf(0,hp - 12)
		events.append({type=&"burn_tick",damage=12})
		if hp == 0:
			state = &"dead"
			events.append({type=&"monster_dead"})
			return events
	if paused:
		return events
	if not last_stand and enraged_until > 0 and tick == enraged_until:
		events.append({type = &"calmed"})
	if world.open:
		hunters = _outside_camp(hunters)
		if state == &"resting" or (fleeing and state in [&"idle", &"approach", &"flee", &"roam"]):
			_go_home(tick, events)
			return events
	if not aware:
		for h in hunters:
			if h.alive and (h.pos as Vector2).distance_to(pos) <= float(data.aware_range):
				_notice(tick, events)
				break
		if not aware:
			if world.open:
				_roam(tick, events)
			return events # (still grazing)
	var tgt = _pick_target(hunters) # (a hunter Dictionary, or null when nobody is in range)
	if regrow_at >= 0 and tick >= regrow_at and state in [&"idle",&"approach"] and not broken.is_empty():
		_begin(tick,&"regrowth",data.attacks.regrowth.windup,events)
		regrow_at = tick + int(data.regrow_ticks)
	if world.open and _lose_interest(tick, tgt, events):
		return events
	match state:
		&"idle":
			if tick >= state_until and tgt:
				_decide(tick, tgt, events,hunters)
		&"approach":
			if tgt == null:
				state = &"idle"
			else:
				# (in the open forest it follows the paths instead of pressing into the trees)
				var head: Vector2 = world.next_waypoint(pos, tgt.pos, float(data.body_radius)) if world.open else tgt.pos
				_turn_towards(head, float(data.turn_rate) * TICK)
				_move(facing * float(data.walk_speed) * _speed(tick) * TICK)
				_decide(tick, tgt, events,hunters)
		&"windup":
			if tgt and attack_data.shape in [&"lane",&"sector"]:
				# (it aims during the wind-up; the charge's direction locks when the wind-up ends)
				_turn_towards(tgt.pos, float(data.turn_rate) * 1.3 * TICK)
			if tick >= state_until:
				state = &"active"
				state_until = tick + ticks(float(attack_data.active))
				_hit_ids.clear()
				events.append({type = &"attack_active", attack = attack, shape = attack_shape(), facing = facing})
				if attack_data.shape == &"regrow":
					for plate in data.plates:
						broken.erase(plate)
						part_taken[plate] = 0.0
					regrow_at = -1
					events.append({type=&"plates_regrown"})
				elif attack != &"charge":
					_hit_hunters(attack_shape(), hunters, events)
		&"active":
			if attack == &"charge":
				var bumped := _move(facing * float(attack_data.speed) * TICK)
				var size_scale:=float(data.get("geometry_scale",1.0))
				_hit_hunters(Geo.circle(Geo.to_world(pos, facing, Vector2(0, 1.6*size_scale)), 1.5*size_scale), hunters, events)
				if bumped:
					state_until = tick # (it ran into a rock or the edge: the charge ends there)
			if tick >= state_until:
				state = &"recover"
				state_until = tick + ticks(float(attack_data.recovery) / _speed(tick))
		&"recover":
			if tick >= state_until:
				if charges_left > 0:
					charges_left -= 1
					_begin(tick, &"charge", float(data.rage_triple_charge.windup_between), events)
				elif attack_data.get(&"triple", false):
					attack_data.erase(&"triple")
					state = &"exhausted"
					state_until = tick + ticks(float(data.exhausted_time))
					events.append({type = &"exhausted"})
				else:
					_rest(tick)
		&"staggered", &"exhausted":
			if tick >= state_until:
				events.append({type = &"recovered"})
				_rest(tick)
	return events


## Hunters standing in the safe camp cannot be targeted or hit (copies marked not alive for this tick).
func _outside_camp(hunters: Array) -> Array:
	var out: Array = []
	for h in hunters:
		if h.alive and world.in_camp(h.pos):
			var c: Dictionary = h.duplicate()
			c.alive = false
			out.append(c)
		else:
			out.append(h)
	return out


## Unaware in the open: graze a while, then wander to another area (never the camp), and graze there.
func _roam(tick: int, events: Array) -> void:
	if state != &"roam":
		if tick < state_until:
			return
		var choices: Array = []
		for a in world.areas:
			if a.id != world.camp_area and pos.distance_to(a.centre) > float(a.radius) * 0.5:
				choices.append(a)
		if choices.is_empty():
			return
		var a: Dictionary = choices[rng.randi_range(0, choices.size() - 1)]
		var selected := false
		for attempt in range(16):
			var candidate: Vector2=(a.centre as Vector2)+Vector2.from_angle(rng.randf()*TAU)*float(a.radius)*.4
			if not world.inside(candidate,float(data.body_radius)):continue
			var blocked := false
			for obstacle in obstacles:
				if candidate.distance_to(obstacle.centre)<float(data.body_radius)+float(obstacle.radius):blocked=true;break
			if blocked:continue
			roam_to=candidate
			selected=true
			break
		if not selected:
			_graze(tick)
			return
		state = &"roam"
		_still_ticks = 0
		events.append({type = &"roaming", to = roam_to})
		return
	if _walk_to(roam_to, ROAM_SPEED, tick) or _still_ticks > 120:
		_graze(tick)


func _graze(tick: int) -> void:
	state = &"idle"
	attack = &""
	state_until = tick + ticks(rng.randf_range(6.0, 12.0))


## Walks along the forest's paths towards a point. Returns true on arrival.
func _walk_to(goal: Vector2, speed: float, tick: int) -> bool:
	var r := float(data.body_radius)
	_turn_towards(world.next_waypoint(pos, goal, r), float(data.turn_rate) * TICK * 1.5)
	_move(facing * float(data.walk_speed) * speed * _speed(tick) * TICK)
	_still_ticks = _still_ticks + 1 if pos.distance_to(_last_pos) < 0.005 else 0
	_last_pos = pos
	return pos.distance_to(goal) < 2.5


## Aware but nobody in range for a while (they ran off, or are all in camp): it calms down and goes back to roaming.
func _lose_interest(tick: int, tgt, events: Array) -> bool:
	if tgt != null or state not in [&"idle", &"approach"]:
		lost_since = -1
		return false
	if lost_since < 0:
		lost_since = tick
	if tick - lost_since < ticks(float(data.get(&"lose_interest", 6.0))):
		return false
	aware = false
	lost_since = -1
	_graze(tick)
	state_until = tick + ticks(2.0)
	events.append({type = &"lost_interest"})
	return true


## Weak: it limps to its nest (ignoring hunters, who can chase and hit it), then sleeps there, healing a capped
## amount once per hunt. A hit, or the rest running out, wakes it.
func _go_home(tick: int, events: Array) -> void:
	if state == &"resting":
		if heal_left > 0.0 and tick % 60 == 0:
			var h := minf(heal_left, max_hp * 0.01)
			hp = minf(max_hp, hp + h)
			heal_left -= h
		if tick >= rest_until:
			state = &"idle"
			aware = false
			_graze(tick)
			events.append({type = &"woke"})
		return
	if state not in [&"idle", &"approach", &"flee", &"roam"]:
		return # (finishing an attack, staggered or exhausted first)
	state = &"flee"
	if _walk_to(world.nest, FLEE_SPEED, tick):
		fleeing = false
		state = &"resting"
		rest_until = tick + ticks(float(data.get(&"rest_time", 25.0)))
		events.append({type = &"resting"})


## It notices the hunters: a roar, then a short pause before its first move (time to get ready).
## Only the first sighting gets the full roar; a monster that has already met the hunters this hunt (in the open
## forest it can lose interest and be found again) reacts in half a second, so walking back after a faint does not
## buy free hits.
func _notice(tick: int, events: Array) -> void:
	var pause := float(data.notice_roar) if not met_hunters else 0.5
	met_hunters = true
	aware = true
	state = &"idle"
	state_until = tick + ticks(pause)
	events.append({type = &"noticed", first = pause > 0.5})


func _rest(tick: int) -> void:
	state = &"idle"
	attack = &""
	var r: Array = data.between_attacks
	state_until = tick + ticks(rng.randf_range(float(r[0]), float(r[1])))


func _pick_target(hunters: Array):
	var best = null
	var best_d := float(data.notice_range)
	for h in hunters:
		if not h.alive:
			continue
		var d: float = (h.pos as Vector2).distance_to(pos)
		if d < best_d or (h.id == target and d < float(data.notice_range)):
			best = h
			best_d = d
			if h.id == target:
				break # (keeps its target while it stays in range: no ping-pong between hunters)
	target = best.id if best else -1
	return best


func _decide(tick: int, tgt: Dictionary, events: Array,hunters: Array) -> void:
	var to: Vector2 = tgt.pos - pos
	var dist := to.length()
	var front := facing.angle_to(to) if dist > 0.01 else 0.0
	var farthest: Vector2 = tgt.pos
	for hunter in hunters:
		if hunter.alive and pos.distance_squared_to(hunter.pos) > pos.distance_squared_to(farthest):
			farthest = hunter.pos
	var options: Array = [] # [name, weight]
	for name in data.attacks:
		var a: Dictionary = data.attacks[name]
		var range_to_target := pos.distance_to(farthest) if a.get("target") == &"farthest" else dist
		if a.shape == &"regrow" or range_to_target < float(a.range_min) or range_to_target > float(a.range_max):
			continue
		if a.get(&"front_only", false) and absf(front) > deg_to_rad(60.0):
			continue
		options.append([name, float(a.weight)])
	if data.has("rage_triple_charge") and is_enraged(tick) and dist >= float(data.attacks.charge.range_min) and dist <= float(data.attacks.charge.range_max):
		options.append([&"triple_charge", float(data.rage_triple_charge.weight)])
	# (far away it walks closer for a while before deciding to charge)
	if data.attacks.has("charge") and state == &"approach" and dist >= float(data.attacks.charge.range_min) and tick - approach_since < ticks(1.2):
		options = options.filter(func(o): return o[0] != &"charge" and o[0] != &"triple_charge")
	if options.is_empty():
		if state != &"approach":
			state = &"approach"
			approach_since = tick
		return
	var total := 0.0
	for o in options:
		total += o[1]
	var roll := rng.randf() * total
	var pick: StringName = options[-1][0]
	for o in options:
		roll -= o[1]
		if roll <= 0.0:
			pick = o[0]
			break
	if pick == &"triple_charge":
		charges_left = int(data.rage_triple_charge.charges) - 1
		_begin(tick, &"charge", float(data.attacks.charge.windup), events)
		attack_data[&"triple"] = true
	else:
		charges_left = 0
		marked_target = farthest if data.attacks[pick].get("target") == &"farthest" else tgt.pos
		_begin(tick, pick, float(data.attacks[pick].windup), events)


func _begin(tick: int, name: StringName, windup: float, events: Array) -> void:
	var keep_triple: bool = attack_data.get(&"triple", false) and name == &"charge"
	attack = name
	attack_data = (data.attacks[name] as Dictionary).duplicate()
	attack_data["cross"] = is_enraged(tick) and attack_data.get("rage_cross",false)
	if keep_triple:
		attack_data[&"triple"] = true
	state = &"windup"
	var w := ticks(windup / _speed(tick))
	state_until = tick + w
	events.append({type = &"telegraph", attack = name, ticks = w, shape = attack_shape(), enraged = is_enraged(tick)})


func _hit_hunters(shape: Dictionary, hunters: Array, events: Array) -> void:
	for h in hunters:
		if not h.alive or _hit_ids.has(h.id):
			continue
		if Geo.touches(shape, h.pos, float(h.radius)):
			_hit_ids[h.id] = true
			events.append({type = &"monster_hits", hunter = h.id, attack = attack,
				damage = float(attack_data.damage), knockback = float(attack_data.knockback), from = pos})


func _turn_towards(at: Vector2, max_turn: float) -> void:
	var to := at - pos
	if to.length() < 0.01:
		return
	var delta := facing.angle_to(to)
	facing = facing.rotated(clampf(delta, -max_turn, max_turn)).normalized()


## Scenery it cannot pass: rocks, and in the open forest the camp (a monster never enters the safe camp).
func _terrain() -> Array:
	if world.open:
		return obstacles + [{"centre": world.camp, "radius": world.camp_radius + 1.0}]
	return obstacles


## Moves, staying inside the world and out of rocks. Returns true if something stopped it.
func _move(motion: Vector2) -> bool:
	var r := float(data.body_radius)
	var next := pos + motion
	if use_world_sweep:
		# A charge ploughs through hunters. Only solid terrain ends it early.
		var blockers := _terrain() if state == &"active" and attack == &"charge" else _terrain() + solid_hunters
		pos = world.sweep(pos, motion, r, blockers)
		return not pos.is_equal_approx(next)
	var moved: Array = world.push_out(next, r, _terrain())
	pos = moved[0]
	return moved[1]


## A hunter's strike reaches the monster. It lands on one part: the closest overlapping one to where the strike came
## from. Returns events (part hit, break, stagger, rage, death); none if it missed.
func take_strike(strike: Dictionary, tick: int) -> Array:
	var events: Array = []
	if state == &"dead":
		return events
	var shape: Dictionary = strike.shape
	var origin := Geo.origin_of(shape)
	var hit_part: Dictionary = {}
	var best := INF
	for p in data.parts:
		if not part_available(p.id) or (strike.has("only_part") and strike.only_part != p.id):
			continue
		var c := part_centre(p)
		if Geo.touches(shape, c, float(p.radius)):
			var d := origin.distance_to(c)
			if d < best:
				best = d
				hit_part = p
	if hit_part.is_empty():
		events.append({type = &"miss", hunter = strike.hunter})
		return events
	if state == &"resting":
		# (woken in its nest it wakes furious: the sleeping blow is a reward, not a free finish)
		state = &"idle"
		rest_until = -1
		events.append({type = &"woke"})
		if not is_enraged(tick):
			enraged_until = tick + ticks(float(data.rage_time))
			events.append({type = &"enraged"})
	if not aware:
		_notice(tick, events) # (hitting a grazing monster wakes it)
	var dmg := float(strike.damage) * float(hit_part.mult)
	if hit_part.id == burned_part and tick < int(status_until.get("burn",0)):
		dmg *= 1.15
	hp -= dmg
	part_taken[hit_part.id] += dmg * (1.25 if tick < int(status_until.get("stun",0)) else 1.0)
	events.append({type = &"part_hit", hunter = strike.hunter, part = hit_part.id, damage = dmg, at = part_centre(hit_part),
		weak = float(hit_part.mult) > 1.0})
	if float(hit_part.break_damage) > 0.0 and not broken.has(hit_part.id) and part_taken[hit_part.id] >= float(hit_part.break_damage):
		broken[hit_part.id] = true
		regrow_at = tick + int(data.regrow_ticks) if data.has("regrow_ticks") and regrow_at < 0 else regrow_at
		events.append({type = &"part_broken", first_break = not rewarded_parts.has(hit_part.id), part = hit_part.id, at = part_centre(hit_part)})
	if broken.has(hit_part.id):
		rewarded_parts[hit_part.id] = true
	if hp <= 0.0:
		hp = 0.0
		state = &"dead"
		events.append({type = &"monster_dead"})
		return events
	if world.open and not fled and hp <= max_hp * float(data.get(&"flee_at", 0.3)):
		# Last stand (owner: the fight is the fun; no flee-to-nest chase and heal): weak, it does not run home but
		# rages, faster, until the end of the hunt. Once per hunt. (_go_home remains for saves of an older rule.)
		fled = true
		last_stand = true
		enraged_until = -1 # The last-stand flag owns this duration; normal rage keeps its deadline.
		rage_acc = 0.0
		events.append({type = &"last_stand"})
	if not is_enraged(tick):
		rage_acc += dmg
		if rage_acc >= float(data.rage_threshold):
			rage_acc = 0.0
			enraged_until = tick + ticks(float(data.rage_time))
			events.append({type = &"enraged"})
	var effect: Dictionary = strike.get("definition",{})
	if effect.has("status") and (effect.status != &"stun" or hit_part.id == &"head"):
		build_status(effect.status,float(effect.buildup),tick,events,hit_part.id)
	var interrupts: bool = (strike.get(&"interrupt", false) and hit_part.id == &"head") or strike.get(&"interrupt_any", false)
	if interrupts and state == &"windup":
		state = &"recover"
		state_until = tick + ticks(1.0)
		charges_left = 0
		events.append({type = &"interrupted", attack = attack})
	if state != &"staggered":
		stagger_acc += float(strike.stagger)
		if stagger_acc >= stagger_threshold:
			stagger_acc = 0.0
			stagger_threshold *= 1.25
			state = &"staggered"
			state_until = tick + ticks(float(data.stagger_time))
			charges_left = 0
			attack_data.erase(&"triple")
			events.append({type = &"staggered"})
			build_status(&"topple",35,tick,events,hit_part.id)
	return events

func part_available(part: StringName) -> bool:
	if not data.has("core"):
		return true
	if part != data.core:
		return not broken.has(part)
	for plate in data.plates:
		if not broken.has(plate):
			return false
	return true

func build_status(kind: StringName, amount: float, tick: int, events: Array, part: StringName) -> void:
	if tick < int(status_until.get(kind,0)):
		return
	var rule: Dictionary = Status.DATA[kind]
	var threshold := float(rule.threshold) * pow(float(rule.resistance),int(status_counts.get(kind,0)))
	status_meters[kind] = float(status_meters.get(kind,0)) + amount
	if status_meters[kind] < threshold:
		return
	status_meters[kind] = 0.0
	status_counts[kind] = int(status_counts.get(kind,0)) + 1
	var duration := int(rule.duration)
	status_until[kind] = tick + duration
	if not rule.control:
		burned_part = part
	else:
		state_until = maxi(state_until if state == &"staggered" else tick,tick + duration)
		state = &"staggered"
		charges_left = 0
	events.append({type=&"status_triggered",status=kind,until=tick+duration})
