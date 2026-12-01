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

## A vault passes through the monster in flight. On impact find a legal contact point
## against its current body, testing scenery and the boundary along the correction.
static func landing_contact(pos: Vector2, body: Dictionary, radius: float, arena: float,
		obstacles: Array, fallback: Vector2) -> Vector2:
	var offset: Vector2 = pos - body.centre
	var separation := radius + float(body.radius)
	if offset.length_squared() >= separation * separation:
		return pos
	var radial := offset.normalized() if offset.length_squared() > 0.000001 else fallback.normalized()
	if radial == Vector2.ZERO:
		radial = Vector2.RIGHT
	for i in 64:
		var rotation_step := ceili(i / 2.0) * (1 if i % 2 else -1)
		var target: Vector2 = body.centre + radial.rotated(rotation_step * TAU / 64.0) * (separation + 0.0001)
		var candidate := sweep(pos, target - pos, radius, arena, obstacles)
		if candidate.distance_squared_to(body.centre) >= separation * separation:
			return candidate
	return pos
