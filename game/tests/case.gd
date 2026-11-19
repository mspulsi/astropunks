extends RefCounted
## Base for test files. Each `test_*` method runs on a fresh instance;
## failed checks are collected in `failures` and reported by run.gd.

var failures: Array[String] = []
## Set to a reason to report the test as skipped instead of passed or failed.
var skipped := ""


## The running SceneTree, for tests that need nodes (e.g. HTTP requests).
func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message := "") -> void:
	if actual != expected:
		failures.append("%s: expected %s, got %s" % [message, expected, actual])


func check_near(actual: float, expected: float, message := "", tolerance := 0.01) -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s: expected %s ± %s, got %s" % [message, expected, tolerance, actual])
