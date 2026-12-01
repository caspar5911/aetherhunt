extends SceneTree
var adapter: RefCounted
var deadline := 0
var next_retry := 0
func _initialize() -> void:
	var store := preload("res://network/trusted_progression_store.gd").new()
	adapter = preload("res://network/hunt_progression.gd").new(store,preload("res://simulation/progression_rules.gd").fresh("fixture-retry"))
	var started := Time.get_ticks_msec()
	adapter.begin("retry-hunt","bristleback","sword_and_shield")
	if adapter.error == "" or adapter.profile.revision != 0 or adapter.pending.size() != 1 or Time.get_ticks_msec()-started > 180:
		printerr("FAIL service outage falsely acknowledged or blocked too long")
		quit(1)
		return
	print("READY_RETRY")
	deadline = Time.get_ticks_msec()+10000

func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() >= deadline:
		printerr("FAIL outage recovery timed out")
		quit(1)
		return false
	if Time.get_ticks_msec() >= next_retry:
		adapter.retry()
		next_retry = Time.get_ticks_msec()+200
		if adapter.pending.is_empty():
			print("Trusted outage/retry: committed once after recovery")
			quit(0)
	return false
