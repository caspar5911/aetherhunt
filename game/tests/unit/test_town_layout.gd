extends "res://tests/test_case.gd"
## Mossbrook's layout (client/town/town_layout.gd): every NPC reachable, no route through a wall, the next hunt close.

const Layout := preload("res://client/town/town_layout.gd")


func test_the_layout_keeps_its_rules() -> void:
	check_eq(Layout.errors(), [] as Array[String], "spawns open, NPCs clear, routes clear, every page has an NPC")


func test_the_hunt_master_is_a_few_steps_from_arrival() -> void:
	var master := Layout.npc("hunt_master")
	check(Layout.SPAWN.distance_to(master.at) <= Layout.TALK_RANGE, "arriving puts the hunter in talking range of the next hunt")
	check_eq(String(Layout.npc_near(Layout.SPAWN).get("page", "")), "target", "and that NPC opens the target page")


func test_open_ground_rules() -> void:
	check(Layout.open_at(Vector2(0, -6)), "the plaza by the gate is open")
	check(not Layout.open_at(Vector2(0, 0)), "the waystone is solid")
	check(not Layout.open_at(Vector2(0, -Layout.RADIUS)), "the wall is solid")
	check(not Layout.open_at(Vector2(-13, -2.5)), "the forge is solid")
	check(Layout.npc_near(Vector2(0, 4)).is_empty(), "no TALK in the middle of the plaza")
