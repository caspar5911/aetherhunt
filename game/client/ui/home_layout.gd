extends RefCounted

static func calculate(size: Vector2) -> Dictionary:
	var w := size.x
	var h := size.y
	if not (is_finite(w) and is_finite(h) and w > 0.0 and h > 0.0):
		return {}

	var padding: int = 22 if w >= 900.0 else 16
	var gap: int = 16
	var preview_width: int = 300
	var show_preview: bool = (w >= 1100.0 and h >= 600.0)

	var reserved: int = preview_width + gap if show_preview else 0
	var content_width: int = maxi(int(w) - 2 * padding - reserved, 1)

	var weapon_columns: int = 2 if content_width >= 500 else 1

	var monster_columns: int
	if content_width >= 720:
		monster_columns = 3
	elif content_width >= 440:
		monster_columns = 2
	else:
		monster_columns = 1

	var compact_footer: bool = w < 700.0

	return {
		"padding": padding,
		"gap": gap,
		"preview_width": preview_width,
		"show_preview": show_preview,
		"content_width": content_width,
		"weapon_columns": weapon_columns,
		"monster_columns": monster_columns,
		"compact_footer": compact_footer,
	}
