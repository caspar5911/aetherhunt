extends RefCounted
## Monster tier variants: the same species, tuned harder, as pure data transforms over a species definition
## (deterministic: the same species and tier always produce the same monster; no RNG, no nodes).
## A tier keeps the species id (progression, saves and the model table all key on it) and marks itself
## with `tier` plus a prefixed name and a `tint` for the view.

const WINDUP_MIN := 0.5 # (seconds: below this a tell is unreadable — tiers may not break it)

## tier -> its tuning. Empty string = the plain species ("standard" is accepted as its alias).
const TIERS := {
	"": {label = "Standard"},
	"field": {label="Field",prefix=""},
	"barrow": {label="Barrow",prefix="Barrow "},
	"dungeon": {label = "Dungeon", prefix = "Warden ", hp_mult = 0.8, stagger_mult = 0.8, damage_mult = 1.0,
		speed_mult = 1.0, windup_mult = 1.0, rest_mult = 1.0, rest_min = 0.3,
		tint = Color(0.42, 0.62, 0.48)},
	"alpha": {label = "Alpha", prefix = "Alpha ", hp_mult = 1.6, stagger_mult = 1.6, damage_mult = 1.25,
		speed_mult = 1.1, windup_mult = 0.85, rest_mult = 0.8, rest_min = 0.3,
		tint = Color(0.78, 0.42, 0.32)},
	"elder": {label = "Elder", prefix = "Elder ", hp_mult = 2.0, stagger_mult = 1.8, damage_mult = 1.5,
		speed_mult = 1.2, windup_mult = 0.75, rest_mult = 0.65, rest_min = 0.25,
		tint = Color(0.55, 0.38, 0.68)},
}
const ALIASES := {"standard": ""}
## Wins needed before the tier may be hunted (absent = open).
const TIER_GATES := {"alpha": 1, "elder": 5}


static func has(tier: String) -> bool:
	return TIERS.has(tier) or ALIASES.has(tier)


## A tiered copy of a species definition. An unknown tier yields {} (never a silent standard hunt).
static func apply(definition: Dictionary, tier: String) -> Dictionary:
	if ALIASES.has(tier):
		tier = String(ALIASES[tier])
	if not TIERS.has(tier) or definition.is_empty():
		return {}
	var t: Dictionary = TIERS[tier]
	if tier == "":
		return definition
	if tier == "field":
		return preload("res://content/field_content.gd").apply(definition)
	if tier == "barrow":
		return preload("res://content/dungeon_content.gd").apply(definition)
	var out: Dictionary = definition.duplicate(true)
	out.name = String(t.prefix) + String(definition.name)
	out.tier = tier
	out.hp = float(definition.hp) * float(t.hp_mult)
	out.stagger_threshold = float(definition.stagger_threshold) * float(t.stagger_mult)
	out.walk_speed = float(definition.walk_speed) * float(t.speed_mult)
	var rest: Array = definition.between_attacks.duplicate()
	rest[0] = maxf(float(rest[0]) * float(t.rest_mult), float(t.rest_min))
	rest[1] = maxf(float(rest[1]) * float(t.rest_mult), rest[0])
	out.between_attacks = rest
	var attacks := {}
	for name in definition.attacks:
		var a: Dictionary = (definition.attacks[name] as Dictionary).duplicate()
		a.damage = float(a.damage) * float(t.damage_mult)
		a.windup = maxf(float(a.windup) * float(t.windup_mult), WINDUP_MIN)
		attacks[name] = a
	out.attacks = attacks
	out.tint = t.tint
	return out


## Rules a tiered definition must keep (tests/unit/test_tiers.gd and Registry.validate check this).
static func errors(definition: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var tier: String = String(definition.get("tier", ""))
	if tier == "":
		return out
	if not TIERS.has(tier):
		out.append("unknown tier %s" % tier)
		return out
	var t: Dictionary = TIERS[tier]
	if not String(definition.name).begins_with(String(t.prefix)):
		out.append("%s: the name must say which tier it is" % tier)
	if float(definition.hp) <= 0.0:
		out.append("%s: no health" % tier)
	for name in definition.attacks:
		var windup: float = float((definition.attacks[name] as Dictionary).windup)
		if windup < WINDUP_MIN:
			out.append("%s %s: wind-up %.2f s is under %.2f s (unreadable)" % [tier, name, windup, WINDUP_MIN])
	return out
