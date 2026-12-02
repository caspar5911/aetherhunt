extends RefCounted
## The Bogfrog, a giant bog toad (Beast family): the third big monster. Data only; tuning is done here.
## Times are in seconds (the simulation converts to ticks), distances in metres, parts in the monster's local frame
## (x = right, y = forward). It lives by the water in the Emerald Forest: it answers melee with a hop slam and
## hunters who stay away with a hopping lunge, and in rage it chains three lunges.

const DATA := {
	id = &"bogfrog",
	name = "Bogfrog", geometry = &"frog",
	hp = 3200,
	body_radius = 1.6, # (for pushing hunters and staying out of rocks)
	walk_speed = 2.6,
	turn_rate = 3.0, # (radians per second while walking or winding up)
	notice_range = 20.0, # (once aware, it keeps chasing a hunter within this range)
	aware_range = 10.0, # (it grazes until a hunter comes this close, or hits it)
	notice_roar = 1.2, # (after noticing: a croak and a pause before its first move)
	stagger_threshold = 340.0, # (stagger damage to reach a stagger; the threshold grows 25% after each)
	stagger_time = 2.2,
	rage_threshold = 850.0, # (damage taken while calm before it enrages)
	rage_time = 20.0,
	rage_speed = 1.25, # (wind-ups and walking are faster in rage)
	exhausted_time = 4.0, # (after a Triple Hop it pants: free damage)
	between_attacks = [0.5, 1.1], # (a short pause after recovering, random within)
	parts = [
		{id = &"eyes", local = Vector2(0.0, 2.3), radius = 0.8, mult = 1.3, break_damage = 400.0},
		{id = &"throat", local = Vector2(0.0, 1.6), radius = 0.9, mult = 1.15, break_damage = 460.0},
		{id = &"body", local = Vector2(0.0, -0.5), radius = 1.4, mult = 1.0, break_damage = 0.0},
		{id = &"legs", local = Vector2(0.0, -2.1), radius = 0.85, mult = 0.85, break_damage = 0.0},
	],
	attacks = {
		# Hop Lunge: it crouches (the tell), then hops at the hunter in a straight line (no homing):
		# a sideways dodge at the last moment always works. Chains three times in rage.
		charge = {windup = 0.9, active = 1.0, recovery = 1.5, damage = 32, knockback = 7.0,
			shape = &"lane", speed = 13.0, half_width = 1.3, range_min = 5.0, range_max = 15.0, weight = 3.0},
		# Tongue Lash: its throat swells (the tell), then a wide lick in front. Shorter once the throat is broken.
		tongue_lash = {windup = 0.75, active = 0.2, recovery = 1.1, damage = 30, knockback = 4.5,
			shape = &"sector", radius = 4.8, radius_broken = 3.6, half_angle_deg = 60.0, range_min = 0.0, range_max = 5.1,
			front_only = true, weight = 3.0},
		# Hop Slam: it rears up and drops: a ring around its body. Answers hunters at its sides and back.
		hop_slam = {windup = 0.9, active = 0.15, recovery = 1.2, damage = 34, knockback = 6.0,
			shape = &"circle", radius = 3.8, range_min = 0.0, range_max = 4.0, weight = 2.0},
	},
	rage_triple_charge = {charges = 3, windup_between = 0.6, weight = 4.0},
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
