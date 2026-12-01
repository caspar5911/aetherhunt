extends RefCounted
## Ground-plane geometry for combat. Positions are Vector2(x, z) of the 3D world; a facing is a unit Vector2 in the
## same plane. "Right" of a facing d is Vector2(-d.y, d.x) (for d = forward (0, -1), right is +x, as in Godot).
## Shapes are Dictionaries so they can travel in events and over the network:
##   {kind = &"circle", centre, radius}
##   {kind = &"sector", centre, facing, radius, half_angle}   (half_angle in radians)
##   {kind = &"lane", start, facing, length, half_width}      (a rotated rectangle from start along facing)


static func right_of(facing: Vector2) -> Vector2:
	return Vector2(-facing.y, facing.x)


## A point given in a body's local frame (x = right, y = forward) to the world.
static func to_world(origin: Vector2, facing: Vector2, local: Vector2) -> Vector2:
	return origin + right_of(facing) * local.x + facing * local.y


static func circle(centre: Vector2, radius: float) -> Dictionary:
	return {kind = &"circle", centre = centre, radius = radius}


static func sector(centre: Vector2, facing: Vector2, radius: float, half_angle: float) -> Dictionary:
	return {kind = &"sector", centre = centre, facing = facing.normalized(), radius = radius, half_angle = half_angle}


static func lane(start: Vector2, facing: Vector2, length: float, half_width: float) -> Dictionary:
	return {kind = &"lane", start = start, facing = facing.normalized(), length = length, half_width = half_width}


## Does a circle (a hunter, or a monster part) touch this shape?
static func touches(shape: Dictionary, c: Vector2, r: float) -> bool:
	match shape.kind:
		&"cross":
			for arm in shape.arms:
				if touches(arm,c,r):
					return true
			return false
		&"circle":
			return c.distance_to(shape.centre) <= float(shape.radius) + r
		&"sector":
			var to: Vector2 = c - shape.centre
			var d := to.length()
			if d > float(shape.radius) + r:
				return false
			if d <= r:
				return true # (the circle overlaps the sector's tip)
			var angle := absf((shape.facing as Vector2).angle_to(to))
			return angle <= float(shape.half_angle) + asin(clampf(r / d, 0.0, 1.0))
		&"lane":
			var f: Vector2 = shape.facing
			var to: Vector2 = c - shape.start
			var along := to.dot(f)
			var across := absf(to.dot(right_of(f)))
			return along >= -r and along <= float(shape.length) + r and across <= float(shape.half_width) + r
	return false


## The distance used to pick the part a strike lands on: from the shape's origin to the circle's centre.
static func origin_of(shape: Dictionary) -> Vector2:
	return shape.start if shape.kind == &"lane" else shape.centre
