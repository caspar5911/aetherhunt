extends RefCounted

const FALLBACK_DISTANCE := 10.0
const NEAR_MARGIN := 0.2
const BISECT_STEPS := 24

static func fit(points: Array[Vector3], vertical_fov_degrees: float, aspect: float, safe_rect: Rect2, minimum_distance: float, regions: Array[Rect2]=[]) -> Dictionary:
	if not _valid(points, vertical_fov_degrees, aspect, safe_rect, minimum_distance):
		return {"distance": FALLBACK_DISTANCE, "center": Vector2.ZERO}
	if not regions.is_empty():
		if regions.size()!=points.size():return {"distance": FALLBACK_DISTANCE, "center": Vector2.ZERO}
		for region in regions:
			if not _valid([],vertical_fov_degrees,aspect,region,minimum_distance):return {"distance": FALLBACK_DISTANCE, "center": Vector2.ZERO}
	if points.is_empty():
		return {"distance": minimum_distance, "center": Vector2.ZERO}
	var tan_v: float = tan(deg_to_rad(vertical_fov_degrees) * 0.5)
	var tan_h: float = tan_v * aspect
	var max_z: float = -INF
	for p in points:
		max_z = maxf(max_z, p.z)
	var low: float = maxf(minimum_distance, max_z + NEAR_MARGIN)
	var high: float = low
	for _growth in 48:
		if _feasible(points, high, tan_v, tan_h, safe_rect, regions):break
		high *= 2.0
	if not is_finite(high) or not _feasible(points, high, tan_v, tan_h, safe_rect, regions):
		return {"distance": FALLBACK_DISTANCE, "center": Vector2.ZERO}
	for _i in BISECT_STEPS:
		var mid: float = (low + high) * 0.5
		if _feasible(points, mid, tan_v, tan_h, safe_rect, regions):
			high = mid
		else:
			low = mid
	var iv: Dictionary = _intervals(points, high, tan_v, tan_h, safe_rect, regions)
	var cx: Array = iv["x"]
	var cy: Array = iv["y"]
	var center := Vector2((cx[0] + cx[1]) * 0.5, (cy[0] + cy[1]) * 0.5)
	if not center.is_finite():return {"distance": FALLBACK_DISTANCE, "center": Vector2.ZERO}
	return {"distance": high, "center": center}

static func _valid(points: Array[Vector3], fov: float, aspect: float, safe: Rect2, min_d: float) -> bool:
	if not (fov >= 1.0 and fov <= 170.0 and aspect > 0.0 and min_d > 0.0):
		return false
	if not (is_finite(fov) and is_finite(aspect) and is_finite(min_d)):
		return false
	if not (safe.position.x >= 0.0 and safe.position.y >= 0.0 and safe.end.x <= 1.0 and safe.end.y <= 1.0 and safe.size.x > 0.0 and safe.size.y > 0.0):
		return false
	if not (is_finite(safe.position.x) and is_finite(safe.position.y) and is_finite(safe.size.x) and is_finite(safe.size.y)):
		return false
	for p in points:
		if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)):
			return false
	return true

static func _intervals(points: Array[Vector3], d: float, tan_v: float, tan_h: float, safe: Rect2, regions: Array[Rect2]=[]) -> Dictionary:
	var xl := -INF
	var xh := INF
	var yl := -INF
	var yh := INF
	for index in points.size():
		var p: Vector3=points[index]
		var region: Rect2=regions[index] if not regions.is_empty() else safe
		var depth: float = d - p.z
		xl = maxf(xl, p.x - (2.0 * region.end.x - 1.0) * tan_h * depth)
		xh = minf(xh, p.x - (2.0 * region.position.x - 1.0) * tan_h * depth)
		yl = maxf(yl, p.y - (1.0 - 2.0 * region.position.y) * tan_v * depth)
		yh = minf(yh, p.y - (1.0 - 2.0 * region.end.y) * tan_v * depth)
	return {"x": [xl, xh], "y": [yl, yh]}

static func _feasible(points: Array[Vector3], d: float, tan_v: float, tan_h: float, safe: Rect2, regions: Array[Rect2]=[]) -> bool:
	var iv: Dictionary = _intervals(points, d, tan_v, tan_h, safe, regions)
	return iv["x"][0] <= iv["x"][1] and iv["y"][0] <= iv["y"][1]


static func minimum_for_center(points: Array[Vector3], fov: float, aspect: float, safe: Rect2, minimum: float) -> float:
	# Fixed-center guard for urgent outward correction after the normal focus easing.
	if not _valid(points,fov,aspect,safe,minimum) or not safe.has_point(Vector2(.5,.5)):
		return FALLBACK_DISTANCE
	var tan_v := tan(deg_to_rad(fov)*.5)
	var tan_h := tan_v*aspect
	var result := minimum
	for point in points:
		result=maxf(result,point.z+NEAR_MARGIN)
		var x_limit: float=(2*safe.end.x-1)*tan_h if point.x>=0 else (1-2*safe.position.x)*tan_h
		var y_limit: float=(1-2*safe.position.y)*tan_v if point.y>=0 else (2*safe.end.y-1)*tan_v
		if x_limit<=0 or y_limit<=0:return FALLBACK_DISTANCE
		result=maxf(result,point.z+absf(point.x)/x_limit)
		result=maxf(result,point.z+absf(point.y)/y_limit)
	return result if is_finite(result) else FALLBACK_DISTANCE
