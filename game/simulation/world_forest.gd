extends "res://simulation/world_map.gd"
## An open hunting ground made of round areas joined by straight paths (data from game/content/*). A disc may stand
## where it fits entirely inside one area or one path; their union is the walkable ground. Movement is swept in short
## steps and slides along the edge, so walls never feel sticky; scenery circles block as in the clearing.

const Navigation := preload("res://simulation/forest_navigation.gd")
var _navigation := Navigation.new()

const STEP := 0.2 # (metres per sweep sub-step)

var areas: Array = [] # [{id, name, centre: Vector2, radius}]
var landmarks: Array = [] # Authored landmark islands with matching scene/authority footprints.
var paths: Array = [] # [{a, b, half_width}] joining area ids, centre to centre
var camp_area := &""
var tint := {} # (optional ground colours for the client: moss_dark, moss_light, earth, grass)
var nest_area := &""
var camera_margin := 5.0 # (the camera may go this far outside the ground)
var _by_id := {}


func _init(def: Dictionary) -> void:
	id = def.id
	for a in def.areas:
		var area: Dictionary = a.duplicate()
		areas.append(area)
		_by_id[area.id] = area
	for p in def.paths:
		paths.append(p.duplicate())
	obstacles = def.get("rocks", []).duplicate(true)
	landmarks = def.get("landmarks", []).duplicate(true)
	tint = def.get("tint", {}).duplicate()
	for landmark in landmarks:
		for component in landmark.blockers:
			obstacles.append({centre=landmark.centre+component.offset,radius=component.radius,height=component.height,kind=&"landmark"})
	open = true
	camp_area = def.camp_area
	nest_area = def.nest_area
	camp = _by_id[def.camp_area].centre
	camp_radius = float(_by_id[def.camp_area].radius)
	nest = _by_id[def.nest_area].centre
	monster_start = def.monster_start
	hunter_start = def.hunter_start


func area(area_id: StringName) -> Dictionary:
	return _by_id.get(area_id, {})


func _segment(path: Dictionary) -> Array:
	return [(_by_id[path.a].centre as Vector2), (_by_id[path.b].centre as Vector2)]


static func _closest_on(a: Vector2, b: Vector2, p: Vector2) -> Vector2:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return a + ab * t


## How deep inside the ground a disc is (>= 0 means it fits), and the outward direction at the shallowest wall of
## the piece it fits best in.
func _fit(p: Vector2, r: float) -> Array:
	var best := -INF
	var normal := Vector2.ZERO
	for a in areas:
		var off: Vector2 = p - a.centre
		var margin := float(a.radius) - r - off.length()
		if margin > best:
			best = margin
			normal = off.normalized() if off.length_squared() > 0.000001 else Vector2.RIGHT
	for path in paths:
		var seg := _segment(path)
		var q := _closest_on(seg[0], seg[1], p)
		var off := p - q
		var margin := float(path.half_width) - r - off.length()
		if margin > best:
			best = margin
			normal = off.normalized() if off.length_squared() > 0.000001 else _right_of(seg[1] - seg[0])
	return [best, normal]


static func _right_of(d: Vector2) -> Vector2:
	var n := d.normalized()
	return Vector2(-n.y, n.x)


func inside(p: Vector2, r: float) -> bool:
	return _fit(p, r)[0] >= 0.0


func sweep(start: Vector2, delta: Vector2, r: float, blockers: Array) -> Vector2:
	var length := delta.length()
	if length < 0.000001:
		return start
	var steps := maxi(1, ceili(length / STEP))
	var step := delta / float(steps)
	var pos := start
	for i in steps:
		var next := pos + step
		if not inside(next, r):
			# (slide: drop the part of the step that pushes out through the nearest wall, then settle on the nearest
			# legal point, which also absorbs rounding exactly at an edge or where an area meets a path)
			var n: Vector2 = _fit(next, r)[1]
			next = clamp_point(pos + step - n * maxf(0.0, step.dot(n)), r)
		var blocker := _blocking(next, r, blockers)
		if not blocker.is_empty():
			# (slide around a rock or body: drop the part of the step heading into it)
			var c: Vector2 = blocker.centre
			var away: Vector2 = (next - c).normalized() if next.distance_squared_to(c) > 0.000001 else (pos - c).normalized()
			var along := (next - pos) - away * minf(0.0, (next - pos).dot(away))
			# (then settle just on the blocker's edge: the curve would otherwise leave it a hair inside)
			next = c + (pos + along - c).normalized() * (r + float(blocker.radius) + 0.0001)
			if next.distance_to(pos) > (step.length() * 1.5) or not inside(next, r) \
					or not _blocking(next, r, blockers).is_empty():
				break
		if next.distance_squared_to(pos) < 0.00000001:
			break
		pos = next
	return pos


## The first blocker a disc at p would overlap ({} when none).
static func _blocking(p: Vector2, r: float, blockers: Array) -> Dictionary:
	for o in blockers:
		if p.distance_to(o.centre) < r + float(o.radius):
			return o
	return {}


func push_out(next: Vector2, r: float, blockers: Array) -> Array:
	var bumped := false
	if not inside(next, r):
		next = clamp_point(next, r)
		bumped = true
	for o in blockers:
		var c: Vector2 = o.centre
		var min_d := float(o.radius) + r
		var d := next.distance_to(c)
		if d < min_d:
			next = c + (next - c).normalized() * min_d if d > 0.001 else c + Vector2(min_d, 0)
			bumped = true
	return [next, bumped]


func clamp_point(p: Vector2, r: float) -> Vector2:
	if inside(p, r):
		return p
	var best := p
	var best_d := INF
	for a in areas:
		var c: Vector2 = a.centre
		var q := c + (p - c).limit_length(maxf(0.0, float(a.radius) - r - 0.001))
		if q.distance_to(p) < best_d:
			best = q
			best_d = q.distance_to(p)
	for path in paths:
		var seg := _segment(path)
		var on := _closest_on(seg[0], seg[1], p)
		var q := on + (p - on).limit_length(maxf(0.0, float(path.half_width) - r - 0.001))
		if q.distance_to(p) < best_d:
			best = q
			best_d = q.distance_to(p)
	return best


func area_of(p: Vector2) -> StringName:
	var best := &""
	var best_d := INF
	for a in areas:
		var d: float = p.distance_to(a.centre)
		if d <= float(a.radius) and d < best_d:
			best = a.id
			best_d = d
	return best


func camera_point(p: Vector2) -> Vector2:
	return clamp_point(p, -camera_margin)


## Neighbouring area ids of an area (through paths).
func neighbours(area_id: StringName) -> Array:
	var out: Array = []
	for path in paths:
		if path.a == area_id:
			out.append(path.b)
		elif path.b == area_id:
			out.append(path.a)
	return out


## The area ids from one area to another, both included (breadth-first over paths; [] if unreachable).
func area_route(from_id: StringName, to_id: StringName) -> Array:
	if from_id == to_id:
		return [from_id]
	var came := {from_id: &""}
	var queue: Array = [from_id]
	while not queue.is_empty():
		var cur: StringName = queue.pop_front()
		for n in neighbours(cur):
			if came.has(n):
				continue
			came[n] = cur
			if n == to_id:
				var route: Array = [to_id]
				var back: StringName = cur
				while back != &"":
					route.push_front(back)
					back = came[back]
				return route
			queue.append(n)
	return []


## The area a point belongs to, or the nearest one when it is on a path.
func nearest_area(p: Vector2) -> StringName:
	var best := &""
	var best_d := INF
	for a in areas:
		var d: float = p.distance_to(a.centre) - float(a.radius)
		if d < best_d:
			best = a.id
			best_d = d
	return best


## Clear direct movement or a cached obstacle-aware detour over the same walkable ground.
func next_waypoint(from: Vector2, to: Vector2, r: float) -> Vector2:
	return _navigation.next_waypoint(self,from,to,r)

## Builds the path grid for a body radius ahead of play (see forest_navigation.gd prewarm).
func prewarm_navigation(r: float) -> void:_navigation.prewarm(self,r)
func navigation_ready(r: float) -> bool:return _navigation.has_grid(r)


## Is the straight segment from a to b walkable for a disc of radius r (sampled every half metre)?
func clear_line(a: Vector2, b: Vector2, r: float) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.5))
	for i in n + 1:
		if not inside(a.lerp(b, float(i) / float(n)), r):
			return false
	return true
