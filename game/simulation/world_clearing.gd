extends "res://simulation/world_map.gd"
## The round training clearing: a circle of `radius` around the origin with rocks. Exactly the original circle rules
## (world_rules.gd sweep and push-out), so every combat test, regression and balance bot keeps its meaning.

const WorldRules := preload("res://simulation/world_rules.gd")

var radius := 24.0
var camera_radius := 24.0


func _init(arena_radius: float = 24.0, scenery: Array = [], camp_at: Vector2 = Vector2(0, 10),
		monster_at: Vector2 = Vector2(0, -9)) -> void:
	id = &"clearing"
	walled = true
	radius = arena_radius
	camera_radius = arena_radius
	obstacles = scenery
	camp = camp_at
	monster_start = monster_at
	hunter_start = camp_at + Vector2(0, -4)


func inside(p: Vector2, r: float) -> bool:
	return p.length() <= radius - r


func sweep(start: Vector2, delta: Vector2, r: float, blockers: Array) -> Vector2:
	return WorldRules.sweep(start, delta, r, radius, blockers)


func push_out(next: Vector2, r: float, blockers: Array) -> Array:
	var bumped := false
	var limit := radius - r
	if next.length() > limit:
		next = next.normalized() * limit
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
	return p.limit_length(radius - r)


func area_of(p: Vector2) -> StringName:
	return &"clearing" if p.length() <= radius else &""


func camera_point(p: Vector2) -> Vector2:
	return p.limit_length(camera_radius) if camera_radius > 0.0 else p
