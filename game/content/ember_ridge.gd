extends RefCounted
## Ember Ridge: the second open hunting ground, for adventurers of level 4 and up. Data only; the shape rules are
## simulation/world_forest.gd. A scorched ridge: the Ashen Camp in the south, the open Cinder Slope, the Gloom
## Thicket (west), the Smoke Crag (east) and the Ember Roost at the top. All numbers are first-playtest hypotheses.

const DEF := {
	id = &"ember_ridge",
	name = "Ember Ridge",
	areas = [
		{id = &"camp", name = "Ashen Camp", centre = Vector2(0, 40), radius = 9.0},
		{id = &"meadow", name = "Cinder Slope", centre = Vector2(0, 8), radius = 17.0},
		{id = &"grove", name = "Gloom Thicket", centre = Vector2(-32, -16), radius = 14.0},
		{id = &"hollow", name = "Smoke Crag", centre = Vector2(32, -14), radius = 14.0},
		{id = &"nest", name = "Ember Roost", centre = Vector2(0, -44), radius = 14.0},
	],
	paths = [
		{a = &"camp", b = &"meadow", half_width = 4.5},
		{a = &"meadow", b = &"grove", half_width = 4.5},
		{a = &"meadow", b = &"hollow", half_width = 4.5},
		{a = &"grove", b = &"nest", half_width = 4.5},
		{a = &"hollow", b = &"nest", half_width = 4.5},
	],
	rocks = [
		{centre = Vector2(-10, 12), radius = 1.2}, {centre = Vector2(11, 4), radius = 1.0},
		{centre = Vector2(-38, -10), radius = 1.1}, {centre = Vector2(-26, -24), radius = 1.0},
		{centre = Vector2(38, -8), radius = 1.2}, {centre = Vector2(28, -24), radius = 1.0},
		{centre = Vector2(-8, -50), radius = 1.1}, {centre = Vector2(9, -48), radius = 1.3},
		{centre = Vector2(-5, 37), radius = 2.4, kind = &"camp_shelter"},
	],
	landmarks = [
		{area=&"grove",centre=Vector2(-38,-18),radius=3.3,kind=&"old_tree",blockers=[
			{offset=Vector2(0,0),radius=1.0,height=10.5},
			{offset=Vector2(-1.2,.45),radius=.45,height=.9},{offset=Vector2(-2.15,.8),radius=.35,height=.65},
			{offset=Vector2(1.2,.45),radius=.45,height=.9},{offset=Vector2(2.15,.8),radius=.35,height=.65}]},
		{area=&"nest",centre=Vector2(0,-52),radius=3.3,kind=&"stump",blockers=[
			{offset=Vector2(0,0),radius=1.1,height=4.0}]},
	],
	camp_area = &"camp",
	nest_area = &"nest",
	monster_start = Vector2(32, -14),
	hunter_start = Vector2(0, 43),
	# (scorched ground: the terrain shader's moss and earth colours, and the grass tufts)
	tint = {moss_dark = Color("2a2420"), moss_light = Color("5a4636"), earth = Color("7a4a2c"), grass = Color("8a6a48"),
		region = Color(0.36, 0.25, 0.19, 0.85), foliage = Color(1.35, 0.72, 0.45)},
}
