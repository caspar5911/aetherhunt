extends RefCounted

const Sword := preload("res://content/sword_and_shield.gd")

static func definition() -> Dictionary:
	var d := Sword.DATA.duplicate(true)
	d.merge({id=&"aether_staff", name="Aether Staff", hunter_hp=120, geometry=&"staff", basic_label="Aether Bolt", dodge_label="Blink",
		guard_enabled=false, blink_distance=3.5, basic_reach=13.0}, true)
	for i in d.chain.size():
		d.chain[i] = {family=&"projectile", label="Burst" if i == 2 else "Aether Bolt",
			speed=16.0, distance=14.0, radius=0.35, damage=38 if i == 2 else 22,
			stagger=8, windup=0.15, recovery=0.26, status=&"burn", buildup=15}
	d.cleave = {id=&"frost_field", family=&"field", label="Frost Field", distance=6.0,
		duration_ticks=180, interval_ticks=30, cooldown=7.0, windup=0.3, recovery=0.35,
		damage=6, stagger=3, radius=3.0, status=&"chill", buildup=20}
	d.shield_charge = {id=&"arc_bolt", family=&"pierce", label="Arc Bolt", distance=14.0,
		cooldown=8.0, windup=0.4, recovery=0.3, damage=26, stagger=9, radius=0.55}
	d.ultimate.merge({id=&"starfall", family=&"delayed", label="Starfall", delay_ticks=90,
		leap_max=13.0, recovery=0.4, damage=250, stagger=100, radius=3.5, status=&"topple", buildup=80}, true)
	return d
