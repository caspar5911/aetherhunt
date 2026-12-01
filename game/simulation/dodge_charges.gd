extends RefCounted
## Dodge charges: a hunter has up to `max_charges` dodges; each spent charge comes back after `recharge` seconds,
## one at a time. Pure rules (no nodes): the same code runs on the phone, the future server and the tests.

var max_charges: int
var recharge: float
var charges: int
var _refill_timer := 0.0


func _init(max_charges_: int = 2, recharge_: float = 1.2) -> void:
	max_charges = max_charges_
	recharge = recharge_
	charges = max_charges_


## Spends a charge if one is left. Returns whether the dodge happens.
func try_use() -> bool:
	if charges <= 0:
		return false
	charges -= 1
	return true


## Advances time by `delta` seconds, refilling charges one by one.
func tick(delta: float) -> void:
	if charges >= max_charges:
		_refill_timer = 0.0
		return
	_refill_timer += delta
	while _refill_timer >= recharge and charges < max_charges:
		_refill_timer -= recharge
		charges += 1
	if charges >= max_charges:
		_refill_timer = 0.0


## How far the next charge is from coming back, 0..1 (for the HUD).
func refill_progress() -> float:
	return 1.0 if charges >= max_charges else clampf(_refill_timer / recharge, 0.0, 1.0)
