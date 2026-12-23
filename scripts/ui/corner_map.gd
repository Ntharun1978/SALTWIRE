class_name CornerMap
extends Button
## A small round map of what lies around Iri: coast, paths, posts, the goal and the way. Ahead is up. A tap opens the chart.

const GAP: float = 7.0
const PICTURE_CELL_M: float = 2.0

## True while a banner needs the room.
var crowded: bool = false
var _face: ColorRect
var _mat: ShaderMaterial
var _top: Control
var _area: String = ""
var _map: Dictionary = {}
var _last: Array = []
var _placed_for: int = 0
var _reach: float = 62.0


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pressed.connect(func() -> void:
		Audio.play("ui_tap")
		App.push_screen("chart"))
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/ui/corner_map.gdshader")
	_face = ColorRect.new()
	_face.material = _mat
	_top = Control.new()
	_top.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for c: Control in [_face, _top]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(c)
	_top.draw.connect(_draw_top)


func refresh(delta: float, layout: Dictionary, words: Rect2) -> void:
	## Called by the status bar, which knows the touch controls and the words under the compass.
	var world: Node = App.world
	var on: bool = Settings.get_value("corner_map") and world.boss == null
	if on:
		_settle(layout)
		on = size.x > 1.0
	var hide_now: bool = crowded or (words.has_area() and words.grow(2.0).intersects(get_rect().grow(-size.x * 0.1)))
	modulate.a = move_toward(modulate.a, 0.0 if hide_now else 1.0, delta * 4.0)
	visible = on and modulate.a > 0.01
	if visible:
		_update(world)


# Where it sits

func _settle(layout: Dictionary) -> void:
	# The controls live in one dictionary that is filled anew, so only its contents can tell a change.
	var key: int = [App.safe_rect(), get_viewport_rect().size, layout].hash()
	if key == _placed_for:
		return
	_placed_for = key
	var spot: Vector3 = find_room(App.safe_rect(), layout)
	position = Vector2(spot.x - spot.z, spot.y - spot.z).round()
	size = Vector2.ONE * roundf(spot.z * 2.0)
	_last = []


static func find_room(safe: Rect2, layout: Dictionary) -> Vector3:
	## The best free circle near the upper right corner, as x, y and radius. A radius of zero means there is none.
	var most: float = clampf(safe.size.y * 0.12, 38.0, 80.0)
	var words: float = HudCompass.words_width(safe) / 2.0
	var mid: float = safe.get_center().x
	var walls: Array[Rect2] = [Rect2(safe.end.x - 106.0, 0, 106, 56), Rect2(safe.position, Vector2(HudVitals.bar_width() + 12.0, 52)), Rect2(mid - minf(words, 125.0), 0, minf(words, 125.0) * 2.0, 100)]
	var best: Vector3 = Vector3.ZERO
	var best_d: float = INF
	for r: float in [most, most * 0.92, most * 0.84, 32.0, 28.0]:
		var y: float = 8.0 + r
		while y < safe.size.y * 0.6:
			var x: float = safe.end.x - r
			while x > safe.position.x + r:
				# A little smaller is fine when it keeps the view in the middle free.
				var d: float = Vector2(x, y).distance_to(Vector2(safe.end.x, 0.0)) + (most - r) * 5.0
				if d < best_d and _is_free(Vector2(x, y), r, walls, layout):
					best = Vector3(x, y, r)
					best_d = d
				x -= 3.0
			y += 3.0
	return best


static func _is_free(c: Vector2, r: float, walls: Array[Rect2], layout: Dictionary) -> bool:
	for w: Rect2 in walls:
		if c.distance_to(c.clamp(w.position, w.end)) < r + GAP:
			return false
	for id: String in layout:
		if c.distance_to(layout[id]["centre"]) < r + float(layout[id]["diameter"]) / 2.0 + GAP:
			return false
	return true


# What it shows

func _update(world: Node) -> void:
	var p: Player = world.player
	var me: Vector3 = p.skiff.global_position if p.skiff != null else p.global_position
	_reach = 150.0 if p.skiff != null else 62.0
	var now: Array = [me.snappedf(0.25), snappedf(world.camera_yaw(), 0.01), snappedf(p.facing(), 0.03), world.tracked_point(), world.nav.route, size, Ui.strong(), _reach]
	if now == _last:
		return
	_last = now
	_pick_island(world, me)
	_mat.set_shader_parameter("middle", (Vector2(me.x, me.z) - _map["corner"]) / _map["size"])
	_mat.set_shader_parameter("span", Vector2.ONE * _reach * 2.0 / _map["size"])
	_mat.set_shader_parameter("turn", -world.camera_yaw())
	_mat.set_shader_parameter("radius_px", size.x / 2.0)
	_mat.set_shader_parameter("ink_width", 0.12 if _reach < 100.0 else 0.2)
	_top.queue_redraw()


func _pick_island(world: Node, me: Vector3) -> void:
	var id: String = world.region_at(me)
	var area: String = Data.area_of(id) + str(Ui.strong())
	if area == _area:
		return
	_area = area
	var r: Region = world.regions[id]
	var picture: Texture2D = load("res://assets/map/corner_%s.png" % r.area)
	var wide: Vector2 = picture.get_size() * PICTURE_CELL_M
	_map = {"corner": Vector2(r.terrain.centre.x, r.terrain.centre.z) - wide / 2.0, "size": wide}
	var strong: bool = Ui.strong()
	_mat.set_shader_parameter("island", picture)
	_mat.set_shader_parameter("land", Color.WHITE if strong else Ui.col("map_land"))
	_mat.set_shader_parameter("high", Color.WHITE if strong else Ui.col("map_land").darkened(0.16))
	_mat.set_shader_parameter("sea", Color(0.72, 0.8, 0.82) if strong else Ui.col("map_sea"))
	_mat.set_shader_parameter("ink", Color.BLACK if strong else Ui.col("map_ink"))
	_mat.set_shader_parameter("road", Color(0.55, 0.5, 0.42) if strong else Ui.col("brass").lerp(Ui.col("map_land"), 0.25))
	_mat.set_shader_parameter("rim", Color.WHITE if strong else Ui.col("brass_light"))


func _spot(at: Vector3, me: Vector3) -> Vector2:
	var d: Vector2 = Vector2(at.x - me.x, at.z - me.z).rotated(App.world.camera_yaw())
	return size / 2.0 + d * size.x / 2.0 / _reach


func _draw_top() -> void:
	var world: Node = App.world
	if world == null or world.player == null or _last.is_empty():
		return
	var me: Vector3 = _last[0]
	var mid: Vector2 = size / 2.0
	var r: float = size.x / 2.0
	var ink: Color = Color.BLACK if Ui.strong() else Ui.col("map_ink")
	_draw_way(world.nav, me, mid, r)
	for id: String in Travel.posts():
		var at: Vector2 = _spot(Travel.pad(id), me)
		if at.distance_to(mid) < r - 10.0:
			var on: bool = QuestBook.has_post(id)
			_top.draw_circle(at, 5.2, Ui.col("card"), true, -1.0, true)
			_top.draw_circle(at, 4.0, Ui.col("brass_dark"), on, -1.0 if on else 1.4, true)
	var north: Vector2 = mid + Vector2(0, -1).rotated(world.camera_yaw()) * (r - 1.0)
	_top.draw_circle(north, 7.5, Ui.col("night"), true, -1.0, true)
	_top.draw_string(Ui.serif(800), north + Vector2(-8, 4), "N", HORIZONTAL_ALIGNMENT_CENTER, 16, 11, Ui.ink())
	var goal: Variant = world.tracked_point()
	if goal is Vector3:
		_draw_goal(_spot(goal, me), mid, r)
	var dir: Vector2 = Vector2(0, -1).rotated(world.camera_yaw() - world.player.facing())
	var side: Vector2 = dir.orthogonal()
	_top.draw_circle(mid, 9.0, Color(Ui.col("card"), 0.8), true, -1.0, true)
	var arrow: PackedVector2Array = [mid + dir * 8.5, mid + side * 5.4 - dir * 5.6, mid - dir * 2.4, mid - side * 5.4 - dir * 5.6]
	_top.draw_colored_polygon(arrow, ink)


func _draw_way(nav: Navigator, me: Vector3, mid: Vector2, r: float) -> void:
	## Dots at even steps, larger where she walks and longer apart at sea.
	if not nav.has_way():
		return
	var tone: Color = Color.BLACK if Ui.strong() else Ui.col("ink_A")
	var step: float = _reach / r * 6.5
	var m: float = ceilf(nav.done_m / step) * step
	var end: float = minf(nav.route.length(), nav.done_m + _reach * 3.0)
	while m <= end:
		var at: Vector2 = _spot(nav.route.point_at(m), me)
		if at.distance_to(mid) < r - 7.0:
			_top.draw_circle(at, 2.9, Color(Ui.col("card"), 0.95), true, -1.0, true)
			_top.draw_circle(at, 1.8, tone, true, -1.0, true)
		m += step


func _draw_goal(at: Vector2, mid: Vector2, r: float) -> void:
	## The letter, or a mark on the rim on the side where it lies.
	var off: Vector2 = at - mid
	var beyond: bool = off.length() > r - 9.0
	if beyond:
		at = mid + off.normalized() * (r - 5.0)
	_top.draw_circle(at, 7.6, Ui.col("brass_light"), true, -1.0, true)
	_top.draw_circle(at, 6.4, Color.BLACK if Ui.strong() else Ui.col("plate"), true, -1.0, true)
	_top.draw_texture_rect(Ui.icon("letters"), Rect2(at - Vector2.ONE * 4.2, Vector2.ONE * 8.4), false, Ui.ink())
