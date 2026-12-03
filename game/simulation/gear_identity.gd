extends RefCounted

## Resolve the equipped gear for `weapon` from `profile`.
## Resolution per slot (weapon/helm/body/boots), in strict order:
##   1. profile.equipped[slot] -> owned item ID (String)
##   2. profile.items[item_id].recipe -> recipe ID (String)
##   3. known recipe: recipes[recipe_id] must exist, its "slot" must equal slot,
##      and for slot "weapon", recipes[recipe_id].weapon must equal `weapon`.
## Any failure at any step yields "" for that slot.
## Never reads cosmetic/metadata fields of items. Never mutates inputs.
static func from_profile(profile: Dictionary, weapon: String, recipes: Dictionary) -> Dictionary:
	var out := {"weapon": "", "helm": "", "body": "", "boots": ""}
	if typeof(profile) != TYPE_DICTIONARY:
		return out
	var equipped: Variant = profile.get("equipped")
	var items: Variant = profile.get("items")
	if typeof(equipped) != TYPE_DICTIONARY or typeof(items) != TYPE_DICTIONARY:
		return out
	for slot: String in ["weapon", "helm", "body", "boots"]:
		var item_id: Variant = equipped.get(slot)
		if typeof(item_id) != TYPE_STRING or item_id == "":
			continue
		var item: Variant = items.get(item_id)
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var recipe_id: Variant = item.get("recipe")
		if typeof(recipe_id) != TYPE_STRING or recipe_id == "":
			continue
		var rec: Variant = recipes.get(recipe_id)
		if typeof(rec) != TYPE_DICTIONARY:
			continue
		if rec.get("slot") != slot:
			continue
		if slot == "weapon" and rec.get("weapon") != weapon:
			continue
		out[slot] = recipe_id
	return out

## Accepts ONLY a Dictionary with exactly the 4 keys
## weapon/helm/body/boots; each value a String that is "" or a known
## recipe ID whose "slot" matches the key, and whose "weapon" matches
## `weapon` when the key is "weapon". Anything else -> false.
static func valid(gear: Variant, weapon: String, recipes: Dictionary) -> bool:
	if typeof(gear) != TYPE_DICTIONARY:
		return false
	if gear.size() != 4:
		return false
	for slot: String in ["weapon", "helm", "body", "boots"]:
		if not gear.has(slot):
			return false
		var v: Variant = gear[slot]
		if typeof(v) != TYPE_STRING:
			return false
		if v == "":
			continue
		var rec: Variant = recipes.get(v)
		if typeof(rec) != TYPE_DICTIONARY:
			return false
		if rec.get("slot") != slot:
			return false
		if slot == "weapon" and rec.get("weapon") != weapon:
			return false
	return true

static func empty() -> Dictionary:return {weapon="",helm="",body="",boots=""}
