extends RefCounted
## Base for unit tests: methods named test_* are run by tests/run_tests.gd. Assertions record failures (GDScript has no
## exceptions), so one test can report several problems.

var failures: Array[String] = []
var current := ""


func check(cond: bool, what: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, what])


func check_eq(actual: Variant, expected: Variant, what: String = "") -> void:
	if actual != expected:
		failures.append("%s: %s expected %s, got %s" % [current, what, str(expected), str(actual)])


func check_near(actual: float, expected: float, tolerance: float = 0.0001, what: String = "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s: %s expected %.4f, got %.4f" % [current, what, expected, actual])
