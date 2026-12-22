extends Node3D
## Bellwake views for tests/shots.gd. Run several in one go: the world is built once.

const DONE: Array[String] = ["Q_00", "Q_A1", "B_MA", "Q_A2", "B_GA", "Q_A3", "Q_B1", "B_MB", "Q_B2", "B_GB", "Q_B3", "Q_C1", "B_MC", "Q_C2", "B_GC", "Q_C3", "Q_D1", "B_MD", "Q_D2", "B_GD", "Q_D3", "Q_40"]

var region: RegionBellwake:
	get: return App.world.regions["E"]
var iri: Player:
	get: return App.world.player


func _begin(more: Array = [], puzzle: Dictionary = {}) -> void:
	TestKit.fresh(get_tree(), "shots")
	App.router.mode = "touch"
	SaveStore.new_game(1)
	for id: String in DONE + more:
		QuestBook.complete(id)
	SaveStore.state["scene_queue"].clear()
	SaveStore.state["scenes_heard"].append_array(["RADIO_1", "RADIO_2", "RADIO_3", "RADIO_4", "Q41_BUOY", "Q41_DOCK", "Q42_BRACE"])
	for k: String in puzzle:
		SaveStore.state["puzzle"][k] = puzzle[k]
	Region.only = ["H", "E"]
	App.enter_world()
	await _wait(5)


func _wait(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame


func _town(at: Vector3, yaw_deg: float, more: Array = ["Q_41"], puzzle: Dictionary = {}) -> void:
	var all: Dictionary = {"bell_reply": true}
	all.merge(puzzle)
	await _begin(more, all)
	iri.place(at + Vector3.UP * 0.1, deg_to_rad(yaw_deg))
	await _wait(60)


func _look(from: Vector3, to: Vector3, n: int = 60) -> void:
	iri.camera.shot = {"from": from, "look": to}
	await _wait(n)


func _afloat(e: float, n: float, yaw_deg: float) -> void:
	App.world.skiff.moor(region.enu(e, n, 0), deg_to_rad(yaw_deg))
	App.world.skiff.board()
	iri.camera.snap_behind()
	await _wait(40)


func bell_fog() -> void:
	await _begin()
	await _afloat(-46, -214, 10)
	await _wait(60)


func _reply(seconds: float) -> void:
	await _begin()
	await _afloat(-48, -196, -13)
	region.reveal.reply(0)
	await _wait(int(seconds * 60))


func bell_second_note() -> void:
	await _reply(5.0)


func bell_third_note() -> void:
	await _reply(10.5)


func bell_revealed() -> void:
	await _reply(17.0)


func bell_harbour() -> void:
	await _begin([], {"bell_reply": true})
	await _afloat(2, -122, 0)
	await _wait(40)


func bell_market() -> void:
	await _town(region_pt(0, -30, 1.2), 0)


func region_pt(e: float, n: float, up: float) -> Vector3:
	return Data.origin("bellwake") + Geo.to_world(e, n, up)


func bell_market_wide() -> void:
	await _town(region_pt(0, -30, 1.2), 0)
	await _look(region_pt(-14, -44, 11), region_pt(6, 0, 6))


func bell_parcels() -> void:
	await _town(region_pt(-10, -14, 1.2), 25)


func bell_children() -> void:
	await _town(region_pt(-32.0, 5.2, 1.2), -35)
	await _look(region_pt(-28.6, 1.8, 2.3), region_pt(-31.4, 9.5, 2.5))


func bell_street() -> void:
	await _town(region_pt(0, 6, 1.2), 0)


func bell_teo() -> void:
	await _town(region_pt(-4.5, 63, 1.2), 0)
	region.brace.start()
	Input.action_press("move_right")
	await _wait(90)
	Input.action_release("move_right")
	await _wait(60)


func bell_cable() -> void:
	await _town(region_pt(24.4, 23, 1.2), 10, ["Q_41", "Q_42"])
	await iri.get_tree().create_timer(0.2).timeout
	Input.action_press("thread")
	await _wait(4)
	Input.action_release("thread")
	await _wait(60)


func bell_vent() -> void:
	await _town(region_pt(17.5, 54, 14), 0, ["Q_41", "Q_42"])


func bell_glide() -> void:
	await _town(region_pt(13, 62, 22.4), 90, ["Q_41", "Q_42"], {"bell_help_3": true})


func bell_glide_side() -> void:
	await _town(region_pt(9.4, 62, 22.4), 90, ["Q_41", "Q_42"])
	iri.place(region_pt(3.5, 62, 23.6), PI / 2.0)
	await _wait(3)
	Input.action_press("step")
	await _look(region_pt(1.5, 41, 19.5), region_pt(-0.5, 62, 23.5), 26)
	Input.action_release("step")


func bell_lamp() -> void:
	await _town(region_pt(-13, 80, 34), -90, ["Q_41", "Q_42"])
	await _wait(60)


func bell_mirror_view() -> void:
	await _town(region_pt(17, 80, 40.6), 170, ["Q_41", "Q_42"])


func bell_top() -> void:
	await _town(region_pt(12, 97, 46), 0, ["Q_41", "Q_42"])


func bell_from_tower() -> void:
	await _town(region_pt(20, 97, 46), 180, ["Q_41", "Q_42"])


func bell_wide() -> void:
	await _town(region_pt(0, -30, 1.2), 0)
	await _look(region_pt(-150, -190, 70), region_pt(0, 60, 24))
