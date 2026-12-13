extends RefCounted

const VERSION := "8" # (8: hunters carry their refused presses)
const CONTENT_VERSION := "combat-2+"+preload("res://content/progression_content.gd").VERSION+"+gear-1"
const MAX_BYTES := 1024
const ACTIONS := ["","attack","skill_1","skill_2","dodge","ultimate"]

static func keys_exact(value: Dictionary, fields: Array) -> bool:
	return value.size() == fields.size() and value.has_all(fields)

static func number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

static func unit(value: Variant) -> bool:
	if not value is Array or value.size() != 2 or not number(value[0]) or not number(value[1]):
		return false
	return Vector2(value[0],value[1]).length_squared() <= 1.000001

static func valid_command(c: Dictionary) -> bool:
	var fields := ["seq","move","aim","action","guard","attack_held"]
	if c.has("revive"):
		fields.append("revive")
		if not c.revive is bool:
			return false
	if not keys_exact(c, fields):
		return false
	return number(c.seq) and c.seq >= 1 and c.seq <= 2147483647 and c.seq == floor(c.seq) \
		and unit(c.move) and unit(c.aim) and c.action is String and c.action in ACTIONS \
		and c.guard is bool and c.attack_held is bool

static func pair(v: Vector2) -> Array:
	return [v.x,v.y]

static func vector(a: Array) -> Vector2:
	return Vector2(a[0],a[1])

static func reject(reason: String) -> Dictionary:
	return {"ok":false, "reason":reason}

static func wire_shape(shape: Dictionary) -> Dictionary:
	var out := shape.duplicate()
	for key in shape:
		if shape[key] is Vector2:
			out[key] = pair(shape[key])
	if shape.has("arms"):
		out.arms = []
		for arm in shape.arms:
			out.arms.append(wire_shape(arm))
	return out

const MAX_SERVER_BYTES := 32768

static func integer(v: Variant, minimum: int = 0) -> bool:
	return number(v) and v >= minimum and v <= 2147483647 and v == floor(v)

static func point(v: Variant) -> bool:
	return v is Array and v.size() == 2 and number(v[0]) and number(v[1])

static func text_id(v: Variant) -> bool:
	return v is String and v.length() <= 80

static func numbers(d: Dictionary, fields: Array) -> bool:
	for field in fields:
		if not number(d.get(field)) or d[field] < 0:
			return false
	return true

static func valid_shape(s: Variant) -> bool:
	if not s is Dictionary:
		return false
	if s.is_empty():
		return true
	match s.get("kind"):
		"circle":
			return keys_exact(s,["kind","centre","radius"]) and point(s.centre) and numbers(s,["radius"])
		"sector":
			return keys_exact(s,["kind","centre","facing","radius","half_angle"]) and point(s.centre) and unit(s.facing) and numbers(s,["radius","half_angle"])
		"lane":
			return keys_exact(s,["kind","start","facing","length","half_width"]) and point(s.start) and unit(s.facing) and numbers(s,["length","half_width"])
		"cross":
			if not keys_exact(s,["kind","centre","arms"]) or not point(s.centre) or not s.arms is Array or s.arms.size() != 4:
				return false
			for arm in s.arms:
				if not arm is Dictionary or arm.get("kind") != "lane" or not valid_shape(arm):
					return false
			return true
	return false

static func valid_snapshot(s: Variant) -> bool:
	if s is Dictionary and s.has("mode"):return valid_field_snapshot(s)
	var gear_recipes := preload("res://content/progression_content.gd").recipes()
	if not s is Dictionary or not keys_exact(s,["tick","hunters","effects","result","faints","monster"]):
		return false
	if not integer(s.tick) or not integer(s.faints) or s.result not in ["","won","failed"]:
		return false
	if not s.hunters is Array or s.hunters.size() > 4 or not s.effects is Array or s.effects.size() > 128:
		return false
	var seen := {}
	for h in s.hunters:
		if not h is Dictionary or not keys_exact(h,["id","pos","facing","hp","max_hp","weapon_id","gear","state","guard","aether","ack","denied","revive_since","downed_until","dodges","shield","cleave_cd","charge_cd","move","motion"]):
			return false
		if not h.denied is Dictionary or not keys_exact(h.denied,["n","action","reason"]) or not integer(h.denied.n) \
				or not text_id(h.denied.action) or not text_id(h.denied.reason):
			return false
		if not integer(h.id,1) or seen.has(h.id) or not point(h.pos) or not unit(h.facing) or not h.guard is bool:
			return false
		if not numbers(h,["hp","max_hp","aether","shield","cleave_cd","charge_cd"]) or not integer(h.ack) or not integer(h.dodges) or not integer(h.revive_since,-1) or not integer(h.downed_until,-1):
			return false
		if not text_id(h.move) or not text_id(h.weapon_id) or not text_id(h.state):
			return false
		if not valid_motion(h.motion) or (h.state=="dash" and (h.motion.dash_time<=0 or h.motion.dash<=0)):return false
		if not preload("res://simulation/gear_identity.gd").valid(h.gear,h.weapon_id,gear_recipes):return false
		seen[h.id] = true
	for fx in s.effects:
		if not fx is Dictionary or not keys_exact(fx,["family","hunter","move","cast","pos","radius","next_tick","end_tick"]):
			return false
		if fx.family not in ["projectile","field","delayed"] or not integer(fx.hunter,1) or not text_id(fx.move) or not text_id(fx.cast) or not point(fx.pos) or not numbers(fx,["radius"]) or not integer(fx.next_tick) or not integer(fx.end_tick):
			return false
	var m: Variant = s.monster
	return valid_monster(m)

static func valid_monster(m:Variant)->bool:
	if not m is Dictionary or not keys_exact(m,["max_hp","id","hp","pos","facing","state","attack","telegraph","status_meters","status_counts","status_until","regrow_at","broken","part_taken","state_until","aware","rage"]):
		return false
	if not m.aware is bool or not m.rage is bool:return false
	if not numbers(m,["hp","max_hp"]) or not point(m.pos) or not unit(m.facing) or not text_id(m.id) or not text_id(m.state) or not text_id(m.attack) or not valid_shape(m.telegraph):
		return false
	if not integer(m.regrow_at,-1) or not integer(m.state_until):
		return false
	for key in ["status_meters","status_counts","status_until","broken","part_taken"]:
		var values: Variant = m[key]
		if not values is Dictionary or values.size() > 32:
			return false
		for id in values:
			if not text_id(id):
				return false
			if key == "broken":
				if not values[id] is bool:
					return false
			elif not number(values[id]) or values[id] < 0:
				return false
	return true

static func valid_motion(m:Variant)->bool:
	if not m is Dictionary or not keys_exact(m,["until","step","facing","dash","dash_time","resolve","shield_until","invulnerable_until","dodge_start","dodge","dodge_until","impulse"]):return false
	return integer(m.until) and integer(m.step) and m.step<=2 and unit(m.facing) and numbers(m,["dash","dash_time"]) and integer(m.resolve) and integer(m.shield_until,-1) and integer(m.invulnerable_until,-1) and integer(m.dodge_start,-10000) and point(m.dodge) and integer(m.dodge_until) and point(m.impulse)

static func valid_field_snapshot(s:Dictionary)->bool:
	var fields:=["tick","hunters","effects","result","faints","monster","mode","phase","world_id","combat_tick","creatures","targets","party_size","members"]
	if not keys_exact(s,fields) or s.mode!="field" or s.world_id not in ["emerald_forest","ember_ridge","thornveil_barrow"] or s.phase not in ["waiting","active","ended"]:return false
	# (the barrow: nine Barrow monsters that never respawn, the Warden as spawn 100 once they are all down, and a win)
	var barrow:bool=s.world_id=="thornveil_barrow"
	if not integer(s.combat_tick) or not integer(s.tick) or s.combat_tick>s.tick:return false
	if s.phase=="waiting" and (s.combat_tick!=0 or s.result!=""):return false
	if s.phase=="active" and s.result!="":return false
	if s.phase=="ended" and s.result not in (["failed","won"] if barrow else ["failed"]):return false
	if not s.creatures is Array or (s.creatures.size() not in [9,10] if barrow else s.creatures.size()!=6) or not s.targets is Dictionary or not s.effects is Array or s.effects.size()>32:return false
	if not integer(s.party_size,1) or s.party_size>4 or not s.members is Array or s.members.size()>s.party_size:return false
	var base:=s.duplicate()
	for key in ["mode","phase","world_id","combat_tick","creatures","targets","party_size","members"]:base.erase(key)
	if not valid_snapshot(base):return false
	if s.members.size()!=s.hunters.size():return false
	var member_ids:={}
	for member in s.members:
		if not member is Dictionary or not keys_exact(member,["id","connected","ready","reserved_until"]):return false
		if not integer(member.id,1) or member_ids.has(int(member.id)) or not member.connected is bool or not member.ready is bool or not integer(member.reserved_until,-1):return false
		if member.connected:
			if member.reserved_until!=-1:return false
		elif member.reserved_until<=s.tick or member.reserved_until>s.tick+1800 or (s.phase=="waiting" and member.ready):return false
		if s.phase!="waiting" and not member.ready:return false
		member_ids[int(member.id)]=member
	for h in s.hunters:
		if not member_ids.has(int(h.id)):return false
		if h.state not in ["idle","windup","recover","dash","flinch","downed"]:return false
		var kit:=preload("res://content/content_registry.gd").weapon(h.weapon_id)
		if kit.is_empty() or h.move not in ["","chain",String(kit.cleave.get("id","cleave")),String(kit.shield_charge.get("id","shield_charge")),String(kit.ultimate.get("id","bulwark_slam"))]:return false
	if s.phase=="waiting" and s.members.size()==s.party_size and s.members.all(func(m):return m.ready):return false
	if s.targets.size()!=s.hunters.size():return false
	for h in s.hunters:
		var key:=str(int(h.id))
		if not s.targets.has(key) or not integer(s.targets[key]):return false
	var seen:={}
	for creature in s.creatures:
		if not creature is Dictionary or not keys_exact(creature,["spawn","generation","respawn_at","monster"]):return false
		if not integer(creature.spawn,1) or seen.has(creature.spawn) or not integer(creature.generation,1) or not integer(creature.respawn_at,-1):return false
		var definition:Dictionary=preload("res://content/dungeon_content.gd").spawn(int(creature.spawn)) if barrow else preload("res://content/field_content.gd").spawn(int(creature.spawn))
		if definition.is_empty() or not valid_monster(creature.monster) or creature.monster.id!=definition.species:return false
		if creature.monster.state not in ["idle","approach","windup","active","recover","staggered","exhausted","dead","roam","flee","resting"]:return false
		if creature.monster.max_hp<=0 or creature.monster.hp>creature.monster.max_hp or (creature.monster.hp==0)!=(creature.monster.state=="dead"):return false
		if creature.monster.state=="dead":
			if (creature.respawn_at!=-1) if barrow else (creature.respawn_at<s.combat_tick):return false
		elif creature.respawn_at!=-1:return false
		seen[creature.spawn]=creature
	for target in s.targets.values():
		if int(target)>0 and (not seen.has(target) or seen[target].monster.state=="dead"):return false
	if barrow and seen.has(100.0 if seen.keys().any(func(k):return k is float) else 100):
		if seen.values().any(func(c):return int(c.spawn)!=100 and c.monster.state!="dead"):return false # (the Warden wakes only after the chambers are cleared)
	if barrow and s.creatures.size()==10 and not s.creatures.any(func(c):return int(c.spawn)==100):return false
	return JSON.stringify(s).to_utf8_buffer().size()<=MAX_SERVER_BYTES
