extends RefCounted

const VERSION := "2"
const CONTENT_VERSION := "combat-2"
const MAX_BYTES := 1024
const ACTIONS := ["","attack","skill_1","skill_2","dodge","ultimate"]

static func keys_exact(value: Dictionary, fields: Array) -> bool:
	return value.size() == fields.size() and value.has_all(fields)

static func number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

static func unit(value: Variant) -> bool:
	if not value is Array or value.size() != 2 or not number(value[0]) or not number(value[1]):
		return false
	return Vector2(value[0],value[1]).length_squared() <= 1.000001

static func valid_command(c: Dictionary) -> bool:
	var fields := ["seq","move","aim","action","guard","attack_held"]
	if c.has("revive"):
		fields.append("revive")
		if not c.revive is bool:
			return false
	if not keys_exact(c, fields):
		return false
	return number(c.seq) and c.seq >= 1 and c.seq <= 2147483647 and c.seq == floor(c.seq) \
		and unit(c.move) and unit(c.aim) and c.action is String and c.action in ACTIONS \
		and c.guard is bool and c.attack_held is bool

static func pair(v: Vector2) -> Array:
	return [v.x,v.y]

static func vector(a: Array) -> Vector2:
	return Vector2(a[0],a[1])

static func reject(reason: String) -> Dictionary:
	return {"ok":false, "reason":reason}
