extends RefCounted
## The Sporeling, a fungal tyrant (Forest family): the sixth big monster. Data only; tuning is done here.
## Times are in seconds (the simulation converts to ticks), distances in metres, parts in the monster's local frame
## (x = right, y = forward). A squat tank that belts out spore clouds to zone hunters, slams its cap on anyone
## close, and lobs a spore gob at whoever hides farthest.

const DATA := {
	id = &"sporeling",
	name = "Sporeling", geometry = &"wyvern",
	hp = 3600,
	body_radius = 1.7,
	walk_speed = 3.4, # (deceptively quick for its bulk: kiting it is work)
	turn_rate = 2.8,
	notice_range = 20.0,
	aware_range = 11.0,
	notice_roar = 1.4,
	stagger_threshold = 420.0, # (a heavy body: harder to stagger)
	stagger_time = 2.3,
	rage_threshold = 950.0,
	rage_time = 20.0,
	rage_speed = 1.2,
	exhausted_time = 3.0,
	between_attacks = [0.35, 0.8],
	parts = [
		{id = &"cap", local = Vector2(0.0, 1.6), radius = 1.1, mult = 1.25, break_damage = 500.0},
		{id = &"frills", local = Vector2(0.0, 0.2), radius = 1.5, mult = 0.85, break_damage = 560.0},
		{id = &"body", local = Vector2(0.0, -1.2), radius = 1.4, mult = 1.0, break_damage = 0.0},
	],
	attacks = {
		# Cap Slam: it rears back (the tell), then slams the cap down in a wide front arc.
		slam = {windup = 0.85, active = 0.2, recovery = 1.15, damage = 44, knockback = 5.5,
			shape = &"sector", radius = 4.2, radius_broken = 4.2, half_angle_deg = 70.0, range_min = 0.0, range_max = 4.5,
			front_only = true, weight = 3.0},
		# Spore Cloud: it belches (the tell), then a lingering cloud chills (slows) anyone standing in it.
		spores = {shape = &"target_circle", target = &"farthest", radius = 2.8, active = 0.2, windup = 1.2,
			recovery = 1.0, damage = 12, knockback = 0.0, duration_ticks = 210, interval_ticks = 35,
			cooldown = 8.0, status = &"chill", buildup = 25, range_min = 5, range_max = 18, weight = 2.5},
		# Gob Lob: a heavy spore gob at the hunted hunter's feet (reaches past a kiting rifle).
		lob = {shape = &"target_circle", radius = 2.2, active = 0.2, windup = 0.95,
			recovery = 0.9, damage = 40, knockback = 3.5, range_min = 3, range_max = 16.5, weight = 3.0},
	},
}


## Every rule the data must keep (also checked by tests/unit/test_content.gd).
static func problems() -> Array[String]:
	var out: Array[String] = []
	var d: Dictionary = DATA
	for k in [&"id", &"hp", &"parts", &"attacks", &"stagger_threshold", &"rage_threshold"]:
		if not d.has(k):
			out.append("missing %s" % k)
	var seen := {}
	for p in d.parts:
		if seen.has(p.id):
			out.append("duplicate part %s" % p.id)
		seen[p.id] = true
		if float(p.radius) <= 0.0 or float(p.mult) <= 0.0:
			out.append("part %s needs a radius and a multiplier" % p.id)
	for name in d.attacks:
		var a: Dictionary = d.attacks[name]
		if float(a.windup) < 0.5:
			out.append("%s: wind-up %.2f s is under 0.5 s (unreadable)" % [name, a.windup])
		if float(a.recovery) <= 0.0:
			out.append("%s: no recovery window (nothing to punish)" % name)
		if int(a.damage) <= 0:
			out.append("%s: no damage" % name)
	return out
