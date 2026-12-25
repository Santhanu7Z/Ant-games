extends SceneTree
## Run a single suite: godot --headless --path . --script tests/run_one.gd -- --ant-game-test suite=combat
var failures := 0
func check(ok: bool, what: String) -> void:
	failures += 0 if ok else 1
	print(("PASS: " if ok else "FAIL: ") + what)
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("suite="):
			await load("res://tests/suites/%s.gd" % arg.trim_prefix("suite=")).new().run(self, self)
	print("SUITE DONE: %d failure(s)" % failures)
	quit(1 if failures else 0)
