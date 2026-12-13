extends RefCounted
## One-tap upgrades on top of the existing crafting rules (no rule change, nothing new to save): the player sees two
## tracks, Weapon and Armor, each with one button. Underneath, "Upgrade weapon" crafts the next weapon recipe for the
## chosen weapon kit (forged base, then levels 2, 3 and 4) and "Upgrade armor" crafts the next missing piece (helm,
## body, boots), then reinforces each piece; the new item is then equipped. A new item is paid with whichever monster's
## materials can afford it; an upgrade stays with the item's own monster.
## Also: friendly names for materials, and where to find what is missing.

const Content := preload("res://content/progression_content.gd")
const SPECIES := Content.SPECIES
const ARMOR_SLOTS := ["helm", "body", "boots"]
const NAMES := {
	"bristleback_common": "Bristleback Hide", "bristleback_part": "Bristleback Tusk", "bristleback_rare": "Boar Heart",
	"moss_golem_common": "Mossstone", "moss_golem_part": "Golem Plate", "moss_golem_rare": "Golem Core",
	"bogfrog_common": "Slick Hide", "bogfrog_part": "Frog Tongue", "bogfrog_rare": "Bog Pearl",
	"gloomling_common": "Gloom Pelt", "gloomling_part": "Gloom Claw", "gloomling_rare": "Shade Heart",
	"emberwing_common": "Ember Scale", "emberwing_part": "Wing Membrane", "emberwing_rare": "Flame Gland",
	"sporeling_common": "Spore Cap", "sporeling_part": "Fungal Stalk", "sporeling_rare": "Spore Heart",
	"rampage": "Rampage Essence", "mossguard": "Mossguard Essence", "carve_bonus": "Bonus Hide",
}
const MONSTER_NAMES := {"bristleback": "Bristleback", "moss_golem": "Moss Golem", "bogfrog": "Bogfrog",
	"gloomling": "Gloomling", "emberwing": "Emberwing", "sporeling": "Sporeling"}


## Card choices for the Forge page, one per equipped piece: what it holds, or which owned cards fit its empty socket.
## [{slot, item, card ("" = empty), fits: [card ids owned and allowed in this slot]}], weapon first.
static func card_slots(p: Dictionary) -> Array:
	var out := []
	for slot in ["weapon", "helm", "body", "boots"]:
		var item: String = p.get("equipped", {}).get(slot, "")
		if item == "" or not p.items.has(item): continue
		var fits := []
		var card: String = p.items[item].get("card", "")
		if card == "":
			for id in Content.CARDS:
				if int(p.inventory.get(id, 0)) > 0 and slot in Content.CARDS[id].slots: fits.append(id)
		out.append({slot = slot, item = item, card = card, fits = fits})
	return out


## The card album: [{id, name, text, slots, found, owned, socketed, where}] for every card in content order. A card
## counts as found once its id is in the inventory (socketing keeps the id at zero) or an item holds it.
static func card_album(p: Dictionary) -> Array:
	var out := []
	for id in Content.CARDS:
		var card: Dictionary = Content.CARDS[id]
		var socketed := 0
		for item in p.get("items", {}).values():
			if String(item.get("card", "")) == id: socketed += 1
		var owned := int(p.get("inventory", {}).get(id, 0))
		var monster: String = MONSTER_NAMES.get(String(card.species), String(card.species).capitalize())
		var where := "%s boss wins (%d%%)" % [monster, Content.BOSS_CARD_PERCENT]
		if String(card.species) in ["bristleback", "bogfrog", "sporeling"]:
			where = "%s field defeats (%d%%) and boss wins" % [monster, Content.CARD_PERCENT]
		elif String(card.species) in ["gloomling", "emberwing"]:
			where = "%s on Ember Ridge (%d%%) and boss wins" % [monster, Content.CARD_PERCENT]
		out.append({id = id, name = String(card.name), text = String(card.text), slots = card.slots, owned = owned,
			socketed = socketed, found = p.get("inventory", {}).has(id) or socketed > 0, where = where})
	return out


static func material_name(id: String) -> String:
	return NAMES.get(id, id.replace("_", " ").capitalize())


static func _recipe_of(p: Dictionary, item: String) -> Dictionary:
	return Content.recipes().get(p.items[item].recipe, {}) if p.items.has(item) else {}


static func _level(p: Dictionary, item: String) -> int:
	return 0 if item == "" else Content.level_of(String(p.items[item].recipe))


## The best owned weapon item for this weapon kit ("" when none): the highest level.
static func weapon_item(p: Dictionary, weapon: String) -> String:
	var best := ""
	for item in p.items:
		var r := _recipe_of(p, item)
		if r.get("slot", "") == "weapon" and r.get("weapon", "") == weapon and _level(p, item) > _level(p, best):
			best = item
	return best


## 0 = starter, 1 = forged, 2..4 = upgraded.
static func weapon_level(p: Dictionary, weapon: String) -> int:
	return _level(p, weapon_item(p, weapon))


static func weapon_max() -> int:
	return 1 + Content.WEAPON_LEVELS.size()


## Armor progress 0..6: each of helm, body and boots counts 1 when forged and 2 when reinforced.
static func armor_level(p: Dictionary) -> int:
	var n := 0
	for slot in ARMOR_SLOTS:
		n += _level(p, armor_item(p, slot))
	return n


static func armor_max() -> int:
	return ARMOR_SLOTS.size() * 2


## The best owned piece for an armor slot ("" when none).
static func armor_item(p: Dictionary, slot: String) -> String:
	var best := ""
	for item in p.items:
		if _recipe_of(p, item).get("slot", "") == slot and _level(p, item) > _level(p, best):
			best = item
	return best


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
		var level := Content.level_of(have)
		if level >= weapon_max():
			return {}
		recipe_id = "%s_%d" % [Content.base_of(have), level + 1]
		source = item
		current = float(recipes[have].damage)
	else:
		recipe_id = _pick_species(p, weapon)
	var r: Dictionary = recipes[recipe_id]
	return {recipe = recipe_id, source = source, slot = "weapon", cost = r.cost,
		gain = "+%d%% damage" % roundi((float(r.damage) - current) * 100.0)}


## The next armor step: a missing piece first (helm, body, boots), then reinforcing each piece.
## {recipe, source, slot, cost, gain} or {} when every piece is reinforced.
static func next_armor(p: Dictionary) -> Dictionary:
	var recipes := Content.recipes()
	for slot in ARMOR_SLOTS:
		if armor_item(p, slot) == "":
			var recipe_id := _pick_species(p, slot)
			var r: Dictionary = recipes[recipe_id]
			return {recipe = recipe_id, source = "", slot = slot, cost = r.cost,
				gain = "+%d HP (%s)" % [int(r.hp), slot.capitalize()]}
	for slot in ARMOR_SLOTS:
		var item := armor_item(p, slot)
		if _level(p, item) < 2:
			var have := String(p.items[item].recipe)
			var r: Dictionary = recipes[have + "_2"]
			return {recipe = have + "_2", source = item, slot = slot, cost = r.cost,
				gain = "+%d HP (reinforced %s)" % [int(r.hp) - int(recipes[have].hp), slot.capitalize()]}
	return {}


## Where to get what a cost still lacks, e.g. "Hunt Bristleback. Boar Heart: Alpha/Elder wins and Today's Trial."
static func hint(p: Dictionary, cost: Dictionary) -> String:
	var monsters := []
	var rares := []
	for id in cost:
		if int(p.inventory.get(id, 0)) >= int(cost[id]):
			continue
		var species := String(id).left(String(id).rfind("_"))
		var monster: String = MONSTER_NAMES.get(species, species.capitalize())
		if monster not in monsters:
			monsters.append(monster)
		if String(id).ends_with("_rare"):
			rares.append(material_name(id))
	if monsters.is_empty():
		return ""
	var text := "Hunt " + " or ".join(monsters) + "."
	if not rares.is_empty():
		text += " %s: guaranteed from Alpha and Elder wins and Today's Trial." % ", ".join(rares)
	return text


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
