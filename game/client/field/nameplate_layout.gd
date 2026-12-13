extends RefCounted
## Keeps field nameplates from covering each other: given each visible plate's screen rectangle and a priority (the
## target first, then the nearest), returns how far up (in screen pixels) to lift each plate so no two overlap.
## Pure, so it is unit-tested; the field scene turns the lift into the label's offset.

## entries: [{id, rect: Rect2 (screen), priority: float (lower places first)}] -> {id: lift in pixels (>= 0)}
static func stack(entries: Array) -> Dictionary:
	var order := entries.duplicate()
	order.sort_custom(func(a, b): return float(a.priority) < float(b.priority) or (float(a.priority) == float(b.priority) and int(a.id) < int(b.id)))
	var placed: Array[Rect2] = []
	var lifts := {}
	for entry in order:
		var rect: Rect2 = entry.rect
		var lift := 0.0
		var moved := true
		var guard := 0
		while moved and guard < 16:
			moved = false
			guard += 1
			for other in placed:
				var shifted := Rect2(rect.position - Vector2(0, lift), rect.size)
				if shifted.grow(-1.0).intersects(other):
					lift += shifted.end.y - other.position.y + 2.0
					moved = true
		placed.append(Rect2(rect.position - Vector2(0, lift), rect.size))
		lifts[entry.id] = lift
	return lifts
