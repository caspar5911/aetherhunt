extends RefCounted
const Protocol := preload("res://network/protocol.gd")
const Worlds := preload("res://content/worlds.gd")
const Hunt := preload("res://simulation/hunt_sim.gd")
const Combat := preload("res://simulation/hunter_combat.gd")
const Bristleback := preload("res://content/bristleback.gd")
const Sword := preload("res://content/sword_and_shield.gd")
const Registry := preload("res://content/content_registry.gd")
const Dungeon := preload("res://content/dungeon_content.gd")
var roster: Array = []
var configured := true
const NEUTRAL := {"move":[0,0],"aim":[0,0],"guard":false,"attack_held":false,"action":""}

var sim: RefCounted
var kit: Dictionary
var members := {}
var next_id := 1
var tick := 0
var progression_store: RefCounted
var hunt_id := ""
var retired_progression := {} # owner -> adapter and frozen disconnect tick; survives combat actor removal
## owner -> {adapter, tick}: a join whose begin save is still in flight on an asynchronous store. The next join for
## that owner continues with it; one that does not return within JOINING_TICKS is retired (its scope is closed).
var joining := {}
const JOINING_TICKS := 600
var world_id := &"clearing"
var world: RefCounted # (simulation/world_map.gd: walls and scenery, built from world_id)
var mode:="boss"
var party_size:=1
var field_started:=false
const RESERVATION_TICKS:=1800
const INPUT_BURST:=16 # Native20Hz plus action edges after a bounded retransmission delay.

func _init(config: Dictionary = {}) -> void:
	mode=config.get("mode","boss")
	var size:Variant=config.get("party_size",1)
	if mode not in ["boss","field"] or not Protocol.integer(size,1) or size>4:
		configured=false;return
	party_size=int(size)
	progression_store = config.get("progression_store")
	hunt_id = config.get("hunt_id","")
	kit = config.get("kit",Registry.weapon(config.get("weapon_id","sword_and_shield")))
	var species: Dictionary = config.get("monster",Registry.monster(config.get("species_id","bristleback")))
	roster = config.get("roster",[]).duplicate()
	configured = Registry.weapon_errors(kit).is_empty() and Registry.monster_errors(species).is_empty() and roster.size() <= 4 and preload("res://simulation/gear_identity.gd").valid(kit.get("gear",preload("res://simulation/gear_identity.gd").empty()),String(kit.get("id","")),preload("res://content/progression_content.gd").recipes())
	if not configured:
		return
	# (the world travels as an id; both sides build the same walls from content)
	world_id = StringName(config.get("world_id", "emerald_forest" if mode=="field" else "clearing"))
	if mode=="field" and (world_id not in [&"emerald_forest",&"ember_ridge",Dungeon.WORLD] or (not roster.is_empty() and roster.size()!=party_size)):
		configured=false;return
	world = Worlds.make(world_id)
	if world == null:
		configured = false
		return
	if config.has("obstacles"):
		world.obstacles = config.obstacles
	var clearing: bool = world_id == &"clearing"
	# (the clearing keeps the authority's original start points, so earlier authority evidence still applies)
	var start: Vector2 = config.get("monster_start", Vector2.ZERO if clearing else world.monster_start)
	if mode=="field":
		var field_rules:GDScript=preload("res://simulation/dungeon_sim.gd") if barrow() else preload("res://simulation/field_sim.gd")
		sim = field_rules.new(kit,world,config.get("seed",7),[])
	else:
		sim = Hunt.new(species,kit,[],config.get("seed",7),start)
	sim.scale_party(party_size if mode=="field" else roster.size())
	for foe in sim.opponents():
		foe.use_world_sweep = true
		foe.world = world
	if not clearing:
		sim.camp = world.camp

func join(profile_id: String, weapon_id: String = "") -> Dictionary:
	var selected := kit if weapon_id.is_empty() else Registry.weapon(weapon_id)
	if not configured or selected.is_empty():
		return Protocol.reject("unknown_content")
	if not roster.is_empty() and profile_id not in roster:
		return Protocol.reject("not_in_roster")
	for actor in members:
		var m:Dictionary=members[actor]
		if m.profile == profile_id:
			if mode=="field" and not m.connected and m.reserved_until>tick:
				if m.has("progression"):m.progression.retry()
				m.connected=true;m.reserved_until=-1
				_clear_input(int(actor))
				return {ok=true,actor_id=actor,next_seq=int(m.seq)+1,resumed=true}
			return Protocol.reject("already_joined")
	if profile_id.is_empty() or members.size() >= (party_size if mode=="field" else 4):
		return Protocol.reject("capacity_or_profile")
	if sim.result != &"": return Protocol.reject("hunt_ended")
	if mode=="field" and field_started:return Protocol.reject("party_locked")
	var progression: RefCounted
	if progression_store != null:
		# (every operation the hunt can create must fit, not just its begin: else it could never save its finish)
		if not preload("res://network/hunt_progression.gd").scope_fits(profile_id, hunt_id): return Protocol.reject("invalid_scope")
		_drain_retired()
		if retired_progression.has(profile_id):
			# (an asynchronous store closes the old scope within a few ticks: ask the client to retry, but only while
			# that save is merely unanswered; a refused one needs an operator, so say so)
			var closing: RefCounted = retired_progression[profile_id].adapter
			var waiting: bool = closing.error == "" or _store_busy(closing.error)
			return Protocol.reject("progression_busy" if waiting and _store_busy("trusted_service_pending") else "progression_pending")
		if joining.has(profile_id):
			# (an earlier attempt's begin save was in flight: continue with it, never begin twice)
			progression = joining[profile_id].adapter
			if not progression.retry():
				if _store_busy(progression.error): return Protocol.reject("progression_busy")
				joining.erase(profile_id)
				if _begin_refused(progression): return Protocol.reject("progression_busy")
				retired_progression[profile_id] = {"adapter":progression,"tick":tick}
				return Protocol.reject("progression_begin_failed")
			joining.erase(profile_id)
		else:
			var loaded: Dictionary = progression_store.load_owner(profile_id)
			if not loaded.ok: return Protocol.reject("progression_busy" if _store_busy(loaded.reason) else "profile_unavailable")
			# A different authority may still own that active scope. Only explicit operator recovery closes it.
			if loaded.profile.active != "": return Protocol.reject("interrupted_hunt_requires_recovery")
			if loaded.profile.hunts.has(hunt_id): return Protocol.reject("hunt_already_recorded")
			if barrow():
				if preload("res://content/adventure_growth.gd").level(int(loaded.profile.adventure.xp)) < Dungeon.MIN_LEVEL: return Protocol.reject("level_gate")
			elif mode=="field" and preload("res://content/adventure_growth.gd").level(int(loaded.profile.adventure.xp)) < preload("res://content/field_content.gd").min_level(world_id):
				return Protocol.reject("level_gate") # (Ember Ridge: refused before a slot is taken, like the barrow)
			elif String(sim.monster.data.id) == "moss_golem" and loaded.profile.wins < 1: return Protocol.reject("rank_gate")
			progression = preload("res://network/hunt_progression.gd").new(progression_store,loaded.profile)
			var begin_species:String = Dungeon.BOSS_SPECIES if barrow() else ("bristleback" if mode=="field" else String(sim.monster.data.id))
			var begin_tier:String = Dungeon.BOSS_TIER if barrow() else ("field" if mode=="field" else "")
			if not progression.begin(hunt_id,begin_species,String(selected.id),false,begin_tier):
				if _store_busy(progression.error):
					joining[profile_id] = {"adapter":progression,"tick":tick}
					return Protocol.reject("progression_busy")
				if _begin_refused(progression): return Protocol.reject("progression_busy")
				retired_progression[profile_id] = {"adapter":progression,"tick":tick}
				return Protocol.reject("progression_begin_failed")
		selected = preload("res://simulation/progression_rules.gd").resolve(progression.profile,String(selected.id))
	var id := next_id
	next_id += 1
	var h := Combat.new(selected,id)
	h.pos = sim.camp
	sim.hunters[id] = h
	sim.scale_party(sim.hunters.size())
	members[id] = {"profile":profile_id, "seq":0,"input":NEUTRAL,"received":-100,"actions":[],
		"budget":INPUT_BURST,"dodge":Vector2.ZERO,"dodge_until":0,"knockback":Vector2.ZERO,"ground_pos":h.pos,
		"connected":true,"ready":false,"reserved_until":-1,
		"denied":{"n":0,"action":"","reason":""}} # (refused presses, counted, so the member's client can show them)
	if progression != null: members[id].progression = progression
	return {"ok":true,"actor_id":id,"next_seq":1,"resumed":false}

func set_ready(actor_id:int,value:Variant)->Dictionary:
	if mode!="field" or not value is bool or not members.has(actor_id) or not members[actor_id].connected:
		return Protocol.reject("invalid_ready")
	if field_started:
		return {ok=true,type="ready",ready=true} if value and members[actor_id].ready else Protocol.reject("invalid_ready")
	members[actor_id].ready=value
	field_started=members.size()==party_size and members.values().all(func(m):return m.ready and m.connected)
	return {ok=true,type="ready",ready=value}

func _clear_input(actor_id:int)->void:
	var m:Dictionary=members[actor_id]
	m.input=NEUTRAL;m.actions.clear();m.received=-100;m.dodge=Vector2.ZERO
	m.dodge_until=0;m.knockback=Vector2.ZERO;m.budget=INPUT_BURST
	sim.hunters[actor_id].queued=&""
	sim.hunters[actor_id].guarding=false

func suspend_actor(actor_id:int)->void:
	if not members.has(actor_id):return
	if mode!="field":
		disconnect_actor(actor_id);return
	var m:Dictionary=members[actor_id]
	if not m.connected:return # Duplicate close notifications cannot extend the lease.
	_clear_input(actor_id)
	if not field_started:m.ready=false
	m.connected=false;m.reserved_until=tick+RESERVATION_TICKS

# Object.disconnect(signal, callable) is reserved by Godot.
func disconnect_actor(id: int) -> void:
	if members.has(id) and members[id].has("progression"):
		var member: Dictionary = members[id]
		retired_progression[member.profile] = {"adapter":member.progression,"tick":tick}
		_drain_retired()
	members.erase(id)
	sim.hunters.erase(id)

## Did the service refuse this visit's begin outright? It then saved nothing for the visit (a begin that was saved and
## lost its acknowledgment answers its receipt on retry instead), so the adapter is dropped rather than retired and the
## client's next join loads the profile afresh. Typically another process (online preparation) saved first, so the
## begin's expected revision was stale; retiring it would keep the owner out for this authority's lifetime.
func _begin_refused(adapter: RefCounted) -> bool:
	return adapter.error == "trusted_request_rejected" and adapter.pending.size() == 1 and adapter.pending[0].type == "begin"

## Is this failure only "not answered yet" from an asynchronous store (retry the same request later)?
func _store_busy(reason: String) -> bool:
	return progression_store != null and progression_store.has_method("is_asynchronous") \
		and reason in ["trusted_service_pending","trusted_service_backoff"]

## With an asynchronous store, saves settle on the first tick after their reply instead of every 120 ticks.
func _pump_progression() -> void:
	for member in members.values():
		if member.has("progression") and not member.progression.pending.is_empty(): member.progression.retry()
	if not retired_progression.is_empty(): _drain_retired()
	for owner in joining.keys():
		if tick - int(joining[owner].tick) > JOINING_TICKS:
			retired_progression[owner] = {"adapter":joining[owner].adapter,"tick":tick}
			joining.erase(owner)

func _drain_retired() -> void:
	for owner in retired_progression.keys():
		var record: Dictionary = retired_progression[owner]
		record.adapter.abandon(int(record.tick))
		if record.adapter.error == "" and record.adapter.pending.is_empty() and record.adapter.profile.active == "":
			retired_progression.erase(owner)

func submit(actor_id: int, command: Dictionary) -> Dictionary:
	if not members.has(actor_id) or not members[actor_id].connected or not Protocol.valid_command(command):
		return Protocol.reject("invalid_command")
	if mode=="field" and not field_started:return Protocol.reject("party_waiting")
	var m: Dictionary = members[actor_id]
	if command.seq <= m.seq:
		return Protocol.reject("old_sequence")
	if m.budget <= 0:
		return Protocol.reject("rate")
	m.budget -= 1
	m.seq = int(command.seq)
	m.input = command.duplicate(true)
	m.received = tick
	if command.action != "":
		var edge := {"action":command.action,"aim":Protocol.vector(command.aim)}
		if command.action == "dodge":
			var stick := Protocol.vector(command.move)
			edge.direction = stick.normalized() if stick != Vector2.ZERO else -sim.hunters[actor_id].facing
		m.actions.append(edge)
	return {"ok":true,"seq":m.seq,"tick":tick}

func step() -> Array:
	tick += 1
	for actor in members.keys():
		if not members[actor].connected and tick>=int(members[actor].reserved_until):disconnect_actor(int(actor))
	if tick % 120 == 0: _drain_retired()
	if progression_store != null and progression_store.has_method("is_asynchronous"): _pump_progression()
	if mode=="field" and not field_started:return []
	var inputs := {}
	var dodge_edges := {}
	var grounded := []
	for foe in sim.opponents():
		foe.solid_hunters.clear()
		foe.use_world_sweep=true # includes newly respawned field creatures
	for id in members:
		var m: Dictionary = members[id]
		m.budget = mini(INPUT_BURST, m.budget + 1)
		var h = sim.hunters[id]
		if tick - m.received > 15:
			m.input = NEUTRAL
			m.actions.clear()
			h.queued = &""
		var stick := Protocol.vector(m.input.move)
		var velocity: Vector2 = stick * 5.5 * h.move_scale()
		var facing: Vector2 = h.facing
		if stick != Vector2.ZERO and h.move_scale() > 0.0:
			facing = stick.normalized()
		if tick <= m.dodge_until:
			velocity = m.dodge
		elif h.state == &"dash":
			velocity = h.dash_velocity()
		if h.is_downed() or sim.result != &"":
			velocity = Vector2.ZERO
			m.knockback = Vector2.ZERO
		var target:RefCounted=sim.target_for(h)
		var blockers: Array = world.obstacles.duplicate()
		var bodies:=_live_bodies()
		var body := {"centre":target.pos,"radius":target.data.body_radius}
		var vault: bool = h.state == &"dash" and h.move.get("name") == &"bulwark_slam"
		if not vault:
			blockers.append_array(bodies)
		var pos: Vector2 = world.sweep(h.pos,(velocity + m.knockback)/60.0,Hunt.HUNTER_RADIUS,blockers)
		var landing: bool = vault and sim.tick + 1 >= h.state_until
		if not vault or landing:
			pos = _ground_contact(pos,bodies,-h.facing,m.ground_pos)
			grounded.append(id)
			if not h.is_downed():
				for foe in sim.opponents():foe.solid_hunters.append({"centre":pos,"radius":Hunt.HUNTER_RADIUS})
		m.knockback = (m.knockback as Vector2).move_toward(Vector2.ZERO,0.5)
		dodge_edges[id] = []
		for action in m.actions:
			if action.action == "dodge":
				dodge_edges[id].append(action.direction)
			if action.action == "ultimate":
				if h.kit.ultimate.get("family") == &"delayed":
					if action.aim == Vector2.ZERO:
						action.erase("aim") # A plain tap delegates mark placement to HuntSim.
					continue
				var leap: float = h.kit.ultimate.leap_max
				var displacement: Vector2 = action.aim * leap
				if displacement == Vector2.ZERO:
					var to: Vector2 = target.pos - pos
					displacement = to.normalized() * clampf(to.length() - float(body.radius),0,leap)
				var land: Vector2 = world.sweep(pos,displacement,Hunt.HUNTER_RADIUS,world.obstacles)
				if bodies.any(func(b):return land.distance_to(b.centre)<float(b.radius)+Hunt.HUNTER_RADIUS):
					land = world.sweep(pos,land-pos,Hunt.HUNTER_RADIUS,blockers)
				action.aim = (land-pos)/leap
		inputs[id] = {"pos":pos,"facing":facing,"actions":m.actions.duplicate(),"guard":m.input.guard,"revive":m.input.get("revive",false),"attack_held":m.input.attack_held}
		m.actions.clear()
	var events: Array = sim.step(inputs)
	for member in members.values():
		if member.has("progression"):
			for event in events: member.progression.observe(event,sim.tick)
			if tick % 120 == 0: member.progression.retry()
	for e in events:
		if not e.has("hunter") or not members.has(e.hunter):
			continue
		var m: Dictionary = members[e.hunter]
		var h = sim.hunters[e.hunter]
		match e.type:
			&"refused":
				m.denied.n=int(m.denied.n)+1;m.denied.action=String(e.action);m.denied.reason=String(e.reason)
			&"dodged_start":
				var dir: Vector2 = dodge_edges[e.hunter].pop_front()
				if h.kit.has("blink_distance"):
					h.pos = world.sweep(h.pos,dir*float(h.kit.blink_distance),Hunt.HUNTER_RADIUS,world.obstacles + _live_bodies())
					continue
				m.dodge = dir * (4.0 * 60.0 / 14.0)
				m.dodge_until = tick + 14
			&"refused":
				if e.action == &"dodge":
					dodge_edges[e.hunter].pop_front()
			&"hit", &"guarded":
				m.knockback = e.knockback
			&"back_to_camp":
				h.pos = e.at
	# Monster movement and hit detection use the original grounded-body positions.
	# Displace those bodies against its final position before broadcasting this tick.
	for id in grounded:
		var h = sim.hunters[id]
		var bodies:=_live_bodies()
		h.pos = _ground_contact(h.pos,bodies,h.facing,members[id].ground_pos)
		members[id].ground_pos=h.pos
	return events

func _ground_contact(pos:Vector2,bodies:Array,facing:Vector2,previous:Vector2)->Vector2:
	var resolved:Vector2=world.landing_contacts(pos,bodies,Hunt.HUNTER_RADIUS,facing)
	if world.contact_clear(resolved,bodies,Hunt.HUNTER_RADIUS):return resolved
	# If scenery leaves no local exit, retain a legal grounded position. Camp is
	# the last resort if a moving creature has also occupied the previous position.
	if world.contact_clear(previous,bodies,Hunt.HUNTER_RADIUS):return previous
	return world.landing_contacts(sim.camp,bodies,Hunt.HUNTER_RADIUS,facing)

func _live_bodies()->Array:
	var bodies:=[]
	for foe in sim.opponents():
		if foe.state!=&"dead":bodies.append({centre=foe.pos,radius=foe.data.body_radius})
	return bodies

func snapshot() -> Dictionary:
	var hunters := []
	for id in members:
		var h = sim.hunters[id]
		hunters.append({"id":id,"pos":Protocol.pair(h.pos),"facing":Protocol.pair(h.facing),"hp":h.hp,
			"max_hp":h.max_hp,"weapon_id":String(h.kit.id),"gear":h.kit.get("gear",preload("res://simulation/gear_identity.gd").empty()).duplicate(true),"state":String(h.state),"guard":h.guarding,"aether":h.aether,"ack":members[id].seq,"denied":members[id].denied.duplicate(),
			"revive_since":sim.revivers.get(id,{}).get("since",-1),"downed_until":h.downed_until,
			"dodges":h.dodges.charges,"shield":h.shield_hp,"cleave_cd":h.cleave_cd.remaining,
			"charge_cd":h.charge_cd.remaining,"move":String(h.move.get("name","")),
			"motion":{until=h.state_until,step=int(h.move.get("step",0)),facing=Protocol.pair(h.move.get("facing",h.facing)),
				dash=float(h.move.get("dash",0)),dash_time=float(h.move.get("dash_time",0)),resolve=h.resolve,
				shield_until=h.shield_until,invulnerable_until=h.invulnerable_until,dodge_start=h.dodge_start,
				dodge=Protocol.pair(members[id].dodge),dodge_until=members[id].dodge_until,impulse=Protocol.pair(members[id].knockback)}})
	var effects := []
	for fx in sim.effects:
		var e: Dictionary = fx.strike
		effects.append({"family":e.family,"hunter":e.hunter,"move":e.move,"cast":e.cast,
			"pos":Protocol.pair(fx.pos if e.family == &"projectile" else e.shape.centre),
			"radius":e.definition.radius,"next_tick":fx.at,"end_tick":fx.end})
	var result:Dictionary={"tick":tick,"hunters":hunters,"effects":effects,"result":String(sim.result),"faints":sim.faints,"monster":_monster_snapshot(sim.monster)}
	if mode=="field":
		result.merge({mode="field",phase="ended" if sim.result!=&"" else ("active" if field_started else "waiting"),world_id=String(world_id),combat_tick=sim.tick,creatures=[],targets={},party_size=party_size,members=[]})
		for id in members:
			var m:Dictionary=members[id]
			result.members.append({id=id,connected=m.connected,ready=m.ready,reserved_until=m.reserved_until})
		for id in sim.creatures:
			result.creatures.append({spawn=id,generation=sim.generations[id],respawn_at=sim.dead_until.get(id,-1),monster=_monster_snapshot(sim.creatures[id])})
		for id in members:
			var target:RefCounted=sim.target_for(sim.hunters[id])
			result.targets[str(id)]=target.entity_id if target.state!=&"dead" else 0
	return result

func _monster_snapshot(monster:RefCounted)->Dictionary:
	return {"max_hp":monster.max_hp,"id":String(monster.data.id),"hp":monster.hp,"pos":Protocol.pair(monster.pos),
		"facing":Protocol.pair(monster.facing),"state":String(monster.state),"attack":String(monster.attack),
		"telegraph":Protocol.wire_shape(monster.attack_shape()) if monster.state == &"windup" else {},
		"status_meters":monster.status_meters.duplicate(),"status_counts":monster.status_counts.duplicate(),
		"status_until":monster.status_until.duplicate(),"regrow_at":monster.regrow_at,
			"broken":monster.broken.duplicate(),"part_taken":monster.part_taken.duplicate(),"state_until":monster.state_until,
			"aware":monster.aware,"rage":monster.is_enraged(sim.tick)}

## A party visit to Thornveil Barrow: the field session on the barrow world with its non-respawning DungeonSim.
func barrow()->bool:
	return mode=="field" and world_id==Dungeon.WORLD

