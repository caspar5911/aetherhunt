extends RefCounted

const CLEARING_RADIUS := 26.0

static func clearing_layout() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trees := []
	var rocks := []
	for i in 34:
		var angle := TAU * float(i) / 34.0 + rng.randf_range(-0.05, 0.05)
		var distance := CLEARING_RADIUS + rng.randf_range(-1.5, 3.0)
		trees.append({"centre":Vector2.from_angle(angle) * distance,"scale":rng.randf_range(0.8,1.35)})
	for i in 7:
		var angle := rng.randf() * TAU
		var distance := rng.randf_range(8.0,CLEARING_RADIUS - 4.0)
		var scale := rng.randf_range(0.6,1.6)
		rocks.append({"centre":Vector2.from_angle(angle) * distance,"scale":scale,"radius":0.75 * scale})
	return {"trees":trees,"rocks":rocks}

## Sweep a moving disc against the arena and inflated circular blockers.
static func sweep(start: Vector2, delta: Vector2, radius: float, arena_radius: float, obstacles: Array) -> Vector2:
	var distance := delta.length()
	if distance < 0.000001:
		return start
	var direction := delta / distance
	var limit := arena_radius - radius
	if (start + delta).length_squared() > limit * limit:
		var along := start.dot(direction)
		var exit_distance := -along + sqrt(maxf(0.0, along * along + limit * limit - start.length_squared()))
		distance = clampf(exit_distance, 0.0, distance)
	for obstacle in obstacles:
		var relative: Vector2 = start - obstacle.centre
		var approach := relative.dot(direction)
		if approach >= 0:
			continue
		var r := radius + float(obstacle.radius)
		var discriminant := approach * approach - relative.length_squared() + r * r
		if discriminant >= 0:
			var hit := -approach - sqrt(discriminant)
			distance = minf(distance, maxf(0, hit - 0.0001))
	return start + direction * distance
