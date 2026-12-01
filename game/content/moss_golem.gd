extends RefCounted

const Beast := preload("res://content/bristleback.gd")

static func definition() -> Dictionary:
	var d := Beast.DATA.duplicate(true)
	d.merge({id=&"moss_golem", name="Moss Golem", geometry=&"colossus", hp=3400,
		walk_speed=2.4, regrow_ticks=600, plates=[&"left_plate",&"right_plate",&"chest_plate"], core=&"core"}, true)
	d.parts = [
		{id=&"left_plate", local=Vector2(-1.5,0.4), radius=0.95, mult=0.7, break_damage=220},
		{id=&"right_plate", local=Vector2(1.5,0.4), radius=0.95, mult=0.7, break_damage=220},
		{id=&"chest_plate", local=Vector2(0,1.1), radius=1.1, mult=0.7, break_damage=260},
		{id=&"core", local=Vector2(0,1.1), radius=1.2, mult=1.6, break_damage=0}]
	d.attacks = {
		hammer_fist={shape=&"circle", radius=3.9, windup=1.0, active=0.15, recovery=1.5,
			damage=38, knockback=4.0, range_min=0, range_max=4.2, weight=3.0},
		boulder_toss={shape=&"target_circle", target=&"farthest", radius=2.2, active=0.2, windup=1.45,
			recovery=1.1, damage=36, knockback=4.0, range_min=6, range_max=19, weight=1.5},
		regrowth={shape=&"regrow", radius=2.0, active=0.2, windup=2.0, recovery=1.8,
			damage=0, knockback=0, range_min=0, range_max=0, weight=0.0},
		root_line={shape=&"ray", rage_cross=true, speed=15.0, active=1.0, half_width=0.95, windup=1.2,
			recovery=1.1, damage=32, knockback=3.0, range_min=3, range_max=15, weight=2.0}}
	d.erase(&"rage_triple_charge")
	return d
