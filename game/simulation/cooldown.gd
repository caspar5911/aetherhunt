extends RefCounted
## A skill cooldown. Pure rules, no nodes.

var duration: float
var remaining := 0.0


func _init(duration_: float) -> void:
	duration = duration_


func ready() -> bool:
	return remaining <= 0.0


## Starts the cooldown if it is ready. Returns whether the skill may be used.
func try_use() -> bool:
	if not ready():
		return false
	remaining = duration
	return true


func tick(delta: float) -> void:
	remaining = maxf(0.0, remaining - delta)


## 0 when just used, 1 when ready (for the HUD).
func progress() -> float:
	return 1.0 if duration <= 0.0 else 1.0 - clampf(remaining / duration, 0.0, 1.0)
