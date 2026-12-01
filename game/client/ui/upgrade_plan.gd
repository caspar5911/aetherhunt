extends RefCounted
## One-tap upgrades on top of the existing crafting rules (no rule change, nothing new to save): the player sees two
## tracks, Weapon and Armor, each with one button. Underneath, "Upgrade weapon" crafts the next weapon recipe for the
## chosen weapon kit (base, then its _2 upgrade) and "Upgrade armor" crafts the next missing piece (helm, body,
## boots), paying with whichever monster's materials can afford it; the new item is then equipped.
## Also: friendly names for materials.

const Content := preload("res://content/progression_content.gd")
const SPECIES := ["bristleback", "moss_golem"]
const ARMOR_SLOTS := ["helm", "body", "boots"]
const NAMES := {
	"bristleback_common": "Bristleback Hide", "bristleback_part": "Bristleback Tusk", "bristleback_rare": "Boar Heart",
	"moss_golem_common": "Mossstone", "moss_golem_part": "Golem Plate", "moss_golem_rare": "Golem Core",
	"rampage": "Rampage Essence", "mossguard": "Mossguard Essence", "carve_bonus": "Bonus Hide",
}


static func material_name(id: String) -> String:
	return NAMES.get(id, id.replace("_", " ").capitalize())


static func _recipe_of(p: Dictionary, item: String) -> Dictionary:
	return Content.recipes().get(p.items[item].recipe, {}) if p.items.has(item) else {}


## The best owned weapon item for this weapon kit ("" when none): an upgraded (_2) one first.
static func weapon_item(p: Dictionary, weapon: String) -> String:
	var best := ""
	for item in p.items:
		var r := _recipe_of(p, item)
		if r.get("slot", "") == "weapon" and r.get("weapon", "") == weapon:
			if best == "" or String(r.id).ends_with("_2"):
				best = item
	return best


## 0 = starter, 1 = forged, 2 = upgraded (the most there is for now).
static func weapon_level(p: Dictionary, weapon: String) -> int:
	var item := weapon_item(p, weapon)
	if item == "":
		return 0
	return 2 if String(p.items[item].recipe).ends_with("_2") else 1


static func weapon_max() -> int:
	return 2


## How many armor pieces (helm, body, boots) are owned: 0..3.
static func armor_level(p: Dictionary) -> int:
	var n := 0
	for slot in ARMOR_SLOTS:
		if armor_item(p, slot) != "":
			n += 1
	return n


static func armor_max() -> int:
	return ARMOR_SLOTS.size()


static func armor_item(p: Dictionary, slot: String) -> String:
	for item in p.items:
		if _recipe_of(p, item).get("slot", "") == slot:
			return item
	return ""


static func can_pay(p: Dictionary, cost: Dictionary) -> bool:
	for id in cost:
		if int(p.inventory.get(id, 0)) < int(cost[id]):
			return false
	return true


## The first species whose version of a recipe can be paid for, else the first one (so the bar shows progress).
static func _pick_species(p: Dictionary, suffix: String) -> String:
	for species in SPECIES:
		if can_pay(p, Content.recipes()[species + "_" + suffix].cost):
			return species + "_" + suffix
	return SPECIES[0] + "_" + suffix


## The next weapon upgrade: {recipe, source, slot, cost, gain} or {} when it is already at the top.
static func next_weapon(p: Dictionary, weapon: String) -> Dictionary:
	var item := weapon_item(p, weapon)
	var recipes := Content.recipes()
	var recipe_id := ""
	var source := ""
	var current := 0.0
	if item != "":
		var have := String(p.items[item].recipe)
		if have.ends_with("_2"):
			return {}
		recipe_id = have + "_2"
		source = item
		current = float(recipes[have].damage)
	else:
		recipe_id = _pick_species(p, weapon)
	var r: Dictionary = recipes[recipe_id]
	return {recipe = recipe_id, source = source, slot = "weapon", cost = r.cost,
		gain = "+%d%% damage" % roundi((float(r.damage) - current) * 100.0)}


## The next armor piece: {recipe, source, slot, cost, gain} or {} when helm, body and boots are all owned.
static func next_armor(p: Dictionary) -> Dictionary:
	for slot in ARMOR_SLOTS:
		if armor_item(p, slot) == "":
			var recipe_id := _pick_species(p, slot)
			var r: Dictionary = Content.recipes()[recipe_id]
			return {recipe = recipe_id, source = "", slot = slot, cost = r.cost,
				gain = "+%d HP (%s)" % [int(r.hp), slot.capitalize()]}
	return {}


## How close the materials are to paying for a cost, 0..1 (for the progress bar).
static func progress(p: Dictionary, cost: Dictionary) -> float:
	var have := 0.0
	var need := 0.0
	for id in cost:
		need += float(cost[id])
		have += minf(float(p.inventory.get(id, 0)), float(cost[id]))
	return 1.0 if need <= 0.0 else have / need


## "Bristleback Hide 1/2 · Bristleback Tusk 0/1"
static func cost_text(p: Dictionary, cost: Dictionary) -> String:
	var parts := []
	for id in cost:
		parts.append("%s %d/%d" % [material_name(id), mini(int(p.inventory.get(id, 0)), int(cost[id])), int(cost[id])])
	return " · ".join(parts)


## Equip actions that would put the best owned gear on (weapon for this kit, each armor piece). [{slot, item}]
static func best_equips(p: Dictionary, weapon: String) -> Array:
	var out: Array = []
	var w := weapon_item(p, weapon)
	if w != "" and p.equipped.get("weapon", "") != w:
		out.append({slot = "weapon", item = w})
	for slot in ARMOR_SLOTS:
		var a := armor_item(p, slot)
		if a != "" and p.equipped.get(slot, "") != a:
			out.append({slot = slot, item = a})
	return out
