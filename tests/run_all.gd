# Runs every test_*.gd file in res://tests and exits with 1 if anything fails.
# godot --headless --path . --script res://tests/run_all.gd
extends SceneTree

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var failures: int = 0
	var count: int = 0
	var only: Array = Array(OS.get_cmdline_user_args())
	for file: String in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if not only.is_empty() and not only.any(func(w: String) -> bool: return w in file):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			failures += 1
			printerr("FAIL %s did not load" % file)
			continue
		for method: Dictionary in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			count += 1
			# Only the sound tests make sound. See the engine crash in docs/KNOWN_ISSUES.md.
			root.get_node("Audio").set("real", "audio" in file)
			var test: Node = script.new()
			root.add_child(test)
			var error: String = str(await test.call(test_name))
			test.queue_free()
			if error == "":
				print("PASS %s.%s" % [file, test_name])
			else:
				failures += 1
				printerr("FAIL %s.%s: %s" % [file, test_name, error])
	root.get_node("Audio").call("stop_layers", 0.1)
	await create_timer(0.3).timeout
	OS.delay_msec(120)  # the mixer runs in real time and lets go of stopped loops on its next pass
	await create_timer(0.1).timeout
	load("res://tests/kit.gd").sweep()
	print("%d tests, %d failures" % [count, failures])
	quit(1 if failures > 0 or count == 0 else 0)
