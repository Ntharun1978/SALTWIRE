extends Node3D
## Views of Lantern Deep for tests/shots.gd.

func _ready() -> void:
	App.root_scene = self


func _open(done: Array = ["Q_00"]) -> void:
	if App.world != null and "B_GD" in done and not QuestBook.is_done("B_GD"):
		App.leave_world()
		await get_tree().process_frame
	if App.world == null:
		TestKit.fresh(get_tree(), "shots")
		App.router.mode = "touch"
		Region.only = ["H", "D"]
		SaveStore.new_game(1)
		for id: String in done:
			QuestBook.complete(id)
		SaveStore.state["scene_queue"].clear()
		App.enter_world()
		for i: int in 5:
			await get_tree().physics_frame
	App.world.process_mode = Node.PROCESS_MODE_INHERIT
	App.world.player.camera.shot = {}


func deep(e: float, n: float, up: float) -> Vector3:
	return Data.origin("deep") + Geo.to_world(e, n, up)


func _stand(at: Vector3, look: Vector3, wait: int = 50) -> void:
	## Iri stands at `at` and the normal camera looks past her.
	var p: Player = App.world.player
	p.place(at + Vector3.UP * 0.1, Geo.yaw_to(at, look))
	p.camera.shot = {}
	SaveStore.state["scene_queue"].clear()
	for i: int in wait:
		await get_tree().physics_frame


func _shot(from: Vector3, look: Vector3, iri: Vector3, wait: int = 60) -> void:
	App.world.player.place(iri + Vector3.UP * 0.1, 0.0)
	App.world.player.camera.shot = {"from": from, "look": look}
	for i: int in wait:
		await get_tree().physics_frame


func deep_sea() -> void:
	await _open()
	await _shot(deep(330, 420, 10), deep(0, 0, 32), deep(142, 150, 1.6))


func deep_air() -> void:
	await _open()
	await _shot(deep(190, 210, 120), deep(0, 0, 8), deep(127, 140, 2.2))


func deep_dock() -> void:
	await _open()
	await _stand(deep(139, 147, 2), deep(66, 61, 12))


func deep_gate() -> void:
	await _open()
	await _stand(deep(75, 71.6, 8), deep(66, 61, 10))


func deep_catwalk() -> void:
	await _open()
	await _stand(deep(37, 50.3, 8.3), deep(0, 47, 9))


func deep_tide() -> void:
	await _open()
	await _stand(deep(33, 41.5, 1.4), deep(0, 45, 4))


func deep_palms() -> void:
	await _open()
	await _stand(deep(-40, 44, 12), deep(-58, 40, 13))


func deep_wall() -> void:
	await _open()
	await _stand(deep(-34, -30, 3), deep(-18, -36, 6))


func deep_hollow() -> void:
	await _open()
	await _stand(deep(-7, -21, 3), deep(0, 0, 8))


func _duel(id: String, boss: Boss, at: Vector3) -> void:
	## Iri stands ready in a boss arena. The pattern is stopped, so a view can pick one moment.
	App.world.player.place(at + Vector3.UP * 0.1, Geo.yaw_to(at, boss.arena_centre))
	App.world.fights.begin_boss(boss)
	await get_tree().physics_frame
	Dialogue.reset()
	SaveStore.state["scene_queue"].clear()
	boss.half = 2 if id == "late" else 1


func _hold(boss: Boss, move: String, state: Boss.State, seconds: float, view: Callable = Callable()) -> void:
	## Runs one move from its warning up to a moment, then freezes the world.
	boss.go(Boss.State.PATTERN)
	var list: Array = boss.tune["half_one" if boss.half == 1 else "half_two"]
	boss.step = list.find(move) - 1
	boss.time = 9.0
	for i: int in 700:
		await get_tree().physics_frame
		if view.is_valid():
			App.world.player.camera.shot = view.call()
		if boss.state == state and boss.time >= seconds:
			break
	App.world.process_mode = Node.PROCESS_MODE_DISABLED


func deep_light() -> void:
	await _open(["Q_00", "Q_D1", "B_MD", "Q_D2"])
	var b: InwardLight = App.world.regions["D"].light
	App.world.player.camera.shot = {"from": b.yard.at_angle(-70, 14) + Vector3.UP * 2.6, "look": b.arena_centre + Vector3.UP * 4.6}
	await _duel("", b, b.yard.at_angle(-47, 10.0))
	await _hold(b, "beam", Boss.State.ACT, 0.75)


func deep_claw() -> void:
	await _open(["Q_00", "Q_D1", "B_MD", "Q_D2"])
	var b: InwardLight = App.world.regions["D"].light
	App.world.player.camera.shot = {"from": b.yard.at_angle(-72, 15.5) + Vector3.UP * 3.6, "look": b.yard.at_angle(-30, 3) + Vector3.UP * 3.8}
	await _duel("late", b, b.yard.at_angle(-45, 10.4))
	await _hold(b, "claw", Boss.State.TELL, 1.1)


func deep_eel() -> void:
	await _open(["Q_00", "Q_D1"])
	var b: LocksmithEel = App.world.regions["D"].eel
	await _duel("", b, b.region.platform(0) + Geo.to_world(-1.5, 2.0, 0))
	await _hold(b, "breach", Boss.State.ACT, 0.42, func() -> Dictionary:
		var side: Vector3 = b._dir.rotated(Vector3.UP, PI / 2.0)
		return {"from": b.region.platform(0) + side * 5.5 + b._dir * 3.0 + Vector3.UP * 2.4, "look": b._from.lerp(b.lane_end, 0.45) + Vector3.UP * 1.4})


func deep_spark() -> void:
	await _open(["Q_00", "Q_D1"])
	var b: LocksmithEel = App.world.regions["D"].eel
	App.world.player.camera.shot = {"from": b.course.spot(128, 14.5, 4.4), "look": b.course.spot(300, 3, 1.0)}
	await _duel("late", b, b.region.platform(0))
	b._lock_one()
	await _hold(b, "spark", Boss.State.ACT, 1.5)


func deep_camp() -> void:
	## A Scanner sweeps while Iri stands behind the mirror.
	await _open()
	await _stand(deep(33.5, 148.5, 4), deep(36, 142, 4), 5)
	App.world.fights._awake = {"D_POOLS_cleared": true}
	var c: Scanner = App.world.fights.add_creature("scanner", App.world.regions["D"].on_ground(39, 140, 0.2), "D_POOLS")
	App.world.player.camera.shot = {"from": deep(28, 151, 7), "look": deep(38, 141, 3.4)}
	for i: int in 500:
		await get_tree().physics_frame
		if c.state == Creature.State.ACT and c.time > 0.5:
			break
	App.world.process_mode = Node.PROCESS_MODE_DISABLED


func deep_boats() -> void:
	await _open(["Q_00", "Q_D1", "B_MD"])
	await _stand(deep(88, 141, 2.4), deep(76, 150, 0.6))


func deep_free() -> void:
	## After the guardian: the crab on its reef, the lighthouse looking out to sea.
	await _open(["Q_00", "Q_D1", "B_MD", "Q_D2", "B_GD", "Q_D3"])
	var home: Vector3 = Data.point("deep", "REEF_LIGHT")
	await _shot(home + Geo.to_world(46, 40, 9), home + Geo.to_world(-40, -12, 18), home + Geo.to_world(-14, 10, 1))


func audit() -> void:
	await deep_hollow()
	var by: Dictionary = {}
	for n: Node in App.world.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var q: Node = n
		while q.get_script() == null:
			q = q.get_parent()
		var key: String = q.get_script().get_global_name() + ("+S" if n.cast_shadow != 0 else "") + (" lim%d" % n.visibility_range_end if n.visibility_range_end > 0.0 else "")
		var tris: int = 0
		var count: int = 1
		var mesh: Mesh = null
		if n is MeshInstance3D: mesh = n.mesh
		if n is MultiMeshInstance3D and n.multimesh != null:
			mesh = n.multimesh.mesh
			count = n.multimesh.instance_count
		if mesh != null:
			for f: int in mesh.get_surface_count():
				var a: Array = mesh.surface_get_arrays(f)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3 * count
		var had: Array = by.get(key, [0, 0])
		by[key] = [had[0] + 1, had[1] + tris]
	for k: String in by:
		if by[k][0] > 3 or by[k][1] > 3000:
			print("AUD ", by[k][0], " tris ", by[k][1], "  ", k)
