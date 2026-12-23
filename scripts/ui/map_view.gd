extends Control
## Hand-drawn chart. Opens at the player. Drag to pan, pinch or use the buttons to zoom,
## tap a post, a silhouette or open water. It is redrawn only when it moves.

signal picked(kind: String, id: String)

const FAR: float = 0.10
const NEAR: float = 1.8
## Post names appear from this zoom on. Further out only the chosen post keeps its name.
const NAMES_AT: float = 0.30

## Where an earlier map was looking, so a rebuild does not lose the place.
var keep: Array = []
var spot: Vector3 = Vector3.ZERO
var chosen: String = ""
var _centre: Vector2 = Vector2.ZERO
var _scale: float = 0.36
var _drag: float = 0.0
var _touches: Dictionary = {}
## Coasts and the ripples around them, in world metres, worked out once.
var _coasts: Array[Dictionary] = []
var _taken: Array[Rect2] = []
var _fit_soon: bool = false


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if App.world == null:
		return
	_centre = _flat(App.world.player.global_position)
	if not keep.is_empty():
		_centre = keep[0]
		_scale = keep[1]
	var ids: Array = App.world.regions.keys()
	var lines: Array[PackedVector3Array] = App.world.map_outlines()
	for i: int in lines.size():
		_add_coast(lines[i], ids[i] if i < ids.size() else "")
	App.world.nav.found.connect(func(id: String) -> void:
		if id == "" and _fit_soon:
			fit_way()
		queue_redraw())


func view() -> Array:
	return [_centre, _scale]


func _add_coast(outline: PackedVector3Array, id: String) -> void:
	var land: PackedVector2Array = PackedVector2Array()
	var mid: Vector2 = Vector2.ZERO
	for p: Vector3 in outline:
		land.append(_flat(p))
		mid += _flat(p) / outline.size()
	var rings: Array = []
	for grow: float in [9.0, 20.0, 34.0]:
		rings.append(Geometry2D.offset_polygon(land, grow, Geometry2D.JOIN_ROUND))
	var inner: Array = [Geometry2D.offset_polygon(land, -22.0, Geometry2D.JOIN_ROUND), Geometry2D.offset_polygon(land, -52.0, Geometry2D.JOIN_ROUND)]
	_coasts.append({"land": land, "rings": rings, "inner": inner, "mid": mid, "id": id})


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func to_screen(v: Vector3) -> Vector2:
	return size / 2.0 + (_flat(v) - _centre) * _scale


func zoom(by: float) -> void:
	_scale = clampf(_scale * by, FAR, NEAR)
	queue_redraw()


func home() -> void:
	if App.world != null:
		_centre = _flat(App.world.player.global_position)
		_scale = maxf(_scale, 0.36)
		queue_redraw()


func fit_way() -> void:
	## Shows the whole way to the followed letter, or as much as fits. Waits for it while it is being looked up.
	var r: WayRoute = App.world.nav.route
	_fit_soon = r == null or not r.is_real()
	var box: Rect2 = Rect2(_flat(App.world.player.global_position), Vector2.ZERO)
	if App.world.tracked_point() is Vector3:
		box = box.expand(_flat(App.world.tracked_point()))
	if not _fit_soon:
		for p: Vector3 in r.points:
			box = box.expand(_flat(p))
	# The zoom buttons cover the left edge, so the way keeps clear of them.
	var room: Vector2 = (size - Vector2(170, 90)).max(Vector2(60, 60))
	_scale = clampf(minf(room.x / maxf(box.size.x, 1.0), room.y / maxf(box.size.y, 1.0)), FAR, 1.1)
	_centre = box.get_center() - Vector2(26.0, 0.0) / _scale
	queue_redraw()


# Drawing

func _draw() -> void:
	_reserve_marks()
	var sea: Color = Color.WHITE if Ui.strong() else Ui.col("map_sea")
	var ink: Color = Color.BLACK if Ui.strong() else Ui.col("map_ink")
	draw_rect(Rect2(Vector2.ZERO, size), sea)
	_draw_rhumbs(ink)
	if App.world == null:
		return
	var put: Transform2D = Transform2D(0.0, Vector2(_scale, _scale), 0.0, size / 2.0 - _centre * _scale)
	for c: Dictionary in _coasts:
		_draw_coast(c, put, ink)
	_draw_paths(put, ink)
	_draw_lanes(ink)
	if not Ui.strong():
		InkBox.grain(get_canvas_item(), Rect2(Vector2.ZERO, size), 0.8)
	_draw_silhouettes(ink)
	RouteInk.draw(self, App.world.nav.route, to_screen, App.world.nav.done_m)
	for c: Dictionary in _coasts:
		if c["id"] != "" and _scale < 0.75:
			_name(put * (c["mid"] as Vector2), Data.text("region_" + str(c["id"])), 15, ink, Ui.capitals(800))
	_draw_marks(ink)
	_draw_frame(ink)


func _reserve_marks() -> void:
	## Names keep clear of posts, the goal, Iri and the zoom buttons.
	_taken = [Rect2(0, 0, 70, 186)]
	if App.world == null:
		return
	var spots: Array[Vector2] = [to_screen(App.world.player.global_position)]
	for id: String in Travel.posts():
		spots.append(to_screen(Travel.pad(id)))
	if App.world.tracked_point() is Vector3:
		spots.append(to_screen(App.world.tracked_point()))
	for p: Vector2 in spots:
		_taken.append(Rect2(p - Vector2(12, 12), Vector2(24, 24)))


func _draw_rhumbs(ink: Color) -> void:
	## Compass lines cross the open water from a rose in the south.
	var rose: Vector2 = to_screen(Vector3(-150, 0, 330))
	var tone: Color = Color(ink, 0.13)
	for i: int in 16:
		draw_line(rose, rose + Vector2.from_angle(i * TAU / 16) * 4000.0, tone, 1.0, true)
	var r: float = clampf(105.0 * _scale, 22.0, 80.0)
	draw_arc(rose, r, 0, TAU, 48, Color(ink, 0.4), 1.0, true)
	draw_arc(rose, r * 0.84, 0, TAU, 48, Color(ink, 0.25), 1.0, true)
	for i: int in 8:
		var a: float = i * TAU / 8 - PI / 2
		var long: float = r * (1.18 if i % 2 == 0 else 0.76)
		var tip: Vector2 = rose + Vector2.from_angle(a) * long
		for side: float in [-1.0, 1.0]:
			var hip: Vector2 = rose + Vector2.from_angle(a + side * PI / 8) * r * 0.24
			if side > 0:
				draw_colored_polygon(PackedVector2Array([rose, hip, tip]), Color(ink, 0.55))
			draw_polyline(PackedVector2Array([rose, hip, tip]), Color(ink, 0.55), 1.0, true)
	var f: Font = Ui.serif(800)
	draw_string(f, rose + Vector2(-20, -r * 1.25), "N", HORIZONTAL_ALIGNMENT_CENTER, 40, 14, Color(ink, 0.7))


func _draw_coast(c: Dictionary, put: Transform2D, ink: Color) -> void:
	for i: int in c["rings"].size():
		for ring: PackedVector2Array in c["rings"][i]:
			_line(put * ring, Color(ink, 0.34 - i * 0.09), 1.0)
	var land: PackedVector2Array = put * (c["land"] as PackedVector2Array)
	draw_colored_polygon(Transform2D(0.0, Vector2(1.5, 3.0)) * land, Color(ink, 0.22))
	draw_colored_polygon(land, Color.WHITE if Ui.strong() else Ui.col("map_land"))
	for i: int in 2:
		for ring: PackedVector2Array in c["inner"][i]:
			if ring.size() > 2:
				if not Ui.strong() and not Geometry2D.triangulate_polygon(put * ring).is_empty():
					draw_colored_polygon(put * ring, Color(Ui.col("ink_A"), 0.07))
				_line(put * ring, Color(ink, 0.16), 1.0)
	_line(land, ink, 2.0)


func _line(pts: PackedVector2Array, tone: Color, width: float) -> void:
	pts.append(pts[0])
	draw_polyline(pts, tone, width, true)


func _draw_paths(put: Transform2D, ink: Color) -> void:
	## The trodden paths of each island, from close enough to be of use.
	if _scale < 0.2:
		return
	for id: String in App.world.regions:
		var area: String = Data.area_of(id)
		var o: Vector2 = _flat(Data.origin(area))
		for t: Dictionary in Dressing.block(area).get("paths", []):
			var line: PackedVector2Array = []
			for e: Array in t["p"]:
				line.append(put * (o + Vector2(e[0], -e[1])))
			draw_polyline(line, Color(ink, 0.3), clampf(float(t["w"]) * _scale, 1.0, 3.0), true)


func _draw_lanes(ink: Color) -> void:
	# A drawn way matters more than the lanes, so they step back.
	var faint: float = 0.3 if App.world.nav.has_way() else 0.6
	for lane: Array in SeaChart.lanes():
		var a: Variant = SeaChart.centre(lane[0])
		var b: Variant = SeaChart.centre(lane[1])
		if a == null or b == null:
			continue
		var from: Vector2 = to_screen(a)
		var to: Vector2 = to_screen(b)
		var bow: Vector2 = (to - from).orthogonal() * 0.08
		var last: Vector2 = from
		var n: int = maxi(6, int(from.distance_to(to) / 11.0))
		for i: int in range(1, n + 1):
			var t: float = i / float(n)
			var at: Vector2 = from.lerp(to, t) + bow * sin(t * PI)
			if i % 2 == 1:
				draw_line(last, at, Color(ink, faint), 1.6, true)
			last = at
		var words: String = SeaChart.lane_name(lane[0], lane[1])
		if words != "" and _scale > 0.22:
			_name((from + to) / 2.0 + bow + Vector2(0, -6), words, 13, ink, Ui.italic(600))


func _draw_silhouettes(ink: Color) -> void:
	## Islands nobody has charted yet: a pencilled ring with a picture of what sailors say is there.
	var marks: Dictionary = Data.file("presentation_r1")["landmarks"]
	for id: String in marks:
		if SeaChart.charted(id):
			continue
		var at: Vector2 = to_screen(Geo.to_world(marks[id]["at"][0], marks[id]["at"][1]))
		var picture: Texture2D = Ui.art("stamp_" + id)
		for i: int in 18:
			draw_arc(at, 30, i * TAU / 18, (i + 0.55) * TAU / 18, 4, Color(ink, 0.8), 1.6, true)
		if picture != null:
			draw_texture_rect_region(picture, Rect2(at - Vector2(19, 19), Vector2(38, 38)), Rect2(40, 60, 240, 240), Color(ink, 0.75))
		_name(at + Vector2(0, 46), marks[id]["name"], 14, ink, Ui.capitals(800))


func _draw_marks(ink: Color) -> void:
	_name(to_screen(App.world.player.global_position), Data.text("you_here"), 13, ink, Ui.font(true), true)
	for id: String in Travel.posts():
		var p: Vector2 = to_screen(Travel.pad(id))
		var on: bool = QuestBook.has_post(id)
		var brass: Color = Color.BLACK if Ui.strong() else Ui.col("brass_dark")
		draw_circle(p + Vector2(0, 1.5), 12.0, Color(0.02, 0.05, 0.07, 0.3), true, -1.0, true)
		draw_circle(p, 11.5, brass if on else Ui.col("card"), true, -1.0, true)
		draw_arc(p, 11.5, 0, TAU, 28, brass, 1.6, true)
		draw_texture_rect(Ui.icon("stamp" if on else "lock"), Rect2(p - Vector2(7.5, 7.5), Vector2(15, 15)), false, Ui.col("card") if on else brass)
		if id == chosen:
			draw_arc(p, 17.0, 0, TAU, 32, ink, 2.0, true)
		var same: bool = Travel.posts()[id]["name"] == Data.text("region_" + str(Travel.posts()[id]["region"])) and _scale < 0.75
		if (on and _scale >= NAMES_AT and not same) or id == chosen:
			_name(p, Travel.posts()[id]["name"], 13, ink, Ui.font(true), true)
	var goal: Variant = App.world.tracked_point()
	if goal is Vector3:
		_draw_goal(to_screen(goal))
	if App.world.pin is Vector3:
		var n: Vector2 = to_screen(App.world.pin)
		draw_texture_rect(Ui.icon("pin"), Rect2(n - Vector2(13, 25), Vector2(26, 26)), false, ink)
	var me: Vector2 = to_screen(App.world.player.global_position)
	var dir: Vector2 = _flat(Geo.yaw_dir(App.world.player.facing()))
	draw_circle(me, 15.0, Color(Ui.col("card"), 0.7), true, -1.0, true)
	var arrow: PackedVector2Array = PackedVector2Array([me + dir * 13, me + dir.orthogonal() * 8 - dir * 8, me - dir * 3.5, me - dir.orthogonal() * 8 - dir * 8])
	draw_colored_polygon(arrow, ink)
	_line(arrow, ink, 1.4)


func _draw_goal(g: Vector2) -> void:
	## The tracked letter. Off the edge it waits at the border, on the side where it lies.
	var room: Rect2 = Rect2(Vector2.ZERO, size).grow(-22.0)
	var at: Vector2 = g.clamp(room.position, room.end)
	draw_circle(at + Vector2(0, 1.5), 13.5, Color(0.02, 0.05, 0.07, 0.3), true, -1.0, true)
	draw_circle(at, 13.0, Color.BLACK if Ui.strong() else Ui.col("plate"), true, -1.0, true)
	draw_arc(at, 13.0, 0, TAU, 30, Ui.col("brass_light"), 1.6, true)
	draw_texture_rect(Ui.icon("letters"), Rect2(at - Vector2(8.5, 8.5), Vector2(17, 17)), false, Ui.ink())


func _draw_frame(ink: Color) -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(r.grow(-1.0), ink, false, 2.0)
	draw_rect(r.grow(-6.0), Color(ink, 0.6), false, 1.0)
	var n: int = int(size.x / 26.0)
	for i: int in n:
		if i % 2 == 0:
			var w: float = (size.x - 12.0) / n
			draw_rect(Rect2(6 + i * w, 2, w, 3), Color(ink, 0.6))
			draw_rect(Rect2(6 + i * w, size.y - 5, w, 3), Color(ink, 0.6))


func _name(at: Vector2, text: String, base: float, ink: Color, f: Font, beside: bool = false) -> void:
	## Names never print over each other. The first one drawn keeps the place.
	## A post's name stays right beside its own mark, or is left out.
	var px: int = Ui.px(base)
	var wide: Vector2 = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	if at.x < -60.0 or at.x > size.x + 60.0:
		return
	at.x = clampf(at.x, wide.x / 2.0 + 10.0, maxf(size.x - wide.x / 2.0 - 10.0, wide.x / 2.0 + 10.0))
	var box: Rect2 = Rect2(at - Vector2(wide.x / 2.0, px * 0.9), Vector2(wide.x, px * 1.2))
	var tries: Array[Vector2] = [Vector2.ZERO, Vector2(0, px * 1.3), Vector2(0, -px * 1.3), Vector2(0, px * 2.8), Vector2(0, -px * 2.8)]
	if beside:
		tries = [Vector2(0, -18), Vector2(0, 16 + px), Vector2(18 + wide.x / 2.0, px * 0.35), Vector2(-18 - wide.x / 2.0, px * 0.35)]
	for nudge: Vector2 in tries:
		var tried: Rect2 = Rect2(box.position + nudge, box.size)
		if tried.position.y < 8.0 or tried.end.y > size.y - 8.0:
			continue
		if not _taken.any(func(r: Rect2) -> bool: return r.intersects(tried)):
			_taken.append(tried)
			var from: Vector2 = Vector2(tried.position.x, tried.position.y + px * 0.9)
			draw_string_outline(f, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Color(Color.WHITE if Ui.strong() else Ui.col("paper"), 0.85))
			draw_string(f, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
			return


# Fingers and mouse

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_pinch(event)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_drag = 0.0
			elif _drag < 8.0:
				_tap(event.position)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom(1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.87)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag += event.relative.length()
		if _touches.size() < 2:
			_centre -= event.relative / _scale
			queue_redraw()
	elif event is InputEventMagnifyGesture:
		zoom(event.factor)


func _pinch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
	elif _touches.size() == 2 and _touches.has(event.index):
		var before: float = _touches.values()[0].distance_to(_touches.values()[1])
		_touches[event.index] = event.position
		var after: float = _touches.values()[0].distance_to(_touches.values()[1])
		if before > 10.0:
			_drag = 99.0
			zoom(after / before)
	else:
		_touches[event.index] = event.position


func _tap(at: Vector2) -> void:
	var best: String = ""
	var best_d: float = 26.0
	for id: String in Travel.posts():
		var d: float = to_screen(Travel.pad(id)).distance_to(at)
		if d < best_d:
			best = id
			best_d = d
	chosen = best
	queue_redraw()
	if best != "":
		picked.emit("post", best)
		return
	var marks: Dictionary = Data.file("presentation_r1")["landmarks"]
	for id: String in marks:
		if not SeaChart.charted(id) and to_screen(Geo.to_world(marks[id]["at"][0], marks[id]["at"][1])).distance_to(at) < 36.0:
			picked.emit("landmark", id)
			return
	var w: Vector2 = _centre + (at - size / 2.0) / _scale
	spot = Vector3(w.x, 0, w.y)
	picked.emit("spot", "")
