extends RefCounted
const VERSION := "progression-7-patrols"
const SPECIES := ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]
const ESSENCES := {"rampage":{"species":"bristleback","text":"Charge gains stagger; dodge recharge +0.4s"},"mossguard":{"species":"moss_golem","text":"Perfect defence grants a one-hit shell; move speed -8%"},"bounce":{"species":"bogfrog","text":"Dodge recharges 0.2 s faster"},"spite":{"species":"gloomling","text":"Perfect dodges charge the ultimate 50% faster"},"kindle":{"species":"emberwing","text":"Damage dealt charges the ultimate 25% faster"},"rot":{"species":"sporeling","text":"The first skill recharges 20% faster"}}
## Monster cards (RPG-11): a rare drop from an ordinary defeat, slotted into a crafted item. Effects apply while the
## item does (an equipped armor piece, or the equipped weapon when it is the weapon in hand) and stack across items.
const CARDS := {
	"bristleback_card":{"species":"bristleback","name":"Bristleback Card","slots":["weapon"],"damage":0.08,"text":"+8% damage"},
	"bogfrog_card":{"species":"bogfrog","name":"Bogfrog Card","slots":["helm","body","boots"],"hp":18,"text":"+18 max health"},
	"sporeling_card":{"species":"sporeling","name":"Sporeling Card","slots":["helm","body","boots"],"dodge":0.15,"text":"Dodge recharges 0.15 s faster"},
	# (Gloomling and Emberwing cards also drop from ordinary Ember Ridge defeats; Moss Golem cards only from boss wins)
	"gloomling_card":{"species":"gloomling","name":"Gloomling Card","slots":["boots"],"speed":0.06,"text":"+6% move speed"},
	"emberwing_card":{"species":"emberwing","name":"Emberwing Card","slots":["weapon"],"ultimate":0.2,"text":"Ultimate charges 20% faster"},
	"moss_golem_card":{"species":"moss_golem","name":"Moss Golem Card","slots":["body"],"hp":36,"text":"+36 max health"},
}
## Percent of ordinary defeats that drop their species' card (rolled from the operation id, see progression_rules).
const CARD_PERCENT := 4
## Percent of won boss hunts (any tier, the Barrow included) that drop the boss species' card. One card per species:
## a Bristleback card comes from field defeats and from Bristleback boss wins alike.
const BOSS_CARD_PERCENT := 10

## The card an ordinary defeat of this species can drop ("" when none).
static func card_for(species: String) -> String:
	for id in CARDS:
		if CARDS[id].species == species: return id
	return ""

## Wins needed before a species may be hunted (absent = open from the start).
const RANK_GATES := {"moss_golem":1,"bogfrog":2,"gloomling":3,"emberwing":4,"sporeling":5}

## Weapon levels 2-4 after the forged base (level 1): damage bonus and cost. Levels 3 and 4 need the species' rare
## material (pity drops, and guaranteed from Alpha/Elder wins, Trials and the Trial quest): the harder hunts feed the
## top of the ladder.
const WEAPON_LEVELS := [
	{"damage":0.3,"cost":{"common":4,"part":2}},
	{"damage":0.5,"cost":{"common":6,"part":3,"rare":1}},
	{"damage":0.75,"cost":{"common":8,"part":4,"rare":3}},
]
## Reinforced armor (level 2 of each piece): health and cost.
const ARMOR_REINFORCED := {"hp":28,"cost":{"common":3,"part":2,"rare":1}}


static func _cost(species: String, cost: Dictionary) -> Dictionary:
	var out := {}
	for kind in cost:
		out[species+"_"+kind] = cost[kind]
	return out


static func recipes() -> Dictionary:
	var out := {}
	for species in SPECIES:
		for slot in ["helm","body","boots","sword_and_shield","aether_staff","marksman","crusher"]:
			var id: String = species + "_" + slot
			var weapon: bool = slot in ["sword_and_shield","aether_staff","marksman","crusher"]
			out[id] = {"id":id,"species":species,"slot":"weapon" if weapon else slot,"weapon":slot if weapon else "",
				"cost":{species+"_common":2,species+"_part":1},"hp":0 if weapon else 12,"damage":0.15 if weapon else 0.0,"upgrade_from":""}
			if weapon:
				var previous := id
				for i in WEAPON_LEVELS.size():
					var level: Dictionary = WEAPON_LEVELS[i]
					var next_id := "%s_%d" % [id, i + 2]
					out[next_id] = {"id":next_id,"species":species,"slot":"weapon","weapon":slot,
						"cost":_cost(species, level.cost),"hp":0,"damage":level.damage,"upgrade_from":previous}
					previous = next_id
			else:
				out[id+"_2"] = {"id":id+"_2","species":species,"slot":slot,"weapon":"",
					"cost":_cost(species, ARMOR_REINFORCED.cost),"hp":ARMOR_REINFORCED.hp,"damage":0.0,"upgrade_from":id}
	return out


## A recipe's level on its track: 1 for a forged base, else its numeric suffix (_2, _3, _4).
static func level_of(recipe_id: String) -> int:
	var tail := recipe_id.get_slice("_", recipe_id.get_slice_count("_") - 1)
	return int(tail) if tail.is_valid_int() else 1


## The base recipe of a track ("bristleback_marksman_3" -> "bristleback_marksman").
static func base_of(recipe_id: String) -> String:
	return recipe_id.left(recipe_id.rfind("_")) if level_of(recipe_id) > 1 else recipe_id
