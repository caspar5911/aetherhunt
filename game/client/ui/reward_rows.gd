extends RefCounted

const ESSENCE_IDS := ["rampage", "mossguard", "bounce", "spite", "kindle", "rot"]
const KIND_RANK := {"card": 0, "essence": 1, "rare": 2, "part": 3, "common": 4}

static func reward_rows(rewards: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for key: Variant in rewards.keys():
		if not (key is String or key is StringName):
			continue
		var value: Variant = rewards[key]
		if value is bool or not value is int:
			continue
		if value <= 0:
			continue
		var id := String(key)
		var kind := "common"
		if id.ends_with("_card"):
			kind = "card" # (a monster card leads the list: it is the rarest drop)
		elif ESSENCE_IDS.has(id):
			kind = "essence"
		elif id.ends_with("_rare"):
			kind = "rare"
		elif id.ends_with("_part"):
			kind = "part"
		rows.append({"id": id, "count": value, "kind": kind})
	rows.sort_custom(_row_less)
	return rows

static func _row_less(a: Dictionary, b: Dictionary) -> bool:
	var ra: int = KIND_RANK[a["kind"]]
	var rb: int = KIND_RANK[b["kind"]]
	if ra != rb:
		return ra < rb
	return a["id"] < b["id"]