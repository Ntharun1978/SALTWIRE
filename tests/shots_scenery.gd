extends Node3D
## One walk past the scenery of the islands at eye height, for before and after pictures.
## WALK="rainroot kiln/yard" tools/shots.sh scenery     writes build/shots/<area>_<name>.png and prints the cost of each view.

## Metres east and north of the island's centre. The third number is the height above ground or sea.
const STOPS: Dictionary = {
	"quay": {
		"market": [[-44, -2, 1.9], [-30, 26, 2.6]], "canal": [[-20, -36, 3.0], [-20, 20, 2]], "terrace": [[21, 21, 1.9], [44, 30, 3.0]],
		"tower": [[56, 24, 1.9], [52, 52, 7]], "shore": [[-34, 58, 1.8], [-70, 30, 1]], "sea": [[-120, 44, 2.6], [-10, 20, 9]],
	},
	"rainroot": {
		"dock": [[189, -124, 1.9], [160, -100, 3]], "forest": [[168, -114, 1.9], [146, -126, 2.4]], "walk": [[134, -137, 1.9], [104, -126, 3]],
		"pool": [[53, -31, 1.9], [34, -16, 2.0]], "ridge": [[5, 24, 1.9], [-34, 50, 3]], "cistern": [[-60, 80, 1.9], [-84, 108, 3]],
		"sea": [[270, -170, 2.6], [120, -60, 18]],
	},
	"kiln": {
		"dock": [[-133, -160, 1.9], [-100, -130, 3]], "flats": [[-98, -148, 1.9], [-60, -90, 3]], "shop": [[-38, -66, 1.9], [-20, -40, 4]],
		"yard": [[12, -5, 1.9], [36, 14, 2.5]], "top": [[10, 62, 1.9], [58, 106, 6]], "sea": [[-230, -240, 2.6], [0, 0, 40]],
	},
	"fold": {
		"dock": [[-187, 121, 1.9], [-150, 96, 4]], "path": [[-140, 68, 1.9], [-108, 7, 4]], "bowl": [[-82, 24, 1.9], [-36, 4, 4]],
		"cliff": [[-120, 20, 1.9], [-60, -40, 4]], "top": [[62, -48, 1.9], [108, -88, 5]], "sea": [[-280, 190, 2.6], [-60, 20, 40]],
	},
	"deep": {
		"dock": [[139, 147, 1.9], [100, 100, 4]], "reef": [[104, 104, 1.9], [66, 61, 4]], "gate": [[75, 71.6, 1.9], [60, 56, 2]],
		"hollow": [[-7, -21, 1.9], [4, 10, 6]], "wall": [[-34, -30, 1.9], [-10, -38, 4]], "shore": [[150, 128, 1.9], [170, 60, 0]],
		"sea": [[250, 270, 2.6], [40, 40, 24]],
	},
}


func _ready() -> void:
	App.root_scene = self


func scenery() -> void:
	var walk: PackedStringArray = OS.get_environment("WALK").split(" ", false)
	var ids: Dictionary = {}
	for r: String in Data.file("regions")["regions"]:
		ids[Data.region(r)["area"]] = r
	var only: Array = ["H"]
	for w: String in walk:
		only.append(ids[w.get_slice("/", 0)])
	TestKit.fresh(get_tree(), "shots")
	App.router.mode = "touch"
	Region.only = only
	SaveStore.new_game(1)
	QuestBook.complete("Q_00")
	SaveStore.state["scene_queue"].clear()
	App.enter_world()
	App.hud.visible = false
	# LOW=1 shows the simple graphics that slow phones get.
	Settings.set_value("rich_detail", not OS.has_environment("LOW"))
	for w: String in walk:
		var area: String = w.get_slice("/", 0)
		for id: String in STOPS[area]:
			if w == area or id in w.get_slice("/", 1).split(","):
				await _stop(area, id)
	print("walk done")


func _stop(area: String, id: String) -> void:
	var from: Vector3 = _point(area, STOPS[area][id][0])
	var to: Vector3 = _point(area, STOPS[area][id][1])
	var p: Player = App.world.player
	SaveStore.state["scene_queue"].clear()
	# Iri stands behind the lens, so the island is awake and she is not in the picture.
	p.place(from - Geo.flat(to - from).normalized() * 3.0, Geo.yaw_to(from, to))
	p.camera.shot = {"from": from, "look": to}
	App.world.sky._first = true
	for i: int in 24:
		await get_tree().physics_frame
	for i: int in 3:
		p.camera.shot = {"from": from, "look": to}
		App.world.sky._first = true
		await get_tree().process_frame
	App.pop_all()
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("res://build/shots/%s_%s.png" % [area, id])
	var root: Window = get_tree().root
	var seen: Vector2i = Vector2i.ZERO
	for kind: int in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]:
		seen += Vector2i(root.get_render_info(kind, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), root.get_render_info(kind, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	print("view %s_%s: %d calls, %d triangles" % [area, id, seen.x, seen.y])


func _point(area: String, at: Array) -> Vector3:
	var p: Vector3 = Data.origin(area) + Geo.to_world(at[0], at[1])
	return Vector3(p.x, maxf(App.world.ground_height(p), 0.0) + float(at[2]), p.z)
