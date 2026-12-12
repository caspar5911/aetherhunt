extends RefCounted
## Ordinary field encounters share the authored monsters, scaled hit geometry and readable attack timing.
const SPECIES := ["bristleback","bogfrog","sporeling"]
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

static func spawn(id: int) -> Dictionary:
	for entry in SPAWNS:
		if int(entry.id)==id:return entry.duplicate(true)
	return {}

static func apply(base: Dictionary) -> Dictionary:
	if String(base.get("id","")) not in SPECIES:return {}
	var out := base.duplicate(true)
	out.name={bristleback="Bristleling",bogfrog="Brookfrog",sporeling="Moss Sprout"}[String(base.id)]
	out.tier="field"
	out.visual_scale=SCALE
	out.geometry_scale=SCALE
	out.hp=100.0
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
		attack.damage=float(attack.damage)*0.35
		for key in ["radius","radius_broken","half_width","range_min","range_max"]:
			if attack.has(key):attack[key]=float(attack[key])*SCALE
	return out
