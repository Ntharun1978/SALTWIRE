extends SceneTree
## Photographs one movement in twelve moments and lays them side by side in build/shots/strip_<name>.png.
## tools/strip.sh hem "ACT hop" 6 [side|front|three] [far] [skip]     every 6th frame from the start of that state
## `skip` passes over that many earlier chances. Several requests can follow each other, separated by "--next".

const CELL: Vector2i = Vector2i(426, 300)
const REACH: Dictionary = {"nipper": 3.2, "misprint": 3.6, "drummer": 4.2, "scanner": 6.0, "repeater": 7.5, "knot": 5.0, "tuck": 1.5, "hem": 11.0, "clerk": 20.0, "twins": 9.0, "mother": 17.0, "bellram": 9.0, "ray": 26.0, "eel": 14.0, "light": 21.0, "registrar": 24.0}
const TALL: Dictionary = {"nipper": 0.4, "misprint": 0.7, "drummer": 0.8, "scanner": 1.7, "repeater": 1.8, "knot": 0.8, "tuck": 0.0, "hem": 2.2, "clerk": 4.5, "twins": 1.6, "mother": 3.6, "bellram": 1.6, "ray": 1.0, "eel": 0.5, "light": 4.2, "registrar": 6.5}

var stage: Node
var cam: Camera3D


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	RenderingServer.render_loop_enabled = false
	var jobs: Array = [[]]
	for a: String in OS.get_cmdline_user_args():
		if a == "--next":
			jobs.append([])
		else:
			jobs.back().append(a)
	var on: String = ""
	for job: Array in jobs:
		if job[0] != on:
			if stage != null:
				stage.leave()
				stage.queue_free()
				await process_frame
			on = job[0]
			seed(7)
			stage = load("res://tests/motion_stage.gd").new()
			root.add_child(stage)
			await stage.enter(on)
			root.get_node("App").hud.visible = false
			cam = Camera3D.new()
			cam.far = 600.0
			stage.add_child(cam)
		await _shoot(job)
	quit()


func _shoot(job: Array) -> void:
	var id: String = job[0]
	var want: String = job[1]
	var gap: int = int(job[2]) if job.size() > 2 else 4
	var from: String = job[3] if job.size() > 3 else "side"
	var far: float = float(job[4]) if job.size() > 4 else 1.0
	var skip: int = int(job[5]) if job.size() > 5 else 0
	var was: String = ""
	for i: int in 60 * 200:
		await stage.step()
		var now: String = stage.label()
		if now != was and now.begins_with(want):
			skip -= 1
			if skip < 0:
				break
		was = now
	var sheet: Image = Image.create_empty(CELL.x * 4, CELL.y * 3, false, Image.FORMAT_RGB8)
	var yaw: float = stage.model.global_rotation.y + {"side": -PI / 2.0, "front": 0.0, "three": -0.7, "back": PI}[from]
	var words: PackedStringArray = []
	for n: int in 12:
		var at: Vector3 = stage.model.global_position + Vector3.UP * float(TALL[id])
		if id == "eel":
			at = stage.model.head.global_position
		var out: Vector3 = Vector3(-sin(yaw), 0.22, -cos(yaw)).normalized() * float(REACH[id]) * far
		cam.look_at_from_position(at + out, at)
		cam.fov = 40.0
		cam.make_current()
		words.append(stage.label())
		await _photograph(sheet, n)
		for k: int in gap:
			await stage.step()
	var file: String = "res://build/shots/strip_%s_%s_%s.png" % [id, want.replace(" ", "_"), from]
	sheet.save_png(file)
	print("%s: %s" % [file, " | ".join(words)])


func _photograph(sheet: Image, n: int) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	img.convert(Image.FORMAT_RGB8)
	var w: int = mini(img.get_width(), img.get_height() * CELL.x / CELL.y)
	img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, img.get_height()))
	img.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i((n % 4) * CELL.x, (n / 4) * CELL.y))
