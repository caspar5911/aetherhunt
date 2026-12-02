extends RefCounted

## The Marksman: a long-range rifle kit in the marksman archetype — big per-shot
## damage, the longest reach in the game, squishier than the sword, no guard.
## Her dodge is a mobility roll. Data only; tuning is done here.

const Sword := preload("res://content/sword_and_shield.gd")

static func definition() -> Dictionary:
	var d := Sword.DATA.duplicate(true)
	d.merge({id=&"marksman", name="Marksman", hunter_hp=130, geometry=&"gun", basic_label="Rifle Shot",
		basic_reach=14.0, dodge_label="Roll"}, true)
	d.guard_enabled = false
	for i in d.chain.size():
		d.chain[i] = {family=&"projectile", label="Heavy Round" if i == 2 else "Rifle Shot",
			speed=20.0, distance=14.0, radius=0.4, damage=36 if i == 2 else 24,
			stagger=12 if i == 2 else 8, windup=0.2, recovery=0.38}
	d.cleave = {id=&"implosive_round", family=&"field", label="Implosive Round", distance=7.0,
		duration_ticks=150, interval_ticks=30, cooldown=9.0, windup=0.35, recovery=0.4,
		damage=10, stagger=4, radius=2.6, status=&"burn", buildup=20}
	d.shield_charge = {id=&"piercing_round", family=&"pierce", label="Piercing Round", distance=17.0,
		cooldown=8.0, windup=0.4, recovery=0.35, damage=30, stagger=14, radius=0.6}
	d.ultimate.merge({id=&"longshot_cannon", family=&"delayed", label="Longshot Cannon", delay_ticks=60,
		recovery=0.5, damage=260, stagger=110, radius=2.2}, true)
	return d
