extends RefCounted
## The Emberwing, a flying wyvern (Spirit family): the fifth big monster. Data only; tuning is done here.
## Times are in seconds (the simulation converts to ticks), distances in metres, parts in the monster's local frame
## (x = right, y = forward). It never lands: it hovers out of reach, dives at hunters from range, and lobs fire at
## those who hide. In rage it dives twice more.

const DATA := {
	id = &"emberwing",
	name = "Emberwing", geometry = &"wyvern",
	hp = 3300,
	body_radius = 1.6, # (for pushing hunters and staying out of rocks)
	walk_speed = 3.4, # (a fast flyer)
	turn_rate = 3.2, # (radians per second while walking or winding up)
	notice_range = 22.0, # (once aware, it keeps chasing a hunter within this range)
	aware_range = 12.0, # (it grazes until a hunter comes this close, or hits it)
	notice_roar = 1.3, # (after noticing: a screech and a pause before its first move)
	stagger_threshold = 350.0, # (stagger damage to reach a stagger; the threshold grows 25% after each)
	stagger_time = 2.2,
	rage_threshold = 900.0, # (damage taken while calm before it enrages)
	rage_time = 20.0,
	rage_speed = 1.2, # (wind-ups and walking are faster in rage)
	exhausted_time = 3.5, # (after a rage dive chain it pants: free damage)
	between_attacks = [0.5, 1.1], # (a short pause after recovering, random within)
	parts = [
		{id = &"horns", local = Vector2(0.0, 2.4), radius = 0.7, mult = 1.3, break_damage = 460.0},
		{id = &"head", local = Vector2(0.0, 1.9), radius = 0.9, mult = 1.2, break_damage = 0.0},
		{id = &"wings", local = Vector2(0.0, 0.2), radius = 1.4, mult = 0.85, break_damage = 540.0},
		{id = &"body", local = Vector2(0.0, -1.2), radius = 1.3, mult = 1.0, break_damage = 0.0},
	],
	attacks = {
		# Dive: it rears back and shrieks (the tell), then dives at the hunter in a straight line (no homing):
		# a sideways dodge at the last moment always works. Chains twice more in rage.
		charge = {windup = 0.95, active = 1.0, recovery = 1.5, damage = 36, knockback = 7.5,
			shape = &"lane", speed = 16.0, half_width = 1.3, range_min = 6.0, range_max = 20.0, weight = 3.0},
		# Wing Slap: sweeps a wing back (the tell), then a wide arc in front.
		slap = {windup = 0.75, active = 0.2, recovery = 1.1, damage = 32, knockback = 4.5,
			shape = &"sector", radius = 4.4, radius_broken = 4.4, half_angle_deg = 65.0, range_min = 0.0, range_max = 4.7,
			front_only = true, weight = 3.0},
		# Fire Bomb: coughs a glowing gob (the tell), then lobs it at the farthest hunter's position.
		fire_bomb = {shape = &"target_circle", target = &"farthest", radius = 2.4, active = 0.2, windup = 1.4,
			recovery = 1.2, damage = 38, knockback = 4.0, range_min = 6, range_max = 19, weight = 1.5},
	},
	rage_triple_charge = {charges = 2, windup_between = 0.6, weight = 4.0},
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
