extends SceneTree
## Test helper: prints `PROFILE <json>` for a fresh, valid profile of the given owner raised to the given adventurer
## level, at revision 1, for a test to commit into a temporary trusted store. Args: owner level [carded|stocked]
## With "carded" the profile also owns an equipped Bogfrog helm holding a Bogfrog card, and the helper prints
## `KIT_HP <with card> <without card>` for the sword and shield, so a test can check the authority applies the card.
const Rules := preload("res://simulation/progression_rules.gd")
const Growth := preload("res://content/adventure_growth.gd")
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var p := Rules.fresh(args[0])
	var xp := 0
	while Growth.level(xp) < int(args[1]): xp += 10
	p.adventure.xp = xp
	if args.has("stocked"):
		# (materials for a Bogfrog helm and one Bogfrog card, nothing crafted: for online preparation tests)
		p.inventory = {"bogfrog_common": 10, "bogfrog_part": 5, "bogfrog_rare": 2, "bogfrog_card": 1}
	if args.has("carded"):
		p.inventory = {"bogfrog_common": 10, "bogfrog_part": 5, "bogfrog_rare": 2, "bogfrog_card": 1}
		for step in [["helm","craft",{"recipe":"bogfrog_helm","source":""}],["wear","equip",{"slot":"helm","item":p.owner+":helm"}]]:
			p = Rules.apply(p, step[0], step[1], step[2]).profile
		var plain := int(Rules.resolve(p, "sword_and_shield").hunter_hp)
		p = Rules.apply(p, "socket", "socket", {"item":p.owner+":helm","card":"bogfrog_card"}).profile
		print("KIT_HP ", int(Rules.resolve(p, "sword_and_shield").hunter_hp), " ", plain)
	p.revision = 1
	if not Rules.valid(p):printerr("seed profile invalid");quit(1);return
	print("PROFILE ", JSON.stringify(p))
	quit(0)
