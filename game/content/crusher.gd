extends RefCounted
## The Crusher (Juggernaut): a great hammer. The heavy archetype — slow, committed swings with the
## game's biggest stagger, the most health, no guard. Every swing is a promise; the monster breaks.

const Sword := preload("res://content/sword_and_shield.gd")

static func definition() -> Dictionary:
	var d := Sword.DATA.duplicate(true)
	d.merge({id=&"crusher", name="Crusher", hunter_hp=180, geometry=&"hammer", basic_label="Smash",
		basic_reach=2.4, dodge_label="Roll"}, true)
	d.guard_enabled = false
	for i in d.chain.size():
		d.chain[i] = {label = "Overhead" if i == 0 else ("Sidewinder" if i == 1 else "Sunder"),
			windup = 0.34 if i == 0 else (0.36 if i == 1 else 0.5),
			recovery = 0.42 if i < 2 else 0.6,
			damage = 40 if i < 2 else 70, stagger = 22 if i < 2 else 52,
			radius = 2.3 if i < 2 else 2.0, half_angle_deg = 55.0 if i < 2 else 38.0}
	d.chain_reset = 0.8
	d.chain_buffer = 0.7
	d.cleave = {id=&"quake_slam", family=&"melee", label="Quake Slam",
		cooldown=10.0, windup=0.55, recovery=0.5,
		damage=60, stagger=90, radius=3.4, offset=1.2}
	d.shield_charge = {id=&"hammer_vault", family=&"melee", label="Hammer Vault",
		cooldown=10.0, dash=4.6, dash_time=0.35, recovery=0.45, damage=55, stagger=85, radius=1.8}
	d.ultimate.merge({id=&"meteor_drop", family=&"delayed", label="Meteor Drop", delay_ticks=75,
		leap_max=7.0, recovery=0.55, damage=290, stagger=220, radius=3.8}, true)
	return d
