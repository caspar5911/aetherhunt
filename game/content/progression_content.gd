extends RefCounted
const VERSION := "progression-1"
const SPECIES := ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]
const ESSENCES := {"rampage":{"species":"bristleback","text":"Charge gains stagger; dodge recharge +0.4s"},"mossguard":{"species":"moss_golem","text":"Perfect defence grants a one-hit shell; move speed -8%"},"bounce":{"species":"bogfrog","text":"Dodge recharges 0.2 s faster"},"spite":{"species":"gloomling","text":"Perfect dodges charge the ultimate 50% faster"},"kindle":{"species":"emberwing","text":"Damage dealt charges the ultimate 25% faster"},"rot":{"species":"sporeling","text":"The first skill recharges 20% faster"}}
## Wins needed before a species may be hunted (absent = open from the start).
const RANK_GATES := {"moss_golem":1,"bogfrog":2,"gloomling":3,"emberwing":4,"sporeling":5}

static func recipes() -> Dictionary:
	var out := {}
	for species in SPECIES:
		for slot in ["helm","body","boots","sword_and_shield","aether_staff","marksman","crusher"]:
			var id: String = species + "_" + slot
			var weapon: bool = slot in ["sword_and_shield","aether_staff","marksman","crusher"]
			out[id] = {"id":id,"species":species,"slot":"weapon" if weapon else slot,"weapon":slot if weapon else "",
				"cost":{species+"_common":2,species+"_part":1},"hp":0 if weapon else 12,"damage":0.15 if weapon else 0.0,"upgrade_from":""}
			if weapon:
				out[id+"_2"] = {"id":id+"_2","species":species,"slot":"weapon","weapon":slot,
					"cost":{species+"_common":4,species+"_part":2},"hp":0,"damage":0.3,"upgrade_from":id}
	return out
