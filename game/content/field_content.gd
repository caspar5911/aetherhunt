extends RefCounted
## Ordinary field encounters share the authored monsters, scaled hit geometry and readable attack timing.
const SPECIES := ["bristleback","bogfrog","sporeling","gloomling","emberwing"]
const SCALE := 0.55
const RESPAWN_TICKS := 1800
const SPAWNS := [
	{id=1,species="bristleback",pos=Vector2(4,22)},
	{id=2,species="bristleback",pos=Vector2(-4,6)},
	{id=3,species="bogfrog",pos=Vector2(8,5)},
	{id=4,species="sporeling",pos=Vector2(-30,-12)},
	{id=5,species="bogfrog",pos=Vector2(27,-18)},
	{id=6,species="sporeling",pos=Vector2(2,-43)},
]
## Ember Ridge (level 4+): its own spawn ids, so a saved defeat names its field. Tougher, and worth more experience.
const RIDGE_MIN_LEVEL := 4
const RIDGE_SPAWNS := [
	{id=11,species="gloomling",pos=Vector2(-6,12),min_level=4,xp=30},
	{id=12,species="emberwing",pos=Vector2(8,2),min_level=4,xp=30},
	{id=13,species="gloomling",pos=Vector2(-32,-14),min_level=4,xp=30},
	{id=14,species="emberwing",pos=Vector2(30,-16),min_level=4,xp=30},
	{id=15,species="gloomling",pos=Vector2(-4,-40),min_level=4,xp=30},
	{id=16,species="emberwing",pos=Vector2(6,-46),min_level=4,xp=30},
]
## Field monster toughness by species (hp, and attack damage as a share of the species' base damage).
const TUNING := {gloomling={hp=160.0,damage=0.45},emberwing={hp=150.0,damage=0.45}}

## The spawn table of a field world ([] when it is not a field).
static func spawns_for(world_id: StringName) -> Array:
	match world_id:
		&"emerald_forest":return SPAWNS
		&"ember_ridge":return RIDGE_SPAWNS
	return []

## The adventurer level a field world needs.
static func min_level(world_id: StringName) -> int:
	return RIDGE_MIN_LEVEL if world_id == &"ember_ridge" else 0

static func spawn(id: int) -> Dictionary:
	for entry in SPAWNS+RIDGE_SPAWNS:
		if int(entry.id)==id:return entry.duplicate(true)
	return {}

static func apply(base: Dictionary) -> Dictionary:
	if String(base.get("id","")) not in SPECIES:return {}
	var out := base.duplicate(true)
	out.name={bristleback="Bristleling",bogfrog="Brookfrog",sporeling="Moss Sprout",gloomling="Gloomkit",emberwing="Cinderwing"}[String(base.id)]
	out.tier="field"
	out.visual_scale=SCALE
	out.geometry_scale=SCALE
	var tuning:Dictionary=TUNING.get(String(base.id),{hp=100.0,damage=0.35})
	out.hp=float(tuning.hp)
	out.body_radius=float(base.body_radius)*SCALE
	out.stagger_threshold=maxf(25.0,float(base.stagger_threshold)*0.25)
	out.flee_at=0.0
	out.notice_range=7.0
	out.aware_range=13.0
	out.erase("rage_triple_charge")
	for part in out.parts:
		part.local=(part.local as Vector2)*SCALE
		part.radius=float(part.radius)*SCALE
		part.break_damage=0.0
	for attack in out.attacks.values():
		attack.damage=float(attack.damage)*float(tuning.damage)
		for key in ["radius","radius_broken","half_width","range_min","range_max"]:
			if attack.has(key):attack[key]=float(attack[key])*SCALE
	return out
