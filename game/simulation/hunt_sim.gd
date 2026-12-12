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

## Auto-approach must fit every melee link, including the shortest finisher.
## Projectile kits keep their authored reach; a small melee margin avoids edge-only whiffs.
static func basic_reach(kit:Dictionary)->float:
	var reach:=float(kit.get("basic_reach",REACH))
	for move in kit.chain:
		if move.has("half_angle_deg"):reach=minf(reach,maxf(.1,float(move.radius)-.1))
	return reach

var tick := 0
var monster: RefCounted
var hunters := {} # id -> HunterCombat
var effects := []
var impacts := []
var surge_open_until := -1
var surge_hunters := []
var surge_states := {} # stable opponent ID -> cast window, so target changes cannot redirect Surge
var revivers := {}
var party_peak := 1
var faints := 0
var faints_allowed: int
var result := &"" # &"", &"won", &"failed"
var camp := Vector2(0, 8)


func _init(monster_data: Dictionary, kit: Dictionary, hunter_ids: Array, seed_value: int, monster_start: Vector2) -> void:
	monster = MonsterSim.new(monster_data, seed_value, monster_start)
	faints_allowed = int(kit.faints_allowed)
	for hid in hunter_ids:
		hunters[hid] = HunterCombat.new(kit, hid)
	scale_party(hunter_ids.size())

## Single-boss default. Fields override these hooks while retaining the same combat resolution.
func opponents() -> Array:
	return [monster]

func target_for(_hunter:RefCounted)->RefCounted:
	return monster

func monster_event(event: Dictionary,_target: RefCounted) -> Dictionary:
	return event

func victory(events: Array) -> bool:
	return events.any(func(e):return e.type==&"monster_dead")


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
		var foe:RefCounted=target_for(h)
		var inp: Dictionary = inputs.get(hid, {})
		if h.is_downed():
			if tick >= h.downed_until:
				faints += 1
				revivers.erase(hid)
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
		var pressed := actions.duplicate() # (explicit presses this tick, before held auto-attack is added)
		if bool(inp.get(&"attack_held", false)) and h.state == &"idle" and not actions.has(&"attack") \
				and foe.reach_gap(h.pos) <= basic_reach(h.kit):
			actions.append(&"attack")
		if foe.world.in_camp(h.pos):
			# (the camp is a safe zone both ways: no monster attack reaches in, and no hunter attacks from it)
			actions = actions.filter(func(a): return a == &"dodge")
			for a in pressed:
				if a != &"dodge":
					events.append({type = &"refused", hunter = hid, action = a, reason = &"camp"})
			# (a skill buffered before stepping into camp must not fire there either; it reports why)
			if h.queued != &"" and h.queued != &"attack":
				h._drop_queued_skill(&"camp", events)
			h.queued = &""
		if actions.has(&"ultimate"):
			var leap := float(h.kit.ultimate.leap_max)
			if has_ultimate_aim:
				h.ult_target = h.pos + ultimate_aim * leap
			else:
				# (tap: land just short of the monster's body, within the leap range)
				var to: Vector2 = foe.pos - h.pos
				h.ult_target = h.pos + to.normalized() * clampf(to.length() - float(foe.data.body_radius), 0.0, leap) \
					if to.length() > 0.01 else h.pos
		if (actions.has(&"attack") or actions.has(&"skill_1") or actions.has(&"skill_2") or actions.has(&"ultimate")) \
				and (h.state == &"idle" or (actions.has(&"ultimate") and h.can_ultimate())):
			var to: Vector2 = foe.pos - h.pos
			if actions.has(&"ultimate"):
				if h.aether_ready() and h.ult_target.distance_to(h.pos) > 0.01:
					h.facing = (h.ult_target - h.pos).normalized() # (it leaps the way it faces)
					events.append({type = &"face", hunter = hid, facing = h.facing})
			elif aim != Vector2.ZERO:
				h.facing = aim
				events.append({type = &"face", hunter = hid, facing = h.facing})
			elif to.length() < maxf(ASSIST_RANGE,basic_reach(h.kit)) and to.length() > 0.01:
				h.facing = to.normalized()
				events.append({type = &"face", hunter = hid, facing = h.facing})
		# (a skill pressed mid-move is buffered with this direction: its aim, else the assisted target)
		var reach_to: Vector2 = foe.pos - h.pos
		h.press_facing = aim if aim != Vector2.ZERO else (reach_to.normalized()
			if reach_to.length() < maxf(ASSIST_RANGE,basic_reach(h.kit)) and reach_to.length() > 0.01 else Vector2.ZERO)
		for e in h.step(tick, actions, bool(inp.get(&"guard", false))):
			events.append(e)
			if e.type == &"strike":
				_schedule(e,h,events)
	_advance_effects(events)
	# the monster acts; its hits are resolved by each hunter (dodge, guard, hit)
	var bodies: Array = []
	for hid in hunters:
		var h = hunters[hid]
		bodies.append({id = hid, pos = h.pos, radius = HUNTER_RADIUS, alive = not h.is_downed()})
	for foe in opponents():
		for e in foe.step(tick, bodies):
			if e.type == &"monster_hits":
				var res: Dictionary = hunters[e.hunter].receive_hit(e, e.from, tick)
				events.append(monster_event(res,foe))
				if res.type == &"perfect_dodge" or res.type == &"perfect_guard":
					hunters[e.hunter].gain_aether(float(hunters[e.hunter].kit.ultimate.per_perfect))
				if res.get(&"downed", false):
					events.append({type = &"downed", hunter = e.hunter, faints = faints, faints_allowed = faints_allowed})
			else:
				events.append(monster_event(e,foe))
	var helpers := []
	for id in hunters:
		if not hunters[id].is_downed() and inputs.get(id,{}).get("revive",false) and not events.any(func(e): return e.type in [&"hit",&"guarded"] and e.hunter == id):
			helpers.append(id)
	for h in hunters.values():
		if h.is_downed():
			_revive(h,helpers,events)
	if victory(events):result=&"won"
	if result == &"" and faints >= faints_allowed:
		result = &"failed"
	if result != &"":
		events.append({type = &"hunt_over", result = result, tick = tick})
	return events


## Is a hunter standing here close enough for a basic swing to connect?
func in_reach(p: Vector2) -> bool:
	return monster.state != &"dead" and monster.reach_gap(p) <= REACH

func scale_party(count: int) -> void:
	if count <= party_peak:
		return
	var ratio := (1.0 + 0.7 * (count-1)) / (1.0 + 0.7 * (party_peak-1))
	for foe in opponents():
		foe.hp *= ratio
		foe.max_hp *= ratio
		foe.stagger_threshold *= ratio
		foe.stagger_acc *= ratio
	party_peak = count

func _revive(target,helpers: Array,events: Array) -> bool:
	var previous: Dictionary = revivers.get(target.id,{})
	var helper: int = previous.get("helper",-1)
	if helper not in helpers or hunters[helper].is_downed() or hunters[helper].pos.distance_to(target.pos) > 1.6:
		revivers.erase(target.id)
		helper = -1
		for candidate in hunters.values():
			if candidate.id in helpers and candidate.pos.distance_to(target.pos) <= 1.6:
				helper = candidate.id
				break
	if helper < 0:
		return false
	if not revivers.has(target.id):
		revivers[target.id] = {helper=helper,since=tick}
	helpers.erase(helper)
	if tick - int(revivers[target.id].since) + 1 < 180:
		return false
	target.return_to_camp()
	target.hp = target.max_hp * 0.3
	revivers.erase(target.id)
	events.append({type=&"revived",hunter=target.id,helper=helper})
	return true

func _schedule(e: Dictionary,h,events: Array) -> void:
	var d: Dictionary = e.definition
	match e.family:
		&"delayed", &"field", &"projectile":
			var fx := {strike=e.duplicate(true),at=tick,end=tick,pos=h.pos,dir=d.facing}
			fx["target"]=target_for(h)
			if e.family == &"delayed":
				fx.at += int(d.delay_ticks)
				fx.end = fx.at
			elif e.family == &"field":
				fx.end += int(d.duration_ticks)-1
			else:
				fx.end += ceili(float(d.distance)*60/float(d.speed))-1
			effects.append(fx)
		&"pierce":
			for foe in opponents():
				for part in foe.data.parts:
					if foe.part_available(part.id) and Geo.touches(e.shape,foe.part_centre(part),part.radius):
						var single := e.duplicate()
						single.only_part = part.id
						_impact_one(single,h,events,foe)
		_:
			_impact(e,h,events)

func _advance_effects(events: Array) -> void:
	for fx in effects.duplicate():
		if tick > fx.end:
			effects.erase(fx)
			continue
		if tick < fx.at:
			continue
		var e: Dictionary = fx.strike
		if not hunters.has(e.hunter):
			effects.erase(fx)
			continue
		if e.family == &"projectile":
			var target:RefCounted=fx.get("target",monster)
			var toward: Vector2 = target.pos-fx.pos if target.state!=&"dead" else Vector2.ZERO
			if toward.length_squared() > 0.01:
				var turn := clampf((fx.dir as Vector2).angle_to(toward),-0.015,0.015)
				fx.dir = (fx.dir as Vector2).rotated(turn)
			var travel := float(e.definition.speed)/60.0
			e.shape = Geo.lane(fx.pos,fx.dir,travel,e.definition.radius)
			fx.pos += fx.dir * travel
		var origin:Vector2=fx.pos-(fx.dir as Vector2)*float(e.definition.get("speed",0))/60.0 if e.family==&"projectile" else hunters[e.hunter].pos
		var landed := _impact(e,hunters[e.hunter],events,origin)
		if tick >= fx.end or (landed and e.family == &"projectile"):
			effects.erase(fx)
		else:
			fx.at = tick + int(e.definition.get("interval_ticks",1))

func _impact(e: Dictionary,h,events: Array,origin:Vector2=Vector2.INF) -> bool:
	if e.definition.has("shield") and e.family != &"delayed":
		for ally in hunters.values():
			if not ally.is_downed() and Geo.touches(e.shape, ally.pos, 0.0):
				ally.shield_hp = float(e.definition.shield)
				ally.shield_until = tick + HunterCombat.ticks(float(e.definition.shield_time))
				events.append({type=&"shielded",hunter=ally.id,amount=ally.shield_hp})
	var targets:=opponents().duplicate()
	if e.family==&"projectile":
		if origin==Vector2.INF:origin=h.pos
		targets.sort_custom(func(a,b):
			var da:float=_projectile_distance(a,e.shape,origin)
			var db:float=_projectile_distance(b,e.shape,origin)
			return a.entity_id<b.entity_id if is_equal_approx(da,db) else da<db)
	var landed:=false
	for foe in targets:
		if _impact_one(e,h,events,foe):
			landed=true
			if e.family==&"projectile":break
	return landed

func _projectile_distance(foe:RefCounted,shape:Dictionary,origin:Vector2) -> float:
	var distance:=INF
	for part in foe.data.parts:
		if foe.part_available(part.id) and Geo.touches(shape,foe.part_centre(part),part.radius):
			distance=minf(distance,origin.distance_to(foe.part_centre(part))-float(part.radius))
	return distance

func _impact_one(e: Dictionary,h,events: Array,foe:RefCounted) -> bool:
	var is_ult:bool=not String(e.cast).is_empty()
	if is_ult and hunters.size() == 1 and (tick < int(foe.status_until.get("stun",0)) or tick < int(foe.status_until.get("topple",0))):
		e = e.duplicate()
		e.damage *= 1.0 + float(e.definition.get("solo_bonus",0.15))
	var landed := false
	for r in foe.take_strike(e,tick):
		if r.type == &"miss" and e.family == &"projectile":
			continue
		events.append(monster_event(r,foe))
		if r.type == &"part_hit":
			landed = true
			if is_ult:
				_surge(e,r.damage,events,foe)
			else:
				h.gain_aether(float(r.damage)*float(h.kit.ultimate.per_damage))
		elif not is_ult and r.type == &"part_broken" and r.first_break:
			h.gain_aether(float(h.kit.ultimate.per_break))
	return landed

func _surge(e: Dictionary,damage: float,events: Array,foe:RefCounted=null) -> void:
	if foe==null:foe=monster
	impacts = impacts.filter(func(i): return tick - i.tick <= 180)
	for previous in impacts:
		if previous.cast == e.cast and previous.get("target",monster)==foe:
			return
	var impact := {cast=e.cast,hunter=e.hunter,tick=tick,damage=damage,bonus=false,target=foe}
	impacts.append(impact)
	var window:Dictionary=surge_states.get(foe.entity_id,{until=-1,hunters=[]})
	if tick <= int(window.until) and e.hunter not in window.hunters:
		_apply_surge_bonus(impact,events)
		window.hunters.append(e.hunter)
		return
	var first := {}
	for previous in impacts:
		if not previous.bonus and previous.hunter != e.hunter and previous.get("target",monster)==foe:
			first = previous
			break
	if first.is_empty():
		return
	surge_open_until = first.tick + 180
	surge_hunters = [first.hunter,e.hunter]
	surge_states[foe.entity_id]={until=surge_open_until,hunters=surge_hunters.duplicate()}
	events.append(monster_event({type=&"team_surge",casts=[first.cast,e.cast]},foe))
	_apply_surge_bonus(first,events)
	_apply_surge_bonus(impact,events)
	if foe.state != &"dead":
		foe.state_until = maxi(foe.state_until if foe.state == &"staggered" else tick,tick + HunterCombat.ticks(foe.data.stagger_time))
		foe.state = &"staggered"
		foe.charges_left = 0
		events.append(monster_event({type=&"staggered"},foe))

func _apply_surge_bonus(hit: Dictionary,events: Array) -> void:
	hit.bonus = true
	var bonus := float(hit.damage) * 0.3
	var foe:RefCounted=hit.get("target",monster)
	foe.hp = maxf(0,foe.hp-bonus)
	events.append(monster_event({type=&"surge_bonus",hunter=hit.hunter,cast=hit.cast,damage=bonus},foe))
	if foe.hp == 0 and foe.state != &"dead":
		foe.state = &"dead"
		events.append(monster_event({type=&"monster_dead"},foe))
