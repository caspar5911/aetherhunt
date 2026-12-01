extends RefCounted

const Sword := preload("res://content/sword_and_shield.gd")
const Staff := preload("res://content/aether_staff.gd")
const Beast := preload("res://content/bristleback.gd")
const Golem := preload("res://content/moss_golem.gd")

static func weapon(id: String) -> Dictionary:
	match id:
		"sword_and_shield": return Sword.DATA.duplicate(true)
		"aether_staff": return Staff.definition()
	return {}

static func monster(id: String) -> Dictionary:
	match id:
		"bristleback": return Beast.DATA.duplicate(true)
		"moss_golem": return Golem.definition()
	return {}

static func validate() -> Array:
	var issues := Beast.problems()
	for id in ["sword_and_shield","aether_staff"]:
		issues.append_array(weapon_errors(weapon(id)))
	for id in ["bristleback","moss_golem"]:
		issues.append_array(monster_errors(monster(id)))
	return issues

static func weapon_errors(d: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not d.has_all(["id","name","geometry","chain","cleave","shield_charge","ultimate","dodge","guard"]) or not d.chain is Array or d.chain.is_empty():
		return ["incomplete weapon definition"]
	if not _numbers(d,["hunter_hp","chain_reset","perfect_window","resolve_max","resolve_bonus","downed_time","faints_allowed"]):
		return ["invalid hunter tuning"]
	if not _numbers(d.dodge,["charges","recharge","invulnerable"]) or not _numbers(d.guard,["block_ratio","front_dot","knockback_scale","move_scale"]):
		return ["invalid defense"]
	if not _numbers(d.ultimate,["aether_max","per_damage","per_perfect","per_break","leap_max"]) or not _numbers(d.cleave,["cooldown","windup"]) or not _numbers(d.shield_charge,["cooldown"]):
		return ["incomplete weapon definition"]
	for entry in d.chain + [d.cleave,d.shield_charge,d.ultimate]:
		if not entry is Dictionary or not _numbers(entry,["radius","damage","recovery"]) or not entry.has("stagger"):
			errors.append("invalid move")
			continue
		var family := String(entry.get("family","melee"))
		var required: Array = {"melee":[],"projectile":["speed","distance"],"field":["interval_ticks","duration_ticks","distance"],
			"pierce":["distance"],"delayed":["delay_ticks"]}.get(family,[])
		if family not in ["melee","projectile","field","pierce","delayed"]:
			errors.append("unknown move family " + family)
		for key in required:
			if not _positive(entry.get(key)):
				errors.append("invalid %s on %s" % [key,d.id])
		if entry.has("status") and (not preload("res://content/status_rules.gd").DATA.has(entry.status) or not _positive(entry.get("buildup"))):
			errors.append("invalid status reference")
	return errors

static func monster_errors(d: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not d.has_all(["id","name","geometry","parts","attacks","hp","stagger_threshold"]):
		return ["incomplete species definition"]
	if not d.parts is Array or d.parts.is_empty() or not d.attacks is Dictionary or d.attacks.is_empty():
		return ["missing species parts or attacks"]
	if not _numbers(d,["hp","stagger_threshold","body_radius","walk_speed","turn_rate","notice_range","aware_range","notice_roar","stagger_time","rage_threshold","rage_time","rage_speed","exhausted_time"]):
		return ["invalid species tuning"]
	var parts := {}
	for part in d.parts:
		if not part is Dictionary or not part.has_all(["id","radius","mult","local","break_damage"]) or not part.local is Vector2:
			errors.append("incomplete part")
			continue
		if parts.has(part.id) or not _positive(part.radius) or not _positive(part.mult):
			errors.append("invalid part")
		parts[part.id] = true
	for plate in d.get("plates",[]):
		if not parts.has(plate) or not parts.has(d.get("core")):
			errors.append("invalid plate/core reference")
	for attack in d.attacks.values():
		if not attack is Dictionary or not attack.has_all(["shape","windup","recovery","active","damage","knockback","range_min","range_max","weight"]):
			errors.append("incomplete attack")
			continue
		if attack.shape not in [&"sector",&"lane",&"ray",&"regrow",&"circle",&"target_circle"] or attack.windup < 0.5 or not _positive(attack.recovery):
			errors.append("invalid attack")
	return errors

static func _positive(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value > 0

static func _numbers(d: Variant,keys: Array) -> bool:
	if not d is Dictionary:
		return false
	for key in keys:
		if not _positive(d.get(key)):
			return false
	return true
