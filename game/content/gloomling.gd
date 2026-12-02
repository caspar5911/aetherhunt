extends RefCounted
## The Gloomling, a bouncing blue imp (Spirit family): the fourth big monster. Data only; tuning is done here.
## Times are in seconds (the simulation converts to ticks), distances in metres, parts in the monster's local frame
## (x = right, y = forward). A trickster: it leaps in from range, rakes hunters who crowd it, and in rage it
## chains three lunges.

const DATA := {
	id = &"gloomling",
	name = "Gloomling", geometry = &"imp",
	hp = 3100,
	body_radius = 1.5, # (for pushing hunters and staying out of rocks)
	walk_speed = 3.0,
	turn_rate = 3.4, # (radians per second while walking or winding up)
	notice_range = 20.0, # (once aware, it keeps chasing a hunter within this range)
	aware_range = 10.0, # (it grazes until a hunter comes this close, or hits it)
	notice_roar = 1.2, # (after noticing: a cackle and a pause before its first move)
	stagger_threshold = 330.0, # (stagger damage to reach a stagger; the threshold grows 25% after each)
	stagger_time = 2.2,
	rage_threshold = 820.0, # (damage taken while calm before it enrages)
	rage_time = 20.0,
	rage_speed = 1.2, # (wind-ups and walking are faster in rage)
	exhausted_time = 4.0, # (after a Triple Lunge it pants: free damage)
	between_attacks = [0.45, 1.0], # (a short pause after recovering, random within)
	parts = [
		{id = &"horns", local = Vector2(0.0, 2.2), radius = 0.7, mult = 1.3, break_damage = 440.0},
		{id = &"head", local = Vector2(0.0, 1.7), radius = 0.95, mult = 1.2, break_damage = 0.0},
		{id = &"body", local = Vector2(0.0, -0.4), radius = 1.3, mult = 1.0, break_damage = 0.0},
		{id = &"tail", local = Vector2(0.0, -2.1), radius = 0.65, mult = 1.25, break_damage = 480.0},
	],
	attacks = {
		# Shadow Lunge: it crouches (the tell), then leaps at the hunter in a straight line (no homing):
		# a sideways dodge at the last moment always works. Chains three times in rage.
		charge = {windup = 0.85, active = 1.0, recovery = 1.4, damage = 34, knockback = 7.0,
			shape = &"lane", speed = 14.0, half_width = 1.25, range_min = 5.0, range_max = 16.0, weight = 3.0},
		# Claw Rake: rears back (the tell), then a wide swipe in front. Answers hunters who crowd it.
		swipe = {windup = 0.7, active = 0.2, recovery = 1.1, damage = 31, knockback = 4.5,
			shape = &"sector", radius = 4.2, radius_broken = 4.2, half_angle_deg = 65.0, range_min = 0.0, range_max = 4.5,
			front_only = true, weight = 3.0},
		# Cackle Slam: hops up and drops: a ring around its body. Answers hunters at its sides and back.
		slam = {windup = 0.85, active = 0.15, recovery = 1.2, damage = 30, knockback = 5.5,
			shape = &"circle", radius = 3.7, range_min = 0.0, range_max = 3.9, weight = 2.0},
	},
	rage_triple_charge = {charges = 3, windup_between = 0.55, weight = 4.0},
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
