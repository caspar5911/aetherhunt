extends SceneTree
## Headless unit test runner (no plugins): runs every test_* method of every script in res://tests/unit/.
## Usage: godot --headless --path game -s res://tests/run_tests.gd   (exit code 0 = all passed)


func _init() -> void:
	var dir := DirAccess.open("res://tests/unit")
	if dir == null:
		push_error("no tests/unit folder")
		quit(2)
		return
	var files := Array(dir.get_files()).filter(func(f: String) -> bool: return f.ends_with(".gd")) as Array
	files.sort()
	var total := 0
	var failed: Array[String] = []
	for f in files:
		var script: GDScript = load("res://tests/unit/" + f)
		if script == null or not script.can_instantiate():
			# (a script that does not parse: fail at once instead of hanging the run)
			printerr("FAIL %s does not load (see the parse error above)" % f)
			quit(1)
			return
		var case: Object = script.new()
		for m in case.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			total += 1
			case.current = "%s.%s" % [f.get_basename(), name]
			var before: int = case.failures.size()
			case.call(name)
			if case.failures.size() > before:
				failed.append_array(case.failures.slice(before))
	for line in failed:
		printerr("FAIL " + line)
	print("%d tests, %d failed" % [total, failed.size()])
	quit(0 if failed.is_empty() else 1)
