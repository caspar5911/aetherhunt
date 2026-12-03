extends RefCounted

const MIN_SEGMENTS := 4
const MAX_SEGMENTS := 256
const ARC_STEP_LIMIT := TAU / 96.0   # sector arc angular step cap

static func polygon(kind: StringName, radius: float, length: float,
		half_width: float, half_angle: float, segments: int = 96) -> PackedVector2Array:
	# --- validation ---
	if kind in [&"circle",&"sector"] and not (radius > 0.0 and is_finite(radius)):
		return PackedVector2Array()
	if kind == &"lane" and not (length > 0.0 and is_finite(length)
			and half_width > 0.0 and is_finite(half_width)):
		return PackedVector2Array()
	if kind == &"sector" and not (half_angle > 0.0 and half_angle <= PI
			and is_finite(half_angle)):
		return PackedVector2Array()

	var n := clampi(segments, MIN_SEGMENTS, MAX_SEGMENTS)
	var pts := PackedVector2Array()

	match kind:
		&"circle":
			# CCW: angle increases 0 -> TAU
			for i in n:
				var a := TAU * float(i) / float(n)
				pts.append(Vector2(cos(a), sin(a)) * radius)

		&"lane":
			pts.append(Vector2(-half_width,0))
			pts.append(Vector2(half_width,0))
			pts.append(Vector2(half_width,length))
			pts.append(Vector2(-half_width,length))

		&"sector":
			if is_equal_approx(half_angle,PI):return polygon(&"circle",radius,0,0,0,n)
			# Centre vertex first, then arc CCW from (+Y rotated -half_angle)
			# to (+Y rotated +half_angle): start angle PI/2 - half_angle,
			# end angle PI/2 + half_angle, inclusive endpoints.
			pts.append(Vector2.ZERO)
			var steps := maxi(n, ceili(absf(2.0 * half_angle) / ARC_STEP_LIMIT))
			steps = clampi(steps, MIN_SEGMENTS, MAX_SEGMENTS)
			for i in steps + 1:
				var a := PI / 2.0 - half_angle + (2.0 * half_angle) * float(i) / float(steps)
				pts.append(Vector2(cos(a), sin(a)) * radius)
		_:
			return PackedVector2Array()

	return pts
