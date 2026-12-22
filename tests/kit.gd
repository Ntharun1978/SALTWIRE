class_name TestKit
## Shared helpers. Each test uses its own save folder and settings file.


static func fresh(tree: SceneTree, name: String = "t") -> void:
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	Dialogue.reset()
	SaveStore.dir = "user://test_%s" % name
	if DirAccess.dir_exists_absolute(SaveStore.dir):
		for f: String in DirAccess.get_files_at(SaveStore.dir):
			DirAccess.remove_absolute(SaveStore.dir + "/" + f)
	Settings.path = "user://test_settings_%s.cfg" % name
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
