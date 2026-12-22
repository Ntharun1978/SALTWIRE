extends Node
## One lap of ordinary play, repeated by loop_30min.gd.

var bot: TestBot = TestBot.new()
var played: float = 0.0
var laps: Array[Dictionary] = []
var trips: int = 0


func play(minutes: float) -> bool:
	add_child(bot)
	bot.regions = []
	bot.up_to = 5
	await bot.start("loop", ["Q_00", "Q_A1", "B_MA"], Data.point("quay", "SPAWN"))
	for id: String in ["POST_A0", "POST_A1"]:
		QuestBook.add_post(id)
	Settings.set_value("invulnerable", true)
	while played < minutes * 60.0:
		var from: int = Engine.get_physics_frames()
		await _lap()
		played += (Engine.get_physics_frames() - from) / 60.0
		laps.append({"nodes": get_tree().get_node_count(), "orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0})
		print("LOOP %5.1f min  nodes %d  orphans %d  objects %d  memory %.1f MB  trips %d" % [played / 60.0, laps[-1]["nodes"], laps[-1]["orphans"], laps[-1]["objects"], laps[-1]["mb"], trips])
	bot.stop()
	# The first lap warms caches. After that nothing may keep growing.
	var a: Dictionary = laps[mini(1, laps.size() - 1)]
	var z: Dictionary = laps[-1]
	var ok: bool = z["nodes"] <= a["nodes"] * 1.05 and z["objects"] <= a["objects"] * 1.05 and z["mb"] <= a["mb"] + 8.0 and z["orphans"] <= a["orphans"] + 20
	ok = ok and trips == laps.size() * 3
	print("LOOP %s after %d laps" % ["steady" if ok else "GROWS", laps.size()])
	return ok


func _travel(id: String) -> void:
	await bot.seconds(5.2)
	if Travel.blocked_reason(id) == "":
		await Travel.go_to_post(id)
		trips += 1
	await bot.frames(10)


func _lap() -> void:
	await _wander(Data.point("quay", "SPAWN"), 5)
	await _travel("POST_A0")
	App.world.fights.add_creature("nipper", bot.p.global_position + Vector3(6, 0, 0))
	for i: int in 60 * 14:
		if i % 20 == 0:
			await bot.tap("strike")
		await bot.frames(1)
	for c: Creature in App.world.fights.creatures:
		c.queue_free()
	await _travel("POST_A1")
	await _wander(bot.p.global_position, 3)
	for screen: String in ["chart", "pause", "settings", "log"]:
		App.push_screen(screen)
		await get_tree().create_timer(0.2, true).timeout
		App.pop_all()
	await _travel("POST_H0")
	App.world.skiff.board()
	for i: int in 60 * 40:
		bot.steer(Vector3(-1, 0, -0.6) if i < 60 * 20 else Vector3(1, 0, 0.6))
		if i % 60 == 0:
			Input.action_press("strike")
		await bot.frames(1)
	bot.release()
	bot.p.place(Data.point("quay", "SPAWN") + Vector3.UP * 0.1, 0.0)
	App.world.recall_skiff_to_dock("H")
	App.world.safe_autosave()
	if laps.size() % 7 != 6:
		return
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(10)


func _wander(home: Vector3, turns: int) -> void:
	for i: int in turns:
		var to: Vector3 = Vector3(cos(i * 2.4), 0, sin(i * 2.4))
		for f: int in 90:
			bot.steer(home + to * 5.0 - bot.p.global_position)
			await bot.frames(1)
		await bot.tap("step")
		await bot.tap("dodge")
	bot.halt()
