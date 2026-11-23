extends SceneTree
## Headless test runner: runs every `test_*` method in res://tests/test_*.gd.
##   godot --headless --path game -s res://tests/run.gd
## Exits with 0 when everything passes, 1 otherwise. A script error inside a
## test (which aborts it silently in GDScript) also counts as a failure.
## Tests may be coroutines (they are awaited) and may skip themselves.
## Run a subset (substring of file or test name):  ... -s res://tests/run.gd -- --only=<text>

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
	await process_frame  # let the tree start, so tests can use nodes such as HTTPRequest
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var passed := 0
	var failed := 0
	var skipped := 0
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	var files := Array(DirAccess.get_files_at(DIR)).filter(
		func(f: String) -> bool: return f.begins_with("test_") and f.ends_with(".gd"))
	files.sort()
	for file: String in files:
		var script: GDScript = load(DIR + file)
		if script == null or not script.can_instantiate():
			failed += 1
			print("  FAIL  %s  (does not compile; see the errors above)" % file)
			catcher.take()
			continue
		for method: Dictionary in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_") or (only != "" and not only in file + " " + test_name):
				continue
			catcher.take()
			var case: Object = script.new()
			await case.call(test_name)
			if case.skipped != "":
				skipped += 1
				print("  skip  %s  %s  (%s)" % [file, test_name, case.skipped])
				catcher.take()
				continue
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
	print("\n%d passed, %d failed, %d skipped" % [passed, failed, skipped])
	quit(1 if failed > 0 else 0)
