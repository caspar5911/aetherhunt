extends RefCounted
## A big monster's brain and body on the fixed tick: picks a target, walks, winds up (telegraphed), attacks, recovers;
## takes strikes on its parts, breaks them, staggers, enrages, tires, dies. Pure rules with a seeded RNG: the same
## seed and the same hunter inputs always give the same fight (the future server runs exactly this).
## States: &"idle", &"approach", &"windup", &"active", &"recover", &"staggered", &"exhausted", &"dead".

const Geo := preload("res://simulation/geometry.gd")
const Status := preload("res://content/status_rules.gd")
const World := preload("res://simulation/world_rules.gd")
const TICK := 1.0 / 60.0

var data: Dictionary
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
var arena_radius := 24.0
## While paused it stands still and does nothing (tests, and later the tutorial); it can still be hit.
var paused := false
## A hunt opens calmly: it grazes, unaware, until a hunter comes within `aware_range` or hits it.
var aware := false
var obstacles: Array = [] # [{centre: Vector2, radius: float}]
var solid_hunters: Array = [] # Grounded bodies supplied each tick by a movement authority.
var use_world_sweep := false


func _init(monster_data: Dictionary, seed_value: int, start: Vector2 = Vector2.ZERO) -> void:
	data = monster_data
	rng.seed = seed_value
	pos = start
	hp = float(data.hp)
	stagger_threshold = float(data.stagger_threshold)
	for p in data.parts:
		part_taken[p.id] = 0.0


static func ticks(seconds: float) -> int:
	return maxi(1, roundi(seconds / TICK))


func is_enraged(tick: int) -> bool:
	return tick < enraged_until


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
			return Geo.sector(Geo.to_world(pos, facing, Vector2(0, 2.0)), facing, r, deg_to_rad(float(a.half_angle_deg)))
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
	if enraged_until > 0 and tick == enraged_until:
		events.append({type = &"calmed"})
	if not aware:
		for h in hunters:
			if h.alive and (h.pos as Vector2).distance_to(pos) <= float(data.aware_range):
				_notice(tick, events)
				break
		if not aware:
			return events # (still grazing)
	var tgt = _pick_target(hunters) # (a hunter Dictionary, or null when nobody is in range)
	if regrow_at >= 0 and tick >= regrow_at and state in [&"idle",&"approach"] and not broken.is_empty():
		_begin(tick,&"regrowth",data.attacks.regrowth.windup,events)
		regrow_at = tick + int(data.regrow_ticks)
	match state:
		&"idle":
			if tick >= state_until and tgt:
				_decide(tick, tgt, events,hunters)
		&"approach":
			if tgt == null:
				state = &"idle"
			else:
				_turn_towards(tgt.pos, float(data.turn_rate) * TICK)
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
				_hit_hunters(Geo.circle(Geo.to_world(pos, facing, Vector2(0, 1.6)), 1.5), hunters, events)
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


## It notices the hunters: a roar, then a short pause before its first move (time to get ready).
func _notice(tick: int, events: Array) -> void:
	aware = true
	state = &"idle"
	state_until = tick + ticks(float(data.notice_roar))
	events.append({type = &"noticed"})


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


## Moves, staying inside the arena and out of rocks. Returns true if something stopped it.
func _move(motion: Vector2) -> bool:
	var r := float(data.body_radius)
	var next := pos + motion
	if use_world_sweep:
		# A charge ploughs through hunters. Only solid terrain ends it early.
		var blockers := obstacles if state == &"active" and attack == &"charge" else obstacles + solid_hunters
		pos = World.sweep(pos, motion, r, arena_radius, blockers)
		return not pos.is_equal_approx(next)
	var bumped := false
	var limit := arena_radius - r
	if next.length() > limit:
		next = next.normalized() * limit
		bumped = true
	for o in obstacles:
		var c: Vector2 = o.centre
		var min_d := float(o.radius) + r
		var d := next.distance_to(c)
		if d < min_d:
			next = c + (next - c).normalized() * min_d if d > 0.001 else c + Vector2(min_d, 0)
			bumped = true
	pos = next
	return bumped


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
