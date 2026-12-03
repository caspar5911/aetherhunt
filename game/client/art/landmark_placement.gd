# find_anchor.gd
extends RefCounted

## Pure, deterministic anchor search on an orbit around a center point.
## No Nodes, no IO, no side effects. Requires a `world` object exposing:
##   inside(p: Vector2, r: float) -> bool
## where negative radius expands every area/path by -r,
## i.e. tests clearance against the navigable union.

const MIN_ATTEMPTS := 1
const MAX_ATTEMPTS := 128

static func find_anchor(world: RefCounted, center: Vector2, orbit: float, clearance: float, preferred_angle: float, attempts: int = 32) -> Dictionary:
	# --- Validation -------------------------------------------------------
	if world == null:
		return _fail(center)
	if not _is_finite_v(center):
		return _fail(center)
	if not (_is_finite_f(orbit) and orbit > 0.0):
		return _fail(center)
	if not (_is_finite_f(clearance) and clearance >= 0.0):
		return _fail(center)
	if not _is_finite_f(preferred_angle):
		return _fail(center)
	if attempts < MIN_ATTEMPTS or attempts > MAX_ATTEMPTS:
		return _fail(center)

	# --- Deterministic candidate order ------------------------------------
	# Candidate 0: preferred_angle.
	# Then alternate +step, -step with step growing each pair:
	#   +s, -s, +2s, -2s, +3s, -3s, ...
	# s = TAU / attempts so the full circle is covered within `attempts` tries.
	var step: float = TAU / float(attempts)
	var found: bool = false
	var at: Vector2 = center

	for i in range(attempts):
		var angle: float
		if i == 0:
			angle = preferred_angle
		else:
			var k: int = (i + 1) / 2          # 1,1,2,2,3,3,...
			var sign_mul: float = 1.0 if (i % 2 == 1) else -1.0
			angle = preferred_angle + sign_mul * step * float(k)
		var dir := Vector2(cos(angle), sin(angle))
		var point: Vector2 = center + dir * orbit
		if not _is_finite_v(point):
			continue
		# Eligible iff the point does NOT lie inside the navigable union
		# expanded by `clearance` (negative radius). If inside() is false,
		# a circular prop footprint of radius `clearance` at `point` cannot
		# overlap any navigable area or corridor.
		if not world.inside(point, -clearance):
			found = true
			at = point
			break

	if found:
		return {"found": true, "at": at}
	return {"found": false, "at": center}

static func _fail(center: Vector2) -> Dictionary:
	return {"found": false, "at": center}

static func _is_finite_f(v: float) -> bool:
	return not (is_nan(v) or is_inf(v))

static func _is_finite_v(v: Vector2) -> bool:
	return _is_finite_f(v.x) and _is_finite_f(v.y)
