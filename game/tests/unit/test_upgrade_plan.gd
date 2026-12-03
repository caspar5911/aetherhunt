extends "res://tests/test_case.gd"
## One-tap upgrades follow the existing crafting rules: each step the plan proposes is accepted by the rules, the
## tracks end where the recipes end, and every step makes the hunter stronger.

const Rules := preload("res://simulation/progression_rules.gd")
const Plan := preload("res://client/ui/upgrade_plan.gd")


func _apply(p: Dictionary, op: String, type: String, payload: Dictionary) -> Dictionary:
	var r: Dictionary = Rules.apply(p, op, type, payload)
	check(r.ok, "%s %s accepted (%s)" % [type, str(payload), r.get("reason", "")])
	return r.profile if r.ok else p


func _upgrade(p: Dictionary, step: Dictionary, n: int) -> Dictionary:
	var before: Array = p.items.keys()
	p = _apply(p, "craft-%d" % n, "craft", {"recipe": step.recipe, "source": step.source})
	for e in Plan.best_equips(p, "sword_and_shield"):
		p = _apply(p, "equip-%d-%s" % [n, e.slot], "equip", e)
	check(p.items.size() >= before.size(), "the upgrade added or replaced an item")
	return p


func test_weapon_and_armor_tracks() -> void:
	var p: Dictionary = Rules.fresh("tester")
	for id in ["bristleback_common", "bristleback_part"]:
		p.inventory[id] = 30
	check(Plan.weapon_level(p, "sword_and_shield") == 0 and Plan.armor_level(p) == 0, "a new hunter starts at level 0")
	var hp0 := float(Rules.resolve(p, "sword_and_shield").hunter_hp)
	var dmg0 := float(Rules.resolve(p, "sword_and_shield").chain[0].damage)
	var n := 0
	while not Plan.next_weapon(p, "sword_and_shield").is_empty() and n < 5:
		var step := Plan.next_weapon(p, "sword_and_shield")
		check(Plan.can_pay(p, step.cost), "weapon step %s is affordable" % step.recipe)
		var dmg := float(Rules.resolve(p, "sword_and_shield").chain[0].damage)
		p = _upgrade(p, step, n)
		check(float(Rules.resolve(p, "sword_and_shield").chain[0].damage) > dmg, "weapon step %d hits harder" % n)
		n += 1
	check(Plan.weapon_level(p, "sword_and_shield") == Plan.weapon_max(), "the weapon track ends at its top level")
	n = 10
	while not Plan.next_armor(p).is_empty() and n < 15:
		var step := Plan.next_armor(p)
		var hp := float(Rules.resolve(p, "sword_and_shield").hunter_hp)
		p = _upgrade(p, step, n)
		check(float(Rules.resolve(p, "sword_and_shield").hunter_hp) > hp, "armor step %s adds health" % step.slot)
		n += 1
	check(Plan.armor_level(p) == Plan.armor_max(), "the armor track ends with helm, body and boots")
	check(float(Rules.resolve(p, "sword_and_shield").hunter_hp) > hp0 and float(Rules.resolve(p, "sword_and_shield").chain[0].damage) > dmg0,
		"fully upgraded is stronger in both")
	check(Plan.weapon_level(p, "aether_staff") == 0, "each weapon kit has its own weapon track")


func test_progress_and_names() -> void:
	var p: Dictionary = Rules.fresh("tester")
	var step := Plan.next_weapon(p, "sword_and_shield")
	check(not Plan.can_pay(p, step.cost) and Plan.progress(p, step.cost) == 0.0, "no materials: not affordable, empty bar")
	p.inventory["bristleback_common"] = 1
	check(Plan.progress(p, step.cost) > 0.0 and Plan.progress(p, step.cost) < 1.0, "some materials: a partly filled bar")
	check(Plan.cost_text(p, step.cost).contains("Bristleback Hide 1/"), "the cost reads in friendly names (%s)" % Plan.cost_text(p, step.cost))
	check(Plan.material_name("moss_golem_rare") == "Golem Core", "materials have friendly names")
	# paying with the monster that can afford it
	p.inventory = {"moss_golem_common": 5, "moss_golem_part": 3}
	check(String(Plan.next_armor(p).recipe).begins_with("moss_golem"), "armor is paid with the materials you have")

func test_every_hunted_species_can_supply_the_next_upgrade() -> void:
	for species in ["bristleback","moss_golem","bogfrog","gloomling","emberwing","sporeling"]:
		var p: Dictionary=Rules.fresh("tester")
		p.inventory={species+"_common":2,species+"_part":1}
		for weapon in ["sword_and_shield","aether_staff","marksman","crusher"]:
			var step: Dictionary=Plan.next_weapon(p,weapon)
			check(String(step.recipe).begins_with(species+"_"),species+" materials support "+weapon+" upgrade")
			check(Plan.can_pay(p,step.cost),"Suggested weapon upgrade is actually payable")
		check(String(Plan.next_armor(p).recipe).begins_with(species+"_"),species+" materials support armor upgrade")
