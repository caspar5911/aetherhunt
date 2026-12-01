extends SceneTree
## Explicit trusted development-operator tool. Stop the old authority before invoking; never exposed to clients.
const Rules := preload("res://simulation/progression_rules.gd")
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[2] != "--confirm-authority-stopped" or args[0].is_empty() or args[1].is_empty():
		printerr("Recovery requires OWNER EXPECTED_OLD_SCOPE --confirm-authority-stopped; stop the old authority first")
		quit(1)
		return
	var store := preload("res://network/trusted_progression_store.gd").new()
	var loaded: Dictionary = store.load_owner(args[0])
	if not loaded.ok:
		printerr("Recovery refused: "+loaded.reason)
		quit(1)
		return
	var p: Dictionary = loaded.profile
	if p.active == "" and p.hunts.has(args[1]) and p.hunts[args[1]].result != "":
		print("Recovery: scope already closed; original result preserved")
		quit(0)
		return
	if p.active != args[1] or not p.hunts.has(args[1]):
		printerr("Recovery refused: expected active scope does not match")
		quit(1)
		return
	var adapter := preload("res://network/hunt_progression.gd").new(store,p)
	adapter.hunt = args[1]
	adapter.monster = p.hunts[args[1]].monster
	# Canonical interruption receipt: no time/win claim; parts already committed remain owned.
	adapter.abandon(1)
	if adapter.error != "" or adapter.profile.active != "":
		printerr("Recovery not acknowledged: "+adapter.error+"; retry the exact command")
		quit(1)
		return
	print("Recovery: interrupted scope closed as failed; committed materials retained")
	quit(0)
