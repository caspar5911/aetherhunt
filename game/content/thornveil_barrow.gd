extends RefCounted
## Thornveil Barrow: a linear chain of four areas under the old forest. Data only; the shape rules are
## simulation/world_forest.gd. Barrow Gate is the safe camp; the Warden sleeps in the Sanctum.

const DEF := {
	id = &"thornveil_barrow",
	name = "Thornveil Barrow",
	areas = [
		{id = &"barrow_gate", name = "Barrow Gate", centre = Vector2(0, 40), radius = 9.0},
		{id = &"root_hall", name = "Root Hall", centre = Vector2(0, 10), radius = 14.0},
		{id = &"spore_gallery", name = "Spore Gallery", centre = Vector2(-6, -22), radius = 14.0},
		{id = &"warden_sanctum", name = "Warden's Sanctum", centre = Vector2(0, -52), radius = 15.0},
	],
	paths = [
		{a = &"barrow_gate", b = &"root_hall", half_width = 4.5},
		{a = &"root_hall", b = &"spore_gallery", half_width = 4.5},
		{a = &"spore_gallery", b = &"warden_sanctum", half_width = 4.5},
	],
	rocks = [
		{centre = Vector2(-9, 4), radius = 1.0}, {centre = Vector2(10, 2), radius = 1.2},
		{centre = Vector2(-16, -14), radius = 1.1}, {centre = Vector2(4, -30), radius = 0.9},
		{centre = Vector2(-9, -58), radius = 1.2}, {centre = Vector2(10, -56), radius = 1.0},
	],
	landmarks = [],
	camp_area = &"barrow_gate",
	nest_area = &"warden_sanctum",
	monster_start = Vector2(0, -52),
	hunter_start = Vector2(0, 43),
}
