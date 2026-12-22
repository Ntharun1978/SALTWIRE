extends SceneTree
## Starts the packed game, opens a new voyage, visits the main screens and sails a little.
func _initialize() -> void:
	_run()
func _run() -> void:
	await process_frame
	var app: Node = root.get_node("App")
	var save: Node = root.get_node("SaveStore")
	save.new_game(3)
	app.enter_world()
	for i in 240: await physics_frame
	print("PACK world ", app.world != null, " regions ", app.world.regions.keys(), " cues ", root.get_node("Audio").cues.size())
	for s in ["chart", "pause", "settings", "bench", "log", "credits"]:
		app.push_screen(s)
		for i in 10: await process_frame
		app.pop_all()
	print("PACK done")
	quit()
