extends Control
## Hand-drawn chart. Opens at the player. Drag to pan, tap a post, a silhouette or open water.

signal picked(kind: String, id: String)

var spot: Vector3 = Vector3.ZERO
var _centre: Vector2 = Vector2.ZERO
var _scale: float = 0.24
var _drag: float = 0.0


func _ready() -> void:
	clip_contents = true
	if App.world != null:
		_centre = _flat(App.world.player.global_position)


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func to_screen(v: Vector3) -> Vector2:
	return size / 2.0 + (_flat(v) - _centre) * _scale


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Ui.col("map_sea"))
	for i: int in 14:
		var y: float = fposmod(i * 60.0 - _centre.y * _scale, 840.0) - 60.0
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.05), 1.0)
	if App.world == null:
		return
	for outline: PackedVector3Array in App.world.map_outlines():
		var pts: PackedVector2Array = PackedVector2Array()
		for p: Vector3 in outline:
			pts.append(to_screen(p))
		draw_colored_polygon(pts, Ui.col("map_land"))
		pts.append(pts[0])
		draw_polyline(pts, Ui.col("map_ink"), 2.0, true)
	var h: Vector2 = to_screen(Data.point("quay", "DOCK"))
	var a: Vector2 = to_screen(Data.point("rainroot", "DOCK"))
	draw_dashed_line(h, a, Color(Ui.ink(), 0.6), 2.0, 8.0)
	_name((h + a) / 2.0, Data.text("lane_ha"), 12)
	var marks: Dictionary = Data.file("presentation_r1")["landmarks"]
	for id: String in marks:
		var at: Vector2 = to_screen(Geo.to_world(marks[id]["at"][0], marks[id]["at"][1]))
		draw_arc(at, 26, 0, TAU, 30, Color(Ui.ink(), 0.7), 2.0, true)
		draw_arc(at, 20, 0.4, TAU - 0.9, 30, Color(Ui.ink(), 0.35), 1.5, true)
		_name(at + Vector2(0, 42), marks[id]["name"], 13)
	for id: String in Travel.posts():
		var p: Vector2 = to_screen(Travel.pad(id))
		var on: bool = QuestBook.has_post(id)
		draw_circle(p, 9, Ui.col("post") if on else Color(Ui.col("panel"), 0.8))
		draw_arc(p, 9, 0, TAU, 24, Ui.ink(), 2.0, true)
		if on:
			_name(p + Vector2(0, -14), Travel.posts()[id]["name"], 13)
	var goal: Variant = App.world.tracked_point()
	if goal is Vector3:
		var g: Vector2 = to_screen(goal)
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -9), g + Vector2(7, 0), g + Vector2(0, 9), g + Vector2(-7, 0)]), Ui.col("focus"))
	if App.world.pin is Vector3:
		var n: Vector2 = to_screen(App.world.pin)
		draw_line(n, n - Vector2(0, 18), Ui.ink(), 2.5)
		draw_circle(n - Vector2(0, 20), 6, Ui.ink())
	var me: Vector2 = to_screen(App.world.player.global_position)
	var dir: Vector2 = _flat(Geo.yaw_dir(App.world.player.facing()))
	draw_colored_polygon(PackedVector2Array([me + dir * 13, me + dir.orthogonal() * 7 - dir * 7, me - dir * 3, me - dir.orthogonal() * 7 - dir * 7]), Ui.ink())


func _name(at: Vector2, text: String, base: float) -> void:
	draw_string_outline(Ui.font(true), at - Vector2(90, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 180, Ui.px(base), 5, Ui.col("map_sea"))
	draw_string(Ui.font(true), at - Vector2(90, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 180, Ui.px(base), Ui.ink())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_drag = 0.0
			elif _drag < 8.0:
				_tap(event.position)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_scale = clampf(_scale * (1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.87), 0.1, 1.6)
			queue_redraw()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag += event.relative.length()
		_centre -= event.relative / _scale
		queue_redraw()
	elif event is InputEventMagnifyGesture:
		_scale = clampf(_scale * event.factor, 0.1, 1.6)
		queue_redraw()


func _tap(at: Vector2) -> void:
	for id: String in Travel.posts():
		if to_screen(Travel.pad(id)).distance_to(at) < 24.0:
			picked.emit("post", id)
			return
	var marks: Dictionary = Data.file("presentation_r1")["landmarks"]
	for id: String in marks:
		if to_screen(Geo.to_world(marks[id]["at"][0], marks[id]["at"][1])).distance_to(at) < 34.0:
			picked.emit("landmark", id)
			return
	var w: Vector2 = _centre + (at - size / 2.0) / _scale
	spot = Vector3(w.x, 0, w.y)
	picked.emit("spot", "")
