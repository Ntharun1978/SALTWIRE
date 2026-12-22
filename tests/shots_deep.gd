extends Node3D
## Views of Lantern Deep for tests/shots.gd.

func _ready() -> void:
	App.root_scene = self


func _open(done: Array = ["Q_00"]) -> void:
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


func audit() -> void:
	var by: Dictionary = {}
	for n: Node in App.world.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree(): continue
		var key: String = ""
		var q: Node = n
		while q != null and q.get_script() == null: q = q.get_parent()
		key = q.get_script().get_global_name() if q != null else "?"
		var par: Node = q.get_parent()
		while par != null and par.get_script() == null: par = par.get_parent()
		key += " < " + (par.get_script().get_global_name() if par != null else "?")
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: key += " +shadow"
		by[key] = by.get(key, 0) + 1
	var keys: Array = by.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b])
	for k: String in keys.slice(0, 40): print(by[k], "  ", k)
