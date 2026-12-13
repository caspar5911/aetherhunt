extends SceneTree
## Test helper: prints `PROFILE <json>` for a fresh, valid profile of the given owner raised to the given adventurer
## level, at revision 1, for a test to commit into a temporary trusted store. Args: owner level
const Rules := preload("res://simulation/progression_rules.gd")
const Growth := preload("res://content/adventure_growth.gd")
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var p := Rules.fresh(args[0])
	var xp := 0
	while Growth.level(xp) < int(args[1]): xp += 10
	p.adventure.xp = xp
	p.revision = 1
	if not Rules.valid(p):printerr("seed profile invalid");quit(1);return
	print("PROFILE ", JSON.stringify(p))
	quit(0)
