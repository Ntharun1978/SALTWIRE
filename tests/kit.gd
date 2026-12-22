class_name TestKit
## Shared helpers. Each test uses its own save folder and settings file.


static func fresh(tree: SceneTree, name: String = "t") -> void:
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	Dialogue.reset()
	# Several test runs can go on at once, so the process number is part of the name.
	name += "_%d" % OS.get_process_id()
	SaveStore.dir = "user://tests/%s" % name
	DirAccess.make_dir_recursive_absolute("user://tests")
	if DirAccess.dir_exists_absolute(SaveStore.dir):
		for f: String in DirAccess.get_files_at(SaveStore.dir):
			DirAccess.remove_absolute(SaveStore.dir + "/" + f)
	Settings.path = "user://tests/%s.cfg" % name
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)
	Settings.load_file()
	Settings.set_value("setup_done", true)
	InputActions.release_all()
	tree.paused = false


static func frames(tree: SceneTree, n: int) -> void:
	for i: int in n:
		await tree.physics_frame


static func finish(ids: Array) -> void:
	for id: String in ids:
		QuestBook.complete(id)


static func sweep() -> void:
	## Removes what this run left in the save folder.
	var mine: String = "_%d" % OS.get_process_id()
	for f: String in DirAccess.get_files_at("user://tests"):
		if f.ends_with(mine + ".cfg"):
			DirAccess.remove_absolute("user://tests/" + f)
	for d: String in DirAccess.get_directories_at("user://tests"):
		if d.ends_with(mine):
			for f: String in DirAccess.get_files_at("user://tests/" + d):
				DirAccess.remove_absolute("user://tests/%s/%s" % [d, f])
			DirAccess.remove_absolute("user://tests/" + d)
