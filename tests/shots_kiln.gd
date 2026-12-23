extends Node3D
## Views of Kiln Sound for tests/shots.gd.

const DONE: Array[String] = ["Q_00"]


func _begin(done: Array = []) -> void:
	if App.world == null:
		TestKit.fresh(get_tree(), "shots")
		App.router.mode = "touch"
		SaveStore.new_game(1)
		for id: String in DONE + done:
			QuestBook.complete(id)
		SaveStore.state["scene_queue"].clear()
		SaveStore.state["scenes_heard"].append_array(["Q00_SCALE", "B1_ARRIVE", "RADIO_1"])
		App.enter_world()
	for i: int in 5:
		await get_tree().physics_frame


func _e(e: float, n: float, u: float) -> Vector3:
	return Data.origin("kiln") + Geo.to_world(e, n, u)


func _look(stand: Vector3, from: Vector3, at: Vector3, done: Array = []) -> void:
	await _begin(done)
	App.world.player.place(stand, Geo.yaw_to(from, at))
	App.world.player.camera.shot = {"from": from, "look": at}
	for i: int in 80:
		await get_tree().physics_frame


func _behind(id: String, to: Vector3, done: Array = []) -> void:
	## The ordinary play camera.
	await _begin(done)
	var at: Vector3 = Data.point("kiln", id) + Vector3.UP * 0.1
	App.world.player.place(at, Geo.yaw_to(at, to))
	App.world.player.camera.shot = {}
	for i: int in 80:
		await get_tree().physics_frame


func kiln_far() -> void:
	## From the open water off the Quay, 750 m away.
	await _look(Data.point("quay", "SPAWN") + Vector3.UP * 0.1, Geo.to_world(150, 184, 9), _e(0, 0, 60))


func kiln_top() -> void:
	await _look(_e(-130, -158, 2.1), _e(-10, -20, 420), _e(0, 0, 0))


func kiln_wide() -> void:
	await _look(_e(-130, -158, 2.1), _e(-250, -250, 75), _e(0, 10, 20))


func kiln_dock() -> void:
	await _behind("POST_B0", _e(70, 100, 60))


func kiln_flats() -> void:
	await _look(_e(-96, -128, 1.0), _e(-101, -133, 2.7), _e(6, 40, 30))


func kiln_shop() -> void:
	## The dry window from the yard.
	await _look(_e(-26, -30, 9.1), _e(-24, -25, 11.4), _e(-35, -39.5, 10.6))


func kiln_room() -> void:
	await _begin()
	QuestBook.set_puzzle("b1_step", 2)
	await _look(_e(-32, -43, 9.2), _e(-29.4, -48.0, 11.6), _e(-36.5, -39, 10.2))


func kiln_barges() -> void:
	await _look(_e(-14, -71.5, 3.8), _e(-21, -70, 6.4), _e(12, -70, 4.6))


func kiln_stones() -> void:
	await _look(_e(-77, -52, 3.4), _e(-72, -58, 7.4), _e(-84, -20, 5.0))


func kiln_yard() -> void:
	await _look(_e(18, 2, 9.1), _e(12, -8, 14), _e(38, 18, 9))


func kiln_bowls() -> void:
	await _look(_e(9, 52, 16.1), _e(14.2, 51.6, 18.6), _e(8.5, 62, 17.0), ["Q_B1", "B_MB"])


func kiln_chamber() -> void:
	await _look(_e(34, 99, 26.1), _e(30, 96, 30.0), _e(60, 107, 28))


func kiln_beasts() -> void:
	## One of each, in the middle of its warning, on the yard sand.
	await _look(_e(29, 1.5, 9.1), _e(31.2, -4.2, 13.6), _e(30.5, 5, 9.2), ["Q_B1", "B_MB"])
	var pack: Array[Creature] = [App.world.fights.add_creature("misprint", _e(27, 6, 9.1)), App.world.fights.add_creature("drummer", _e(34, 6, 9.1))]
	await get_tree().physics_frame
	for c: Creature in pack:
		c._go(Creature.State.TELL)
	for i: int in 30:
		await get_tree().physics_frame


func _twins(done: Array = ["Q_B1"]) -> CinderTwins:
	await _look(_e(29, 1.5, 9.1), _e(24, -4.5, 13.0), _e(33, 13, 9.4), done)
	return App.world.regions["B"].twins


func twins_print() -> void:
	## Just landed: one of them has left prints and throws a shadow.
	var t: CinderTwins = await _twins()
	t.world.fights.begin_boss(t)
	t._leap_to(_e(28.6, 9.5, 9.0), _e(36.5, 9.5, 9.0))
	t._move = "spring"
	t.go(Boss.State.ACT)
	t._move = "spring"
	await _settle(48)


func twins_spring() -> void:
	var t: CinderTwins = await _twins()
	t.world.fights.begin_boss(t)
	t.step = 2
	t.go(Boss.State.PATTERN)
	await _settle(45)


func twins_frost() -> void:
	var t: CinderTwins = await _twins()
	App.world.player.camera.shot = {"from": _e(27, 2, 12.4), "look": _e(33, 18, 10.6)}
	t.world.fights.begin_boss(t)
	t.half = 2
	t._to = [_e(29.5, 14, 9.0), _e(37, 13, 9.0)] as Array[Vector3]
	t._stand()
	t._open_vents()
	t.go_move("vent", Boss.State.ACT)
	await _settle(30)
	t._on_pulse("COLD_WALL")
	await _settle(50)


func _settle(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame


func kiln_kilnhouse() -> void:
	## After the fight: Glassmother fires everybody's bowls and the river is a blue road.
	await _look(_e(44, 103, 26.1), _e(37, 100.5, 30.6), _e(58, 107, 28.0), ["Q_B1", "B_MB", "Q_B2", "B_GB"])


func kiln_ramp() -> void:
	await _look(_e(-30, 94, 17.4), _e(-22, 104, 24), _e(-66, 20, 10), ["Q_B1", "B_MB", "Q_B2", "B_GB"])


func _mother(done: Array = ["Q_B1", "B_MB", "Q_B2"]) -> Glassmother:
	await _look(_e(44, 101, 26.1), _e(39.5, 98.5, 29.6), _e(58, 106, 28.6), done)
	return App.world.regions["B"].mother


func mother_sleep() -> void:
	await _mother()


func mother_fan() -> void:
	var m: Glassmother = await _mother()
	m.world.fights.begin_boss(m)
	m.step = 2
	m.go(Boss.State.PATTERN)
	await _settle(125)


func mother_gobs() -> void:
	var m: Glassmother = await _mother()
	m.world.fights.begin_boss(m)
	m.step = 0
	m.go(Boss.State.PATTERN)
	await _settle(70)


func mother_open() -> void:
	var m: Glassmother = await _mother()
	m.world.fights.begin_boss(m)
	m._aim = Geo.yaw_to(m.global_position, App.world.player.global_position)
	m.ground.quench(2, 2)
	m.open_clasp()
	await _settle(70)


func mother_image() -> void:
	var m: Glassmother = await _mother()
	m.world.fights.begin_boss(m)
	App.world.player.camera.shot = {"from": _e(42, 97, 32), "look": _e(63, 109, 28.6)}
	await _settle(240)
	App.world.player.combat.health = 100.0
	m.half = 2
	m.step = 2
	m.go(Boss.State.PATTERN)
	await _settle(185)
