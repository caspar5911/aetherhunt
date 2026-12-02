extends RefCounted
## Daily quests: three goals that refresh with the date, claimed for bonus materials. Sim-pure:
## the reducer counts wins, broken parts and trial wins on finish (the client passes the date);
## a claim pays the reward once, in materials of the species that earned it.

const QUESTS := {
	wins = {text = "Win 2 hunts", goal = 2, commons = 3},
	parts = {text = "Break 2 monster parts", goal = 2, parts = 1},
	trial = {text = "Win under Today's Trial", goal = 1, rares = 1},
}

const COUNTERS := {"wins": "wins_species", "parts": "parts_species", "trial": "trial_species"}


## The daily quest list as the menu shows it: text plus the player's progress.
static func progress(quests: Dictionary) -> Array:
	var out: Array = []
	for id in QUESTS:
		var q: Dictionary = QUESTS[id]
		out.append({id = id, text = q.text, goal = int(q.goal), have = int(quests.get(id, 0)),
			claimed = id in quests.get("claimed", [])})
	return out
