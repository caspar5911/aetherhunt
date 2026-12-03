extends RefCounted
## The Emerald Forest: the first open hunting ground. Data only; the shape rules are simulation/world_forest.gd.
## Five areas in a loop, so a monster can circle and a party can split up: the safe Camp in the south, the open
## Sunlit Meadow, the Mossy Grove (west), Fern Hollow (east) and the Bristle Nest (north), where a weakened monster
## goes to rest. About 95 × 110 m. All numbers are first-playtest hypotheses.

const DEF := {
	id = &"emerald_forest",
	name = "Emerald Forest",
	areas = [
		{id = &"camp", name = "Camp", centre = Vector2(0, 42), radius = 9.0},
		{id = &"meadow", name = "Sunlit Meadow", centre = Vector2(0, 10), radius = 18.0},
		{id = &"grove", name = "Mossy Grove", centre = Vector2(-34, -14), radius = 15.0},
		{id = &"hollow", name = "Fern Hollow", centre = Vector2(30, -18), radius = 14.0},
		{id = &"nest", name = "Bristle Nest", centre = Vector2(2, -46), radius = 13.0},
	],
	# (wide enough for the biggest monster to walk through with room to spare: body radius 1.5 → 3 m of the 4.5)
	paths = [
		{a = &"camp", b = &"meadow", half_width = 4.5},
		{a = &"meadow", b = &"grove", half_width = 4.5},
		{a = &"meadow", b = &"hollow", half_width = 4.5},
		{a = &"grove", b = &"nest", half_width = 4.5},
		{a = &"hollow", b = &"nest", half_width = 4.5},
	],
	rocks = [
		{centre = Vector2(-9, 16), radius = 1.0}, {centre = Vector2(12, 13), radius = 1.2},
		{centre = Vector2(-40, -6), radius = 1.1}, {centre = Vector2(-30, -26), radius = 0.9},
		{centre = Vector2(37, -10), radius = 1.0}, {centre = Vector2(36, -26), radius = 1.3},
		{centre = Vector2(-6, -52), radius = 1.2}, {centre = Vector2(12, -50), radius = 1.0},
		# Solid shelter shares the same blocker on server and client; central exit stays open.
		{centre = Vector2(-5, 39), radius = 2.4, kind = &"camp_shelter"},
	],
	# Authored landmark islands: off the centre-to-centre routes, shared by scene and authority.
	landmarks = [
		{area=&"meadow",centre=Vector2(-11,10),radius=3.3,kind=&"arch",blockers=[
			{offset=Vector2(-2,0),radius=1.15,height=4.6},{offset=Vector2(2,0),radius=1.15,height=4.6},
			{offset=Vector2(0,-.6),radius=1.45,height=1.5},{offset=Vector2(.1,.8),radius=.8,height=.6}]},
		{area=&"grove",centre=Vector2(-40,-14),radius=3.3,kind=&"old_tree",blockers=[
			{offset=Vector2(0,0),radius=1.0,height=10.5},
			{offset=Vector2(-1.2,.45),radius=.45,height=.9},{offset=Vector2(-2.15,.8),radius=.35,height=.65},
			{offset=Vector2(1.2,.45),radius=.45,height=.9},{offset=Vector2(2.15,.8),radius=.35,height=.65}]},
		{area=&"hollow",centre=Vector2(37,-20),radius=3.1,kind=&"spring",blockers=[
			{offset=Vector2(0,1),radius=2.0,height=.55},{offset=Vector2(.65,-.25),radius=.9,height=4.4},
			{offset=Vector2(-1,-.3),radius=1.3,height=1.2}]},
		{area=&"nest",centre=Vector2(2,-54),radius=3.3,kind=&"stump",blockers=[
			{offset=Vector2(0,0),radius=1.1,height=4.0}]},
	],
	camp_area = &"camp",
	nest_area = &"nest",
	monster_start = Vector2(30, -18), # (Fern Hollow: a walk from camp, so the hunt starts with finding it)
	hunter_start = Vector2(0, 45),
}
