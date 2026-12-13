extends RefCounted

const Sword := preload("res://content/sword_and_shield.gd")
const Staff := preload("res://content/aether_staff.gd")
const Rifle := preload("res://content/marksman.gd")
const Hammer := preload("res://content/crusher.gd")
const Beast := preload("res://content/bristleback.gd")
const Golem := preload("res://content/moss_golem.gd")
const Frog := preload("res://content/bogfrog.gd")
const Imp := preload("res://content/gloomling.gd")
const Wyvern := preload("res://content/emberwing.gd")
const Shroom := preload("res://content/sporeling.gd")
const Tiers := preload("res://content/monster_tiers.gd")

const SPECIES := ["bristleback", "moss_golem", "bogfrog", "gloomling", "emberwing", "sporeling"]
## Wins needed before a tier may be hunted ("" = always open).
const TIER_GATES := {"": 0, "alpha": 1, "elder": 5,"field":0,"dungeon":0}
const WEAPON_IDS := ["sword_and_shield", "aether_staff", "marksman", "crusher"]

static func weapon(id: String) -> Dictionary:
	match id:
		"sword_and_shield": return Sword.DATA.duplicate(true)
		"aether_staff": return Staff.definition()
		"marksman": return Rifle.definition()
		"crusher": return Hammer.definition()
	return {}

static func monster(id: String, tier: String = "") -> Dictionary:
	var base: Dictionary = {}
	match id:
		"bristleback": base = Beast.DATA.duplicate(true)
		"moss_golem": base = Golem.definition()
		"bogfrog": base = Frog.DATA.duplicate(true)
		"gloomling": base = Imp.DATA.duplicate(true)
		"emberwing": base = Wyvern.DATA.duplicate(true)
		"sporeling": base = Shroom.DATA.duplicate(true)
	return Tiers.apply(base, tier)

static func validate() -> Array:
	var issues: Array = Beast.problems()
	issues.append_array(Frog.problems())
	issues.append_array(Imp.problems())
	issues.append_array(Wyvern.problems())
	issues.append_array(Shroom.problems())
	for id in WEAPON_IDS:
		issues.append_array(weapon_errors(weapon(id)))
	for id in SPECIES:
		for tier in Tiers.TIERS:
			if tier in ["field","barrow"] and id not in preload("res://content/field_content.gd").SPECIES:continue
			if tier=="dungeon" and id!=preload("res://content/dungeon_content.gd").BOSS_SPECIES:continue
			var d: Dictionary = monster(id, tier)
			issues.append_array(monster_errors(d))
			issues.append_array(Tiers.errors(d))
	return issues

static func weapon_errors(d: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not d.has_all(["id","name","geometry","chain","cleave","shield_charge","ultimate","dodge","guard"]) or not _id(d.id) or not _id(d.geometry) or not d.chain is Array or d.chain.is_empty():
		return ["incomplete weapon definition"]
	if not _numbers(d,["hunter_hp","chain_reset","perfect_window","resolve_max","resolve_bonus","downed_time","faints_allowed"]):
		return ["invalid hunter tuning"]
	if not _numbers(d.dodge,["charges","recharge","invulnerable"]) or not _numbers(d.guard,["block_ratio","front_dot","knockback_scale","move_scale"]):
		return ["invalid defense"]
	if not d.name is String or not _id(d.geometry):
		return ["invalid weapon presentation"]
	if not _numbers(d.ultimate,["aether_max","per_damage","per_perfect","per_break","leap_max"]) or not _numbers(d.cleave,["cooldown","windup"]) or not _numbers(d.shield_charge,["cooldown"]):
		return ["incomplete weapon definition"]
	for step in d.chain:
		if not _numbers(step,["windup"]) or step.get("family",&"melee") not in [&"melee",&"projectile"]:
			errors.append("chain step requires windup")
	if d.cleave.get("family",&"melee") not in [&"melee",&"field"] or d.shield_charge.get("family",&"melee") not in [&"melee",&"pierce"] or d.ultimate.get("family",&"melee") not in [&"melee",&"delayed"]:
		errors.append("unsupported effect for weapon slot")
	if d.shield_charge.has("dash_time"):
		if not _numbers(d.shield_charge,["dash_time","dash"]):
			errors.append("invalid dash distance or duration")
	elif not _numbers(d.shield_charge,["windup"]):
		errors.append("second skill requires windup or dash")
	if d.ultimate.get("family") != &"delayed" and not _numbers(d.ultimate,["leap_time","shield","shield_time"]):
		errors.append("incomplete leap ultimate")
	for entry in d.chain + [d.cleave,d.shield_charge,d.ultimate]:
		if not entry is Dictionary or not _numbers(entry,["radius","damage","recovery"]) or not _nonnegative(entry.get("stagger")):
			errors.append("invalid move")
			continue
		if not _id(entry.get("family","melee")):
			errors.append("invalid move family")
			continue
		var family := String(entry.get("family","melee"))
		var required: Array = {"melee":[],"projectile":["speed","distance"],"field":["interval_ticks","duration_ticks","distance"],
			"pierce":["distance"],"delayed":["delay_ticks"]}.get(family,[])
		if family not in ["melee","projectile","field","pierce","delayed"]:
			errors.append("unknown move family " + family)
		for key in required:
			if not _positive(entry.get(key)):
				errors.append("invalid %s on %s" % [key,d.id])
		if entry.has("half_angle_deg") and not _positive(entry.half_angle_deg):
			errors.append("invalid sector angle")
		if entry.has("status") and (not _id(entry.status) or not preload("res://content/status_rules.gd").DATA.has(entry.status) or not _positive(entry.get("buildup"))):
			errors.append("invalid status reference")
	return errors

static func tier_errors(d: Dictionary) -> Array[String]:
	return Tiers.errors(d)

static func monster_errors(d: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not d.has_all(["id","name","geometry","parts","attacks","hp","stagger_threshold"]):
		return ["incomplete species definition"]
	if not _id(d.id) or not _id(d.geometry) or not d.name is String:
		return ["invalid species presentation"]
	if not d.get("between_attacks") is Array or d.between_attacks.size() != 2 or not _nonnegative(d.between_attacks[0]) or not _nonnegative(d.between_attacks[1]) or d.between_attacks[1] < d.between_attacks[0]:
		return ["invalid rest window"]
	if not d.parts is Array or d.parts.is_empty() or not d.attacks is Dictionary or d.attacks.is_empty():
		return ["missing species parts or attacks"]
	if not _numbers(d,["hp","stagger_threshold","body_radius","walk_speed","turn_rate","notice_range","aware_range","notice_roar","stagger_time","rage_threshold","rage_time","rage_speed","exhausted_time"]):
		return ["invalid species tuning"]
	var parts := {}
	for part in d.parts:
		if not part is Dictionary or not part.has_all(["id","radius","mult","local","break_damage"]) or not part.local is Vector2:
			errors.append("incomplete part")
			continue
		if not _id(part.id) or not part.local.is_finite() or not _nonnegative(part.break_damage) or parts.has(part.id) or not _positive(part.radius) or not _positive(part.mult):
			errors.append("invalid part")
		parts[part.id] = true
	if d.has("plates") or d.has("core") or d.has("regrow_ticks"):
		if not d.get("plates") is Array or d.plates.is_empty() or not _positive(d.get("regrow_ticks")) or not d.attacks.get("regrowth") is Dictionary or d.attacks.regrowth.get("shape") != &"regrow":
			return ["incomplete regrowth references"]
	if d.has("rage_triple_charge") and (not _numbers(d.rage_triple_charge,["charges","windup_between","weight"]) or not d.attacks.get("charge") is Dictionary or d.attacks.charge.get("shape") != &"lane"):
		return ["incomplete rage charge references"]
	for plate in d.get("plates",[]):
		if not parts.has(plate) or not parts.has(d.get("core")):
			errors.append("invalid plate/core reference")
	if d.attacks.has("charge") and (not d.attacks.charge is Dictionary or d.attacks.charge.get("shape") != &"lane"):
		errors.append("charge requires lane geometry")
	for attack in d.attacks.values():
		if not attack is Dictionary or not attack.has_all(["shape","windup","recovery","active","damage","knockback","range_min","range_max","weight"]):
			errors.append("incomplete attack")
			continue
		if not _numbers(attack,["windup","recovery","active"]) or not _nonnegative(attack.damage) or not _nonnegative(attack.knockback) or not _nonnegative(attack.range_min) or not _nonnegative(attack.range_max) or not _nonnegative(attack.weight):
			errors.append("invalid attack numbers")
			continue
		if attack.shape == &"regrow" and not d.has("plates"):
			errors.append("regrowth needs plate references")
		if attack.get("target","") not in ["","farthest"]:
			errors.append("unknown target selector")
		match attack.shape:
			&"ray", &"lane":
				if not _numbers(attack,["half_width","speed"]):
					errors.append("incomplete lane geometry")
			&"sector":
				if not _numbers(attack,["radius","half_angle_deg","radius_broken"]):
					errors.append("incomplete sector geometry")
			&"circle", &"regrow", &"target_circle":
				if not _numbers(attack,["radius"]):
					errors.append("incomplete circle geometry")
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

static func _nonnegative(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= 0

static func _id(value: Variant) -> bool:
	return (value is String or value is StringName) and not String(value).is_empty()
