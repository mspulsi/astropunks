extends SceneTree
## Headless test runner: runs every `test_*` method in res://tests/test_*.gd.
##   godot --headless --path game -s res://tests/run.gd
## Exits with 0 when everything passes, 1 otherwise. A script error inside a
## test (which aborts it silently in GDScript) also counts as a failure.

const DIR := "res://tests/"


class ErrorCatcher extends Logger:
	var errors: Array[String] = []
	var _mutex := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		errors.append("error: %s (%s:%d)" % [rationale if rationale != "" else code, file, line])
		_mutex.unlock()

	func take() -> Array[String]:
		_mutex.lock()
		var out := errors.duplicate()
		errors.clear()
		_mutex.unlock()
		return out


func _initialize() -> void:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var passed := 0
	var failed := 0
	var files := Array(DirAccess.get_files_at(DIR)).filter(
		func(f: String) -> bool: return f.begins_with("test_") and f.ends_with(".gd"))
	files.sort()
	for file: String in files:
		var script: GDScript = load(DIR + file)
		for method: Dictionary in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			catcher.take()
			var case: Object = script.new()
			case.call(test_name)
			var problems: Array[String] = []
			problems.append_array(case.failures)
			problems.append_array(catcher.take())
			if problems.is_empty():
				passed += 1
				print("  ok    %s  %s" % [file, test_name])
			else:
				failed += 1
				print("  FAIL  %s  %s" % [file, test_name])
				for message in problems:
					print("          ", message)
	OS.remove_logger(catcher)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
