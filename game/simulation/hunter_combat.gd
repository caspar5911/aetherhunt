extends RefCounted
## One hunter's combat state with the Sword and Shield: health, the basic chain, Cleave, Shield Charge, guard and
## perfect guard (Resolve), dodges with an invulnerable window, being hit, being downed. Pure rules on a fixed tick
## (60 per second): no nodes, no wall clock, so the future server runs exactly this.
## The client moves the body; this decides what is allowed and when strikes land.

const Geo := preload("res://simulation/geometry.gd")
const DodgeCharges := preload("res://simulation/dodge_charges.gd")
const Cooldown := preload("res://simulation/cooldown.gd")
const TICK := 1.0 / 60.0

var kit: Dictionary
var id: int
var hp: float
var max_hp: float
var resolve := 0
var dodges: RefCounted
var cleave_cd: RefCounted
var charge_cd: RefCounted

## &"idle", &"windup", &"recover", &"dash", &"flinch", &"downed"
var cast_sequence := 0
var state := &"idle"
var state_until := 0
var move: Dictionary = {} # (the move in progress: its data plus &"name")
var chain_step := 0
var chain_last := -1000
const SKILL_BUFFER := 0.8 # (seconds a skill tapped during another move waits to play)
var queued := &""
var queued_facing := Vector2.ZERO # (the direction a buffered skill was aimed when pressed; zero: none)
## Set by the hunt before each step: where a press made this tick should point (aim, or the assisted target).
var press_facing := Vector2.ZERO
var queued_at := -10000 # (when the queued press was made; it expires after kit.chain_buffer)
var guarding := false
var guard_start := -1000
var invulnerable_until := -1
var dodge_start := -1000
var downed_until := -1
var aether := 0.0 # (the ultimate's gauge; full at kit.ultimate.aether_max)
var shield_hp := 0.0 # (Bulwark Slam's shield: absorbs damage first)
var shield_until := -1
var moss_shell := false
var ult_target := Vector2.ZERO # (where Bulwark Slam lands; set by the hunt before the action is stepped)

# what the client reports each tick
var pos := Vector2.ZERO
var facing := Vector2(0, -1)


func _init(kit_data: Dictionary, hunter_id: int = 0) -> void:
	kit = kit_data
	id = hunter_id
	max_hp = float(kit.hunter_hp)
	hp = max_hp
	dodges = DodgeCharges.new(int(kit.dodge.charges), float(kit.dodge.recharge))
	cleave_cd = Cooldown.new(float(kit.cleave.cooldown))
	charge_cd = Cooldown.new(float(kit.shield_charge.cooldown))


static func ticks(seconds: float) -> int:
	return maxi(1, roundi(seconds / TICK))


func is_downed() -> bool:
	return state == &"downed"


func aether_ready() -> bool:
	return aether >= float(kit.ultimate.aether_max)


## The ultimate goes when the gauge is full and the hunter is free, recovering, or mid basic swing (it cuts through a
## basic attack, as in a MOBA); not during a skill's wind-up, a dash, a flinch or while downed.
func can_ultimate() -> bool:
	if not aether_ready():
		return false
	return state == &"idle" or state == &"recover" or (state == &"windup" and move.get(&"name", &"") == &"chain")


## Aether from fighting well (called by the hunt for damage dealt, perfects and part breaks). Never above the max.
func gain_aether(amount: float) -> void:
	aether = minf(float(kit.ultimate.aether_max), aether + amount)


func is_invulnerable(tick: int) -> bool:
	return tick < invulnerable_until


## How fast the body may walk right now (0 = rooted). The client multiplies its run speed by this.
func move_scale() -> float:
	match state:
		&"windup", &"recover", &"flinch", &"downed", &"dash":
			return 0.0
	return (float(kit.guard.move_scale) if guarding else 1.0) * float(kit.get("speed_scale",1.0))


## While dashing (Shield Charge), the velocity the client applies instead of walking.
func dash_velocity() -> Vector2:
	if state != &"dash":
		return Vector2.ZERO
	return (move.facing as Vector2) * (float(move.dash) / float(move.dash_time)) # (each dash move carries its own length and time)


## One tick. `actions`: what was pressed this tick (&"attack", &"skill_1", &"skill_2", &"dodge"); `guard_held`:
## whether guard is held. Returns events; strikes are events with type &"strike" and a shape.
func step(tick: int, actions: Array, guard_held: bool) -> Array:
	var events: Array = []
	dodges.tick(TICK)
	cleave_cd.tick(TICK)
	charge_cd.tick(TICK)
	# (a buffered press can never linger: it expires, so no forgotten swing fires much later)
	# (a buffered skill waits a little longer than a mashed swing, and says so if it never got to play)
	var buffer: float = float(kit.get("chain_buffer", 0.5))
	if queued != &"attack":
		buffer = maxf(buffer, SKILL_BUFFER)
	if queued != &"" and tick - queued_at > ticks(buffer):
		_drop_queued_skill(&"busy", events)
	if state == &"downed":
		return events
	# guard (not while attacking)
	var can_guard: bool = state == &"idle" and kit.get("guard_enabled",true)
	if guard_held and can_guard and not guarding:
		guarding = true
		guard_start = tick
	elif (not guard_held or not can_guard) and guarding:
		guarding = false
	for a in actions:
		if a == &"dodge":
			_try_dodge(tick, events)
		elif a == &"ultimate":
			if can_ultimate():
				_drop_queued_skill(&"superseded", events)
				_start(a, tick, events)
			else:
				events.append({type = &"refused", hunter = id, action = a, reason = &"not_ready" if not aether_ready() else &"busy"})
		elif a == &"attack" or a == &"skill_1" or a == &"skill_2":
			if state == &"idle":
				_start(a, tick, events)
			elif state == &"recover" and move.get(&"name", &"") == &"chain":
				_queue(a, tick, events) # (pressed during a chain step's recovery: plays next)
			elif a == &"attack" and state == &"windup" and move.get(&"name", &"") == &"chain":
				_queue(a, tick, events) # (mashed during the wind-up: also queues the next swing, never dropped)
			elif a != &"attack" and state in [&"windup", &"recover", &"dash", &"flinch"]:
				_queue(a, tick, events) # (a skill tapped during another move plays next instead of vanishing; it still expires)
	# advance the move in progress
	if tick >= state_until:
		match state:
			&"windup":
				events.append(_strike(tick))
				state = &"recover"
				state_until = tick + ticks(float(move.recovery))
			&"dash":
				events.append(_strike(tick))
				state = &"recover"
				state_until = tick + ticks(float(move.recovery))
			&"recover", &"flinch":
				state = &"idle"
				if queued != &"":
					var q := queued
					queued = &""
					if q != &"attack" and queued_facing != Vector2.ZERO:
						facing = queued_facing # (a buffered skill keeps the aim it was pressed with)
						events.append({type = &"face", hunter = id, facing = facing})
					_start(q, tick, events)
	return events


## Buffer one press. A skill it displaces reports a refusal, so a skill press never vanishes without an event.
func _queue(action: StringName, tick: int, events: Array) -> void:
	if action == &"attack" and queued != &"" and queued != &"attack":
		return # (a mashed swing never displaces a buffered skill)
	_drop_queued_skill(&"superseded", events)
	queued = action
	queued_at = tick
	queued_facing = press_facing if action != &"attack" else Vector2.ZERO


func _drop_queued_skill(reason: StringName, events: Array) -> void:
	if queued != &"" and queued != &"attack":
		events.append({type = &"refused", hunter = id, action = queued, reason = reason})
	queued = &""


func _start(action: StringName, tick: int, events: Array) -> void:
	guarding = false
	var aim := facing # (a move keeps the direction it started with: an aimed skill lands where it was aimed)
	if action == &"attack":
		if tick - chain_last > ticks(float(kit.chain_reset)) or chain_step >= kit.chain.size():
			chain_step = 0
		move = (kit.chain[chain_step] as Dictionary).duplicate()
		move[&"name"] = &"chain"
		move[&"facing"] = aim
		move[&"step"] = chain_step
		chain_step += 1
		chain_last = tick
		state = &"windup"
		state_until = tick + ticks(float(move.windup))
	elif action == &"skill_1":
		if not cleave_cd.try_use():
			events.append({type = &"refused", hunter = id, action = action, reason = &"cooldown"})
			return
		move = (kit.cleave as Dictionary).duplicate()
		move[&"name"] = move.get("id",&"cleave")
		move[&"facing"] = aim
		_spend_resolve()
		state = &"windup"
		state_until = tick + ticks(float(move.windup))
	elif action == &"skill_2":
		if not charge_cd.try_use():
			events.append({type = &"refused", hunter = id, action = action, reason = &"cooldown"})
			return
		move = (kit.shield_charge as Dictionary).duplicate()
		move[&"name"] = move.get("id",&"shield_charge")
		move[&"facing"] = aim
		_spend_resolve()
		if move.has("dash_time"):
			state = &"dash"
			state_until = tick + ticks(float(move.dash_time))
		else:
			state = &"windup"
			state_until = tick + ticks(float(move.windup))
	elif action == &"ultimate":
		var u: Dictionary = kit.ultimate
		var to := ult_target - pos
		var dist := minf(to.length(), float(u.leap_max))
		move = u.duplicate()
		cast_sequence += 1
		move["cast"] = "%s-%s" % [id,cast_sequence]
		move[&"name"] = u.get("id",&"bulwark_slam")
		if u.get("family") == &"delayed":
			aether = 0.0
			state = &"recover"
			state_until = tick + ticks(float(move.recovery))
			move.facing = aim
			var mark := _strike(tick)
			mark.shape = Geo.circle(ult_target,float(move.radius))
			events.append(mark)
			return
		move[&"facing"] = to.normalized() if to.length() > 0.01 else aim
		move[&"dash"] = maxf(dist, 0.01)
		move[&"dash_time"] = float(u.leap_time)
		move[&"interrupt_any"] = true
		aether = 0.0
		state = &"dash"
		state_until = tick + ticks(float(u.leap_time))
		invulnerable_until = tick + ticks(float(u.leap_time) + 0.1) # (untouchable in the air)
	events.append({type = &"move_started", hunter = id, move = move.name, step = move.get(&"step", 0)})


func _spend_resolve() -> void:
	move[&"resolve"] = resolve
	move[&"full_resolve"] = resolve >= int(kit.resolve_max)
	resolve = 0


func _strike(tick: int) -> Dictionary:
	var bonus := 1.0 + float(kit.resolve_bonus) * float(move.get(&"resolve", 0))
	var shape := strike_shape(move, pos, move.facing)
	return {type = &"strike", hunter = id, move = move.name, shape = shape, tick = tick,
		family = move.get("family",&"melee"), definition = move, cast = move.get("cast",""),
		damage = float(move.damage) * bonus, stagger = float(move.stagger) * bonus,
		interrupt = move.name == &"shield_charge" and bool(move.get(&"full_resolve", false)),
		interrupt_any = bool(move.get(&"interrupt_any", false))}


## The ground a move strikes, from where the hunter stands and the direction it faces. The aim indicator draws exactly
## this, so what the player sees is the hitbox.
static func strike_shape(m: Dictionary, at: Vector2, dir: Vector2) -> Dictionary:
	match m.get("family"):
		&"pierce", &"projectile":
			return Geo.lane(at,dir,float(m.distance),float(m.radius))
		&"field":
			return Geo.circle(at + dir * float(m.distance),float(m.radius))
	if not m.has(&"half_angle_deg"): # (no cone: a circle)
		# (Shield Charge: just ahead at the end of the dash; Bulwark Slam: around the landing spot. `at` = where it ends)
		return Geo.circle(at + dir * float(m.get(&"offset", 0.9)), float(m.radius))
	return Geo.sector(at, dir, float(m.radius), deg_to_rad(float(m.half_angle_deg)))


func _try_dodge(tick: int, events: Array) -> void:
	# (dodge cancels a recovery or a guard, never a wind-up: attacks are a commitment)
	if state == &"windup" or state == &"dash" or state == &"downed" or not dodges.try_use():
		events.append({type = &"refused", hunter = id, action = &"dodge", reason = &"busy" if state != &"idle" else &"no_charges"})
		return
	guarding = false
	if state == &"recover" or state == &"flinch":
		state = &"idle"
		_drop_queued_skill(&"superseded", events)
	invulnerable_until = tick + ticks(float(kit.dodge.invulnerable))
	dodge_start = tick
	events.append({type = &"dodged_start", hunter = id})


## A monster attack reaches this hunter. Returns what happened: dodged (perfect or not), guarded (perfect or not), or
## hit; with damage and knockback. `from`: the attacker's position (for guard direction and knockback).
func receive_hit(hit: Dictionary, from: Vector2, tick: int) -> Dictionary:
	# (a monster's hit event names its attack under "attack"; accept "name" too)
	var attack := {name = hit.get(&"attack", hit.get(&"name", &"")), damage = float(hit.damage), knockback = float(hit.knockback)}
	if state == &"downed":
		return {type = &"ignored", hunter = id}
	var perfect := ticks(float(kit.perfect_window))
	if is_invulnerable(tick):
		if tick - dodge_start <= perfect and kit.get("essence","") == "mossguard": moss_shell = true
		return {type = &"perfect_dodge" if tick - dodge_start <= perfect else &"dodged", hunter = id, attack = attack.name}
	if moss_shell:
		moss_shell = false
		return {type=&"shield_absorbed",hunter=id,attack=attack.name,absorbed=attack.damage}
	if shield_hp > 0.0 and tick < shield_until:
		var absorbed := minf(shield_hp, float(attack.damage))
		shield_hp -= absorbed
		attack.damage = float(attack.damage) - absorbed
		if attack.damage <= 0.0:
			return {type = &"shield_absorbed", hunter = id, attack = attack.name, absorbed = absorbed}
	var away := (pos - from).normalized() if pos.distance_to(from) > 0.01 else -facing
	if guarding and facing.dot(-away) >= float(kit.guard.front_dot):
		if tick - guard_start <= perfect:
			if kit.get("essence","") == "mossguard": moss_shell = true
			resolve = mini(resolve + 1, int(kit.resolve_max))
			return {type = &"perfect_guard", hunter = id, attack = attack.name, resolve = resolve}
		var blocked := float(attack.damage) * float(kit.guard.block_ratio)
		hp = maxf(0.0, hp - blocked)
		return _after_damage({type = &"guarded", hunter = id, attack = attack.name, damage = blocked,
			knockback = away * float(attack.knockback) * float(kit.guard.knockback_scale)}, tick)
	hp = maxf(0.0, hp - float(attack.damage))
	state = &"flinch"
	state_until = tick + ticks(0.35)
	guarding = false
	if queued == &"attack":
		queued = &"" # (a hit cancels a mashed swing; a buffered skill plays after the flinch or expires with an event)
	return _after_damage({type = &"hit", hunter = id, attack = attack.name, damage = float(attack.damage),
		knockback = away * float(attack.knockback)}, tick)


func _after_damage(result: Dictionary, tick: int) -> Dictionary:
	if hp <= 0.0:
		state = &"downed"
		guarding = false
		downed_until = tick + ticks(float(kit.downed_time))
		result[&"downed"] = true
	return result


## Back on your feet at camp, full health (solo: nobody to revive you).
func return_to_camp() -> void:
	hp = max_hp
	state = &"idle"
	downed_until = -1
	resolve = 0
	shield_hp = 0.0
	moss_shell = false
