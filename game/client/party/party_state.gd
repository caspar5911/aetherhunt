extends RefCounted
## Read-only authority state consumed by presentation. No combat tick, rewards or persistence.
const Protocol:=preload("res://network/protocol.gd")
const Registry:=preload("res://content/content_registry.gd")
const Combat:=preload("res://simulation/hunter_combat.gd")
const Monster:=preload("res://client/party/party_monster.gd")
var world:RefCounted=preload("res://content/worlds.gd").make(&"emerald_forest")
var world_id:=&"emerald_forest" # (the snapshot names the world; the barrow is built from content like the forest)
var hunters:Dictionary={}
var creatures:Dictionary={}
var generations:Dictionary={}
var members:Dictionary={}
var targets:Dictionary={}
var effects:Array=[]
var events:Array=[]
var monster:RefCounted
var tick:=0
var authority_tick:=-1
var phase:="waiting"
var result:=&""
var faints:=0
var faints_allowed:=3
var local_actor:=0
var party_size:=1
var _previous:Dictionary={}
var _motion:Dictionary={}

static func _shape(wire:Dictionary)->Dictionary:
	var shape:=wire.duplicate(true)
	for key in ["centre","start","facing"]:
		if shape.has(key):shape[key]=Protocol.vector(shape[key])
	if shape.has("arms"):
		shape.arms=shape.arms.map(func(arm):return _shape(arm))
	return shape

func _move(h:RefCounted,name:String,metadata:Dictionary)->Dictionary:
	var definition:Dictionary={}
	if name=="chain":definition=h.kit.chain[int(metadata.step)].duplicate(true)
	else:
		for entry in [h.kit.cleave,h.kit.shield_charge,h.kit.ultimate]:
			if String(entry.get("id",""))==name:definition=entry.duplicate(true)
	definition.merge({name=StringName(name),step=int(metadata.step),facing=Protocol.vector(metadata.facing),dash=float(metadata.dash),dash_time=float(metadata.dash_time)},true)
	return definition

func apply_snapshot(state:Dictionary,actor:int,progress:Dictionary={})->bool:
	if not Protocol.valid_snapshot(state) or state.get("mode")!="field" or int(state.tick)<=authority_tick:return false
	if not progress.is_empty() and not preload("res://simulation/progression_rules.gd").valid_view(progress):return false
	if StringName(state.world_id)!=world_id:
		var built:RefCounted=preload("res://content/worlds.gd").make(StringName(state.world_id))
		if built==null:return false
		world=built;world_id=StringName(state.world_id)
		creatures.clear();generations.clear()
	events=[];local_actor=actor;phase=state.phase;tick=int(state.combat_tick)
	authority_tick=int(state.tick);result=StringName(state.result);faints=int(state.faints);party_size=int(state.party_size)
	members.clear();targets=state.targets.duplicate(true)
	for member in state.members:members[int(member.id)]=member.duplicate(true)
	var seen:Dictionary={}
	for entry in state.hunters:
		var id:=int(entry.id);seen[id]=true
		var existing:RefCounted=hunters.get(id)
		var old_state:StringName=existing.state if existing!=null else &""
		var old_until:int=existing.state_until if existing!=null else -1
		var old_hp:float=existing.hp if existing!=null else entry.hp
		var old_dodge:int=existing.dodge_start if existing!=null else -1000
		var h:RefCounted=existing
		if h==null or String(h.kit.id)!=entry.weapon_id:
			var kit:Dictionary=preload("res://simulation/progression_rules.gd").resolve(progress,entry.weapon_id) if id==actor and not progress.is_empty() else Registry.weapon(entry.weapon_id)
			kit.gear=entry.gear.duplicate(true)
			h=Combat.new(kit,id);hunters[id]=h
		_previous[id]=h.pos if existing!=null else Protocol.vector(entry.pos)
		h.pos=Protocol.vector(entry.pos);h.facing=Protocol.vector(entry.facing);h.hp=float(entry.hp);h.max_hp=float(entry.max_hp)
		h.state=StringName(entry.state);h.state_until=int(entry.motion.until);h.move=_move(h,entry.move,entry.motion)
		h.guarding=entry.guard;h.aether=float(entry.aether);h.downed_until=int(entry.downed_until)
		h.dodges.charges=int(entry.dodges);h.shield_hp=float(entry.shield);h.resolve=int(entry.motion.resolve)
		h.cleave_cd.remaining=float(entry.cleave_cd);h.charge_cd.remaining=float(entry.charge_cd)
		h.shield_until=int(entry.motion.shield_until);h.invulnerable_until=int(entry.motion.invulnerable_until);h.dodge_start=int(entry.motion.dodge_start)
		_motion[id]=entry.motion.duplicate(true)
		if h.state in [&"windup",&"dash",&"recover"] and (h.state!=old_state or h.state_until!=old_until):
			if h.state!=&"recover" or old_state not in [&"windup",&"dash"]:events.append({type=&"move_started",hunter=id,move=StringName(entry.move),step=int(entry.motion.step)})
			if h.state==&"recover":events.append({type=&"strike",hunter=id,move=StringName(entry.move)})
		if h.dodge_start>old_dodge:events.append({type=&"dodged_start",hunter=id})
		if h.hp<old_hp:events.append({type=&"hit",hunter=id,damage=old_hp-h.hp,knockback=Vector2.ZERO})
		if h.state==&"downed" and old_state!=&"downed":events.append({type=&"downed",hunter=id})
	for id in hunters.keys():
		if not seen.has(id):hunters.erase(id);_previous.erase(id);_motion.erase(id)
	for entry in state.creatures:
		var id:=int(entry.spawn);var wire:Dictionary=entry.monster
		var foe:RefCounted=creatures.get(id)
		var fresh:bool=foe==null or int(generations.get(id,0))!=int(entry.generation)
		if fresh:
			var tier:String=String(preload("res://content/dungeon_content.gd").spawn(id).get("tier","")) if world_id==&"thornveil_barrow" else "field"
			foe=Monster.new(Registry.monster(wire.id,tier),1,Protocol.vector(wire.pos))
			foe.entity_id=id;foe.world=world;creatures[id]=foe;generations[id]=int(entry.generation)
		var old_state:StringName=foe.state;var old_until:int=foe.state_until;var old_hp:float=float(wire.hp) if fresh else foe.hp
		foe.pos=Protocol.vector(wire.pos);foe.facing=Protocol.vector(wire.facing);foe.hp=float(wire.hp);foe.max_hp=float(wire.max_hp)
		foe.state=StringName(wire.state);foe.state_until=int(wire.state_until);foe.attack=StringName(wire.attack)
		foe.aware=wire.aware;foe.wire_rage=wire.rage;foe.wire_shape=_shape(wire.telegraph)
		for key in ["status_meters","status_counts","status_until","broken","part_taken"]:foe.set(key,wire[key].duplicate(true))
		foe.regrow_at=int(wire.regrow_at)
		if foe.state==&"windup" and (old_state!=foe.state or old_until!=foe.state_until):events.append({type=&"telegraph",spawn=id,attack=foe.attack,ticks=maxi(1,foe.state_until-tick)})
		if old_state==&"windup" and foe.state!=&"windup":events.append({type=&"attack_active",spawn=id})
		if foe.hp<old_hp:events.append({type=&"part_hit",spawn=id,damage=old_hp-foe.hp,part=&"body"})
		if not fresh and foe.state==&"dead" and old_state!=&"dead":events.append({type=&"monster_dead",spawn=id})
	monster=creatures.get(int(targets.get(str(actor),-1)),creatures.get(1,creatures.values()[0] if not creatures.is_empty() else null))
	effects=[]
	for effect in state.effects:
		var point:=Protocol.vector(effect.pos)
		effects.append({pos=point,at=int(effect.next_tick),end=int(effect.end_tick),strike={family=StringName(effect.family),hunter=int(effect.hunter),move=StringName(effect.move),cast=effect.cast,shape={kind=&"circle",centre=point,radius=float(effect.radius)},definition={radius=float(effect.radius)}}})
	return true

func opponents()->Array:return creatures.values()

func sample_hunter(id:int,alpha:float)->Vector2:
	return (_previous.get(id,hunters[id].pos) as Vector2).lerp(hunters[id].pos,clampf(alpha,0,1))

func predict_move(id:int,start:Vector2,stick:Vector2)->Vector2:
	if not hunters.has(id) or phase!="active" or not members[id].connected:return start
	var h:RefCounted=hunters[id]
	var velocity:Vector2=stick.limit_length(1)*5.5*h.move_scale()
	if h.state==&"dash":velocity=h.dash_velocity()
	if h.is_downed():velocity=Vector2.ZERO
	var blockers:Array=world.obstacles.duplicate()
	for foe in creatures.values():
		if foe.state!=&"dead":blockers.append({centre=foe.pos,radius=foe.data.body_radius})
	return world.sweep(start,velocity/60.0,.45,blockers)
