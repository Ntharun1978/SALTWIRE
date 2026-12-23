extends Control
## The harbour behind the title: sheets of cut paper, a wire with letters running along it, and a skiff.
## Every sheet is drawn once. Only positions change per frame.

## Behind a menu the picture stands still.
var still: bool = false
var _t: float = 0.0
var _c: Dictionary = {}
var _sway: Array[Array] = []
var _clouds: Array[Array] = []
var _skiff: Control
var _air: Control
var _wire: PackedVector2Array = PackedVector2Array()
var _tree: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_build()
	resized.connect(_build)


func _build() -> void:
	for k: Node in get_children():
		k.queue_free()
	_sway.clear()
	_clouds.clear()
	if size.x < 8.0:
		return
	_c = Data.file("colours_r1")["title"]
	var w: float = size.x
	var h: float = size.y
	var sea: float = h * 0.66
	_wire.clear()
	for i: int in 41:
		var t: float = i / 40.0
		_wire.append(Vector2(lerpf(-20.0, w + 20.0, t), lerpf(h * 0.04, h * 0.17, t) + sin(t * PI) * h * 0.12))
	_cloud(Vector2(w * 0.46, h * 0.36), 1.25, "cloud_far", 2.0)
	_cloud(Vector2(w * 0.90, h * 0.28), 1.1, "cloud_far", 1.4)
	_add(PaperCut.new().ground(PaperCut.hills(w * 0.36, w * 0.60, sea + 14, h * 0.17, 0.4), sea + 18, _tone("far"), _tone("far").lightened(0.25), 10.0))
	_lighthouse(Vector2(w * 0.955, sea - h * 0.085), h * 0.17)
	_add(PaperCut.new().ground(PaperCut.hills(w * 0.86, w * 1.12, sea + 14, h * 0.14, 2.2), sea + 18, _tone("mid"), _tone("far"), 10.0))
	_kiln(Vector2(w * 0.465, sea - h * 0.115), h * 0.13)
	_cloud(Vector2(w * 0.66, h * 0.55), 1.0, "cloud", 3.4)
	_tree = Vector2(w * 0.755, sea - h * 0.045)
	_rainroot(h)
	_add(PaperCut.new().ground(PaperCut.hills(w * 0.58, w * 0.94, sea + 16, h * 0.125, 1.3, 7.0), sea + 20, _tone("near_top"), _tone("near"), 12.0))
	_cloud(Vector2(w * 0.97, h * 0.60), 0.9, "cloud", 4.4)
	for i: int in 5:
		var tone: Color = _tone("wave_" + ["a", "b", "c", "d", "e"][i])
		var base: float = sea + h * [0.03, 0.085, 0.155, 0.235, 0.325][i]
		var sheet: PaperCut = PaperCut.new().ground(PaperCut.waves(w, base, 6.0 + i * 3.0, 52.0 + i * 24.0, i * 37.0), h + 40, tone, tone.darkened(0.22), 12.0 + i * 3.0)
		if i == 3:
			_make_skiff(Vector2(w * 0.60, base - h * 0.055), h / 400.0)
		_add(sheet)
		_sway.append([sheet, 5.0 + i * 3.5, 0.32 + i * 0.05, i * 1.3])
	_air = Control.new()
	_air.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air.draw.connect(_draw_air)
	add_child(_air)
	queue_redraw()
	_move()


func _tone(id: String) -> Color:
	return Color(_c[id])


func _add(c: Control) -> void:
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if still or Ui.calm() or _air == null:
		return
	_t += delta
	_move()
	_air.queue_redraw()


func _move() -> void:
	for s: Array in _sway:
		s[0].position = Vector2(sin(_t * s[2] + s[3]) * s[1], cos(_t * s[2] * 1.6 + s[3]) * 1.8)
	for c: Array in _clouds:
		c[0].position.x = fposmod(c[1] + _t * c[2] + 160.0, size.x + 320.0) - 160.0 - c[1]
	if _skiff != null:
		_skiff.rotation = sin(_t * 0.8) * 0.035
		_skiff.position.y = _skiff.get_meta("y") + sin(_t * 0.55) * 2.5


func _draw() -> void:
	## Sky and sun. Both stay behind every sheet.
	if size.x < 8.0 or _c.is_empty():
		return
	var w: float = size.x
	var h: float = size.y
	var rid: RID = get_canvas_item()
	InkBox.quad(rid, Vector2.ZERO, Vector2(w, 0), Vector2(w, h * 0.36), Vector2(0, h * 0.36), _tone("sky_top"), _tone("sky_mid"))
	InkBox.quad(rid, Vector2(0, h * 0.36), Vector2(w, h * 0.36), Vector2(w, h * 0.70), Vector2(0, h * 0.70), _tone("sky_mid"), _tone("sky_low"))
	var sun: Vector2 = Vector2(w * 0.60, h * 0.44)
	for i: int in 5:
		draw_circle(sun, h * (0.40 - i * 0.055), Color(_tone("sun"), 0.10), true, -1.0, true)
	draw_circle(sun, h * 0.135, _tone("sun"), true, -1.0, true)
	draw_arc(sun, h * 0.155, 0, TAU, 72, Color(_tone("sun"), 0.8), 1.4, true)
	InkBox.grain(rid, Rect2(Vector2.ZERO, size), 0.8)


func _cloud(at: Vector2, scale_by: float, tone: String, speed: float) -> void:
	var c: PaperCut = PaperCut.new()
	c.shape(PaperCut.cloud(at, scale_by * size.y / 400.0, int(at.x)), Color(_tone(tone), 0.94), 8.0)
	_add(c)
	_clouds.append([c, at.x, speed])


func _kiln(at: Vector2, tall: float) -> void:
	var k: float = tall / 100.0
	var body: PackedVector2Array = PaperCut.curve([Vector2(-34, 12), Vector2(-30, -30), Vector2(-14, -72), Vector2(-11, -100), Vector2(11, -100), Vector2(14, -72), Vector2(30, -30), Vector2(34, 12)], 4)
	_add(PaperCut.new().shape(Transform2D(0.0, Vector2(k, k), 0.0, at) * body, _tone("far").darkened(0.08), 5.0))


func _lighthouse(at: Vector2, tall: float) -> void:
	var k: float = tall / 100.0
	var at_scale: Transform2D = Transform2D(0.0, Vector2(k, k), 0.0, at)
	var c: PaperCut = PaperCut.new()
	c.shape(at_scale * PackedVector2Array([Vector2(-15, 14), Vector2(-9, -78), Vector2(9, -78), Vector2(15, 14)]), _tone("cloud"), 5.0)
	c.shape(at_scale * PackedVector2Array([Vector2(-12.4, -26), Vector2(-11, -48), Vector2(11, -48), Vector2(12.4, -26)]), _tone("mid"), 0.0, 0.0)
	c.shape(at_scale * PackedVector2Array([Vector2(-13, -78), Vector2(-13, -83), Vector2(13, -83), Vector2(13, -78)]), _tone("near"), 2.0)
	c.shape(at_scale * PackedVector2Array([Vector2(-9, -94), Vector2(0, -108), Vector2(9, -94)]), _tone("near"), 2.0)
	_add(c)


func _rainroot(h: float) -> void:
	## The great tree: a trunk that spreads into roots and an umbrella of paper leaves.
	var k: float = h / 400.0
	var put: Transform2D = Transform2D(0.0, Vector2(k, k), 0.0, _tree)
	var trunk: PackedVector2Array = PaperCut.curve([Vector2(-46, 26), Vector2(-22, 0), Vector2(-14, -40), Vector2(-15, -96), Vector2(-24, -140), Vector2(24, -140), Vector2(15, -96), Vector2(13, -40), Vector2(24, 0), Vector2(50, 26)], 6)
	var c: PaperCut = PaperCut.new()
	c.shape(put * trunk, _tone("bark"), 8.0)
	for x: float in [-7.0, 1.0, 8.0]:
		c.line(put * PaperCut.curve([Vector2(x * 2.4, 14), Vector2(x, -34), Vector2(x * 0.9, -128)], 8), Color(_tone("bark_light"), 0.7), 1.6 * k)
	for part: Array in [[1.0, 0.0, "canopy_deep"], [0.90, -13.0, "canopy"], [0.66, -27.0, "canopy_light"]]:
		c.shape(put * _dome(part[0], part[1]), _tone(part[2]), 8.0)
	for i: int in 9:
		var a: float = lerpf(-1.0, 1.0, i / 8.0)
		c.line(put * PaperCut.curve([Vector2(a * 10, -210), Vector2(a * 74, -190 + absf(a) * 12), Vector2(a * 112, -146 + absf(a) * 4)], 8), Color(_tone("canopy_deep"), 0.4), 1.3 * k)
	for i: int in 13:
		var x: float = lerpf(-112, 112, i / 12.0)
		var top: float = -126.0
		var drop: float = 14.0 + 12.0 * absf(sin(i * 2.7))
		c.line(put * PackedVector2Array([Vector2(x, top), Vector2(x, top + drop)]), Color(_tone("wire"), 0.6), 1.0)
		c.shape(put * PackedVector2Array([Vector2(x - 3.4, top + drop), Vector2(x + 3.4, top + drop), Vector2(x + 3.4, top + drop + 10), Vector2(x - 3.4, top + drop + 10)]), _tone("sail"), 2.0)
	_add(c)


func _dome(wide: float, rise: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in 33:
		var a: float = PI + PI * i / 32.0
		out.append(Vector2(cos(a) * 126 * wide, sin(a) * 86 * wide - 128 + rise * 0.8))
	var n: int = 9
	for i: int in n * 6 + 1:
		var t: float = 1.0 - i / float(n * 6)
		out.append(Vector2(lerpf(-126, 126, t) * wide, -128 + rise * 0.8 - absf(sin(t * n * PI)) * 11.0 * wide))
	return out


func _make_skiff(at: Vector2, k: float) -> void:
	var c: PaperCut = PaperCut.new()
	var s: Transform2D = Transform2D(0.0, Vector2(k, k) * 1.15, 0.0, Vector2.ZERO)
	c.line(s * PackedVector2Array([Vector2(-3, 6), Vector2(-3, -88)]), _tone("bark"), 3.0 * k)
	c.shape(s * PaperCut.curve([Vector2(0, -84), Vector2(34, -54), Vector2(46, -14), Vector2(20, -10), Vector2(0, -13)], 8), _tone("sail"), 6.0)
	c.shape(s * PaperCut.curve([Vector2(-7, -72), Vector2(-26, -42), Vector2(-34, -14), Vector2(-7, -13)], 8), _tone("sail").darkened(0.10), 6.0)
	for y: float in [-58.0, -34.0]:
		c.line(s * PackedVector2Array([Vector2(1, y), Vector2(26 - (y + 34) * -0.55, y + 4)]), Color(_tone("wire"), 0.25), 1.0)
	# Whoever is at the tiller is only a shape from here.
	c.shape(s * PaperCut.curve([Vector2(-36, -4), Vector2(-37, -16), Vector2(-31, -22), Vector2(-25, -16), Vector2(-24, -4)], 5), _tone("wire"), 0.0)
	c.shape(s * PaperCut.curve([Vector2(-34.5, -25), Vector2(-31, -29.5), Vector2(-27, -26), Vector2(-28.5, -21), Vector2(-33, -21), Vector2(-34.5, -25)], 5), _tone("wire"), 0.0)
	c.shape(s * PaperCut.curve([Vector2(-50, -8), Vector2(-40, 10), Vector2(-20, 17), Vector2(24, 17), Vector2(44, 9), Vector2(56, -10), Vector2(30, -5), Vector2(-24, -4), Vector2(-50, -8)], 6), _tone("bark"), 5.0)
	c.line(s * PaperCut.curve([Vector2(-46, -3), Vector2(-24, 1), Vector2(30, 0), Vector2(51, -5)], 6), _tone("bark_light"), 2.0 * k)
	c.position = at
	c.set_meta("y", at.y)
	add_child(c)
	_skiff = c


func _along(t: float) -> Vector2:
	var f: float = clampf(t, 0.0, 0.999) * (_wire.size() - 1)
	return _wire[int(f)].lerp(_wire[int(f) + 1], f - int(f))


func _draw_air() -> void:
	## Everything that moves in the air: the wire, its letters and the rain that falls upwards.
	_air.draw_polyline(_wire, _tone("wire"), 2.2, true)
	for i: int in 4:
		var t: float = fposmod(_t * 0.012 + i * 0.27 + 0.10, 1.0)
		var p: Vector2 = _along(t)
		var swing: float = sin(_t * 1.1 + i * 2.0) * 0.10
		_air.draw_set_transform(p, swing, Vector2.ONE * size.y / 400.0)
		_air.draw_circle(Vector2(0, 2), 2.6, _tone("wire"), true, -1.0, true)
		_air.draw_line(Vector2(0, 2), Vector2(0, 11), _tone("wire"), 1.2, true)
		_air.draw_rect(Rect2(-12, 13, 24, 16), Color(0.02, 0.08, 0.12, 0.2))
		_air.draw_rect(Rect2(-12, 11, 24, 16), _tone("sail"))
		_air.draw_polyline(PackedVector2Array([Vector2(-12, 11), Vector2(0, 20), Vector2(12, 11)]), Color(_tone("wire"), 0.55), 1.1, true)
	_air.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var k: float = size.y / 400.0
	var drops: PackedVector2Array = PackedVector2Array()
	for i: int in 44:
		var x: float = _tree.x + sin(i * 12.9) * 128.0 * k
		var y: float = _tree.y + 10.0 - fposmod(_t * 26.0 + i * 37.0, 128.0) * k
		drops.append_array([Vector2(x, y), Vector2(x, y - 6.0 * k)])
	_air.draw_multiline(drops, Color(_tone("sun"), 0.6), 1.4, true)
