extends RefCounted

const DECAY := 2.8
const MAX_X := 0.16
const MAX_Y := 0.10

var _trauma := 0.0
var _time := 0.0

func add_impact(amount: float) -> void:
	if is_nan(amount) or amount <= 0.0 or not is_finite(amount):
		return
	_trauma = minf(_trauma + amount, 1.0)

func step(delta: float, strength: float) -> Vector2:
	if is_nan(delta) or delta < 0.0 or not is_finite(delta):
		delta = 0.0
	if strength <= 0.0 or is_nan(strength) or not is_finite(strength):
		reset()
		return Vector2.ZERO
	if _trauma <= 0.0:
		reset()
		return Vector2.ZERO
	_time += delta
	_trauma = maxf(_trauma - DECAY * delta, 0.0)
	if _trauma <= 0.0:
		reset()
		return Vector2.ZERO
	var amp := _trauma * _trauma * clampf(strength, 0.0, 1.0)
	var x := MAX_X * amp * 0.5 * (sin(_time * 31.4) + 0.6 * sin(_time * 57.3 + 1.7))
	var y := MAX_Y * amp * 0.5 * (sin(_time * 43.7 + 0.9) + 0.6 * sin(_time * 71.1))
	if not is_finite(x) or not is_finite(y):
		return Vector2.ZERO
	return Vector2(x, y)

func reset() -> void:
	_trauma = 0.0
	_time = 0.0
