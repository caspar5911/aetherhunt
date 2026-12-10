extends RefCounted
## Mossbrook, the hunters' town: the hub between hunts. Pure data (positions in metres on the ground plane, x right,
## z towards the camera), so the scene, its tests and later content all read the same layout.
## The gate to the Emerald Forest is north (up the screen); the hunter arrives just inside it, beside the Hunt Master,
## so the next hunt is a few steps away.

const RADIUS := 19.0 # (the town wall: nothing walks beyond this)
const SPAWN := Vector2(0, -9.5) # (where the hunter stands on arrival: inside the gate, by the Hunt Master)
const SPAWN_FROM_FORGE := Vector2(-7.5, -1.5) # (after "Upgrade gear" on a debrief: straight to the Smith)
const TALK_RANGE := 3.2 # (within this of an NPC, its TALK button shows)
const GATE := Vector2(0, -17.5)

## Talkable NPCs. `page` is the hunt-preparation page their TALK opens (client/launcher.gd).
## `model`: one of the CC0 Quaternius characters already in the game (docs/ASSET_LICENSES.md); tints keep every NPC
## distinct from the hunter's own kit model.
const NPCS := [
	{id = "hunt_master", name = "Captain Reyna", role = "Hunt Master", page = "target", at = Vector2(2.4, -11.5),
		facing = Vector2(-0.6, 1), model = "hunter_marksman", tint = Color("8a3b3b"),
		hello = "Monsters past the gate. Pick one and go!",
		lines = ["The forest is restless today.", "Break their parts - better loot.", "Alphas pay in rare cores."]},
	{id = "smith", name = "Brann the Smith", role = "Forge", page = "forge", at = Vector2(-9.6, -1.5),
		facing = Vector2(1, 0.2), model = "hunter_hooded", tint = Color("9a6a4a"),
		hello = "Bring me hides and tusks. I'll make you stronger.",
		lines = ["Hot iron waits for no one.", "That blade could use some work.", "Every hunt, a better edge."]},
	{id = "elder", name = "Elder Wynn", role = "Quests", page = "quests", at = Vector2(9.6, -1.5),
		facing = Vector2(-1, 0.2), model = "hunter_hooded", tint = Color("7d86c9"),
		hello = "Today's tasks are on the board, hunter.",
		lines = ["The waystone hums louder each day.", "Finish your dailies for extra loot.", "Today's Trial is not for the timid."]},
	{id = "trainer", name = "Tomas", role = "Trainer", page = "loadout", at = Vector2(-3.0, 9.0),
		facing = Vector2(0.3, -1), model = "hunter_marksman", tint = Color("6aa07a"),
		hello = "Pick a weapon. Then hit the dummies!",
		lines = ["Dodge the orange, hit the rest.", "Hold ATTACK and keep swinging.", "Practice costs nothing."]},
]

## Villagers who walk a loop and chatter. Not talkable: colour and life.
const VILLAGERS := [
	{name = "Pip", model = "hunter_hooded", tint = Color("c9a24f"), speed = 1.3,
		route = [Vector2(-4, 3), Vector2(4, 3), Vector2(5, -4), Vector2(-5, -4)],
		lines = ["Lovely day!", "Did you see the boar?", "Mind the fountain."]},
	{name = "Mara", model = "hunter_marksman", tint = Color("b56b8f"), speed = 1.1,
		route = [Vector2(4.2, 7.2), Vector2(8.5, 7.2), Vector2(7.8, 12.6), Vector2(4.2, 12.6)],
		lines = ["Fresh bread at the stall!", "My cat ran into the forest again...", "Good hunting!"]},
	{name = "Odo", model = "hunter_hooded", tint = Color("5f8f9f"), speed = 1.0,
		route = [Vector2(-8.5, 7.5), Vector2(-14, 6.5), Vector2(-13.5, 2.5), Vector2(-9, 2.5)],
		lines = ["Smells like the forge again.", "Hmm, hm-hmm...", "Ever seen an Elder? Brr."]},
	{name = "Lia", model = "hunter_marksman", tint = Color("8f7fb8"), speed = 1.4,
		route = [Vector2(2, -6), Vector2(7, -9), Vector2(-7, -9), Vector2(-2, -6)],
		lines = ["They say Emberwings nest past the ridge.", "Bring me a feather!", "Wow, nice gear!"]},
]

## Buildings: kind, centre, footprint size (x, z) and which way the door faces. Each one is solid.
const BUILDINGS := [
	{kind = "forge", at = Vector2(-13.0, -2.5), size = Vector2(5.0, 5.0), door = Vector2(1, 0)},
	{kind = "hall", at = Vector2(13.0, -2.5), size = Vector2(5.5, 6.0), door = Vector2(-1, 0)},
	{kind = "house", at = Vector2(-11.5, 11.0), size = Vector2(4.5, 4.0), door = Vector2(1, -1), roof = "b0543f"},
	{kind = "house", at = Vector2(11.5, 11.0), size = Vector2(4.5, 4.0), door = Vector2(-1, -1), roof = "3f7f88"},
	{kind = "house", at = Vector2(-11.0, -11.5), size = Vector2(4.0, 4.0), door = Vector2(1, 1), roof = "7a6a3a"},
	{kind = "house", at = Vector2(11.0, -11.5), size = Vector2(4.0, 4.0), door = Vector2(-1, 1), roof = "b0543f"},
	{kind = "house", at = Vector2(0.0, 15.5), size = Vector2(5.0, 3.6), door = Vector2(0, -1), roof = "3f7f88"},
]

## Small solid props: {kind, at, radius}.
const PROPS := [
	{kind = "waystone", at = Vector2(0, 0), radius = 2.3},
	{kind = "stall", at = Vector2(6.5, 5.5), radius = 1.2},
	{kind = "stall", at = Vector2(-6.5, 5.5), radius = 1.2},
	{kind = "board", at = Vector2(9.0, -5.0), radius = 0.6},
	{kind = "anvil", at = Vector2(-9.0, -4.2), radius = 0.6},
	{kind = "dummy", at = Vector2(0.5, 9.5), radius = 0.45},
	{kind = "dummy", at = Vector2(3.0, 10.5), radius = 0.45},
	{kind = "dummy", at = Vector2(5.2, 9.0), radius = 0.45},
]

const LANTERNS := [Vector2(-3, -14), Vector2(3, -14), Vector2(-4.5, -4.5), Vector2(4.5, -4.5), Vector2(-4.5, 4.5),
	Vector2(4.5, 4.5), Vector2(-9, 7), Vector2(9, 7)]


## The NPC entry with this id ({} when none).
static func npc(id: String) -> Dictionary:
	for entry in NPCS:
		if entry.id == id:
			return entry
	return {}


## The nearest talkable NPC within TALK_RANGE of `at` ({} when none).
static func npc_near(at: Vector2) -> Dictionary:
	var best := {}
	var best_d := TALK_RANGE
	for entry in NPCS:
		var d: float = at.distance_to(entry.at)
		if d <= best_d:
			best = entry
			best_d = d
	return best


## Is a body of this radius standing somewhere open (inside the wall, clear of every building and prop)?
static func open_at(at: Vector2, radius: float = 0.45) -> bool:
	if at.length() > RADIUS - 1.0 - radius:
		return false
	for b in BUILDINGS:
		var half: Vector2 = b.size * 0.5 + Vector2.ONE * radius
		var d: Vector2 = (at - b.at).abs()
		if d.x < half.x and d.y < half.y:
			return false
	for p in PROPS:
		if at.distance_to(p.at) < float(p.radius) + radius:
			return false
	return true


## Rules the layout must keep (tests/unit/test_town_layout.gd).
static func errors() -> Array[String]:
	var out: Array[String] = []
	if not open_at(SPAWN):
		out.append("the spawn point is blocked")
	if not open_at(SPAWN_FROM_FORGE):
		out.append("the Forge arrival point is blocked")
	if npc_near(SPAWN).get("id", "") != "hunt_master":
		out.append("the Hunt Master must be in talking range of the spawn point")
	if npc_near(SPAWN_FROM_FORGE).get("id", "") != "smith":
		out.append("the Smith must be in talking range of the Forge arrival point")
	var pages := {}
	for entry in NPCS:
		if not open_at(entry.at, 0.4):
			out.append("%s stands inside something" % entry.name)
		pages[entry.page] = true
	for page in ["target", "forge", "quests", "loadout"]:
		if not pages.has(page):
			out.append("no NPC opens the %s page" % page)
	for v in VILLAGERS:
		var route: Array = v.route
		for i in route.size():
			var a: Vector2 = route[i]
			var b: Vector2 = route[(i + 1) % route.size()]
			for k in 11:
				if not open_at(a.lerp(b, k / 10.0), 0.4):
					out.append("%s's route crosses something near %s" % [v.name, a.lerp(b, k / 10.0)])
					break
	return out
