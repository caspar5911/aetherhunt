extends RefCounted
## The Bristleback, a giant boar (Beast family): the first big monster. Data only; tuning is done here.
## Times are in seconds (the simulation converts to ticks), distances in metres, parts in the monster's local frame
## (x = right, y = forward). All numbers are first-playtest hypotheses (docs/GDD.md §5.3).

const DATA := {
	id = &"bristleback",
	name = "Bristleback", geometry = &"boar",
	hp = 3000,
	body_radius = 1.5, # (for pushing hunters and staying out of rocks)
	walk_speed = 3.2,
	turn_rate = 3.0, # (radians per second while walking or winding up)
	notice_range = 20.0, # (once aware, it keeps chasing a hunter within this range)
	aware_range = 11.0, # (it grazes until a hunter comes this close, or hits it)
	notice_roar = 1.4, # (after noticing: a roar and a pause before its first move)
	stagger_threshold = 320.0, # (stagger damage to reach a stagger; the threshold grows 25% after each)
	stagger_time = 2.2,
	rage_threshold = 900.0, # (damage taken while calm before it enrages)
	rage_time = 22.0,
	rage_speed = 1.2, # (wind-ups and walking are faster in rage)
	exhausted_time = 4.0, # (after a Triple Charge it pants: free damage)
	between_attacks = [0.5, 1.1], # (a short pause after recovering, random within)
	parts = [
		{id = &"tusks", local = Vector2(0.0, 3.0), radius = 0.75, mult = 1.0, break_damage = 420.0},
		{id = &"head", local = Vector2(0.0, 2.2), radius = 0.95, mult = 1.25, break_damage = 0.0},
		{id = &"mane", local = Vector2(0.0, 0.4), radius = 1.3, mult = 0.8, break_damage = 520.0},
		{id = &"body", local = Vector2(0.0, -0.6), radius = 1.35, mult = 1.0, break_damage = 0.0},
		{id = &"tail", local = Vector2(0.0, -2.3), radius = 0.65, mult = 1.3, break_damage = 0.0},
	],
	attacks = {
		# Charge: scrapes its hoof (the tell), turns to aim during the wind-up, then the direction LOCKS and it runs in
		# a straight line (no homing): a sideways dodge at the last moment always works.
		charge = {windup = 0.95, active = 1.0, recovery = 1.6, damage = 40, knockback = 7.0,
			shape = &"lane", speed = 15.0, half_width = 1.2, range_min = 6.0, range_max = 18.0, weight = 3.0},
		# Tusk Sweep: lowers its head, then a wide arc in front. Shorter once the tusks are broken.
		tusk_sweep = {windup = 0.7, active = 0.2, recovery = 1.1, damage = 32, knockback = 4.5,
			shape = &"sector", radius = 4.3, radius_broken = 3.1, half_angle_deg = 70.0, range_min = 0.0, range_max = 4.6,
			front_only = true, weight = 3.0},
		# Stomp: rears up, slams down: a ring around its body. Answers hunters at its sides and back.
		stomp = {windup = 0.8, active = 0.15, recovery = 1.2, damage = 27, knockback = 5.5,
			shape = &"circle", radius = 3.6, range_min = 0.0, range_max = 3.8, weight = 2.0},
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
