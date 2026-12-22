class_name InkBox
extends StyleBox
## Paper sheets, cards, perforated stamps and brass-edged plates, drawn as vectors with one tiling grain.
## A control keeps the drawing until it changes, so these cost nothing per frame.

const GRAIN: String = "res://assets/ui/grain.png"

## Held here, because a canvas item does not keep the texture alive.
static var _grain: Texture2D = null

var kind: String = "sheet"
var fill: Color = Color.WHITE
var edge: Color = Color.TRANSPARENT
var radius: float = 4.0
var lift: float = 0.0
var shaded: float = 0.0
var rule: bool = false
var stripe: bool = false


static func make(kind_id: String, tone: Color, pad: float) -> InkBox:
	var b: InkBox = InkBox.new()
	b.kind = kind_id
	b.fill = tone
	b.set_content_margin_all(pad)
	return b


static func sheet(pad: float = 18.0, airmail: bool = true) -> InkBox:
	var b: InkBox = make("sheet", Color.WHITE if Ui.strong() else Ui.col("paper"), pad)
	b.lift = 14.0
	b.radius = 5.0
	b.shaded = 0.0 if Ui.strong() else 0.5
	b.rule = true
	b.stripe = airmail
	b.edge = Color.BLACK if Ui.strong() else Color.TRANSPARENT
	if airmail:
		b.content_margin_top = pad + 4.0
	return b


static func card(pad: float = 12.0) -> InkBox:
	var b: InkBox = make("card", Color.WHITE if Ui.strong() else Ui.col("card"), pad)
	b.edge = Color(Ui.pen(), 1.0 if Ui.strong() else 0.18)
	b.lift = 3.0
	return b


static func stamp(pad: float = 9.0, tone: Variant = null) -> InkBox:
	var b: InkBox = make("stamp", (Color.WHITE if Ui.strong() else Ui.col("card")) if tone == null else tone, pad)
	b.lift = 3.0
	return b


static func plate(pad: float = 10.0, round_by: float = 8.0) -> InkBox:
	## Dark ink glass with a brass hairline, for anything over the world.
	var b: InkBox = make("plate", Ui.glass(), pad)
	b.radius = round_by
	b.edge = Color.WHITE if Ui.strong() else Color(Ui.col("brass_light"), 0.42)
	return b


static func focus() -> StyleBox:
	## Two rings, one dark and one light, so focus shows on paper and over the world.
	var b: InkBox = make("focus", Color.TRANSPARENT, 0)
	b.radius = 8.0
	return b


static func button(style: String, state: String) -> StyleBox:
	var b: InkBox = make("button", Color.TRANSPARENT, 10)
	b.content_margin_left = 16.0
	b.content_margin_right = 16.0
	b.radius = 7.0
	var down: bool = state in ["pressed", "hover_pressed"]
	match style:
		"main":
			b.fill = Color.BLACK if Ui.strong() else Ui.col("plate")
			b.edge = Color.WHITE if Ui.strong() else Ui.col("brass_light")
			b.lift = 1.0 if down else 4.0
		"glass":
			b.fill = Ui.glass()
			b.edge = Color.WHITE if Ui.strong() else Color(Ui.col("brass_light"), 0.42)
			b.radius = 24.0
			b.content_margin_left = 11.0
			b.content_margin_right = 11.0
		"quiet":
			b.fill = Color(Ui.pen(), 0.0)
			b.content_margin_left = 11.0
			b.content_margin_right = 11.0
		"tab":
			b.fill = Color(Ui.pen(), 0.0)
			b.kind = "tab"
			b.content_margin_left = 8.0
			b.content_margin_right = 8.0
		_:
			b.fill = Color.WHITE if Ui.strong() else Ui.col("card")
			b.edge = Color(Ui.pen(), 1.0 if Ui.strong() else 0.42)
			b.lift = 0.5 if down else 2.0
	if state == "disabled":
		b.fill.a *= 0.45
		b.edge.a *= 0.4
		b.lift = 0.0
	elif state == "hover":
		b.fill = b.fill.lightened(0.09) if style in ["main", "glass"] else Color(Ui.pen(), 0.08) if b.fill.a < 0.1 else b.fill.lightened(0.5)
	elif down and style == "tab":
		b.shaded = 1.0
	elif down:
		b.fill = b.fill.darkened(0.12) if b.fill.a > 0.1 else Color(Ui.pen(), 0.14)
		b.content_margin_top += 1.0
		b.content_margin_bottom -= 1.0
	return b


func _draw(to: RID, rect: Rect2) -> void:
	match kind:
		"stamp": _draw_stamp(to, rect)
		"focus": _draw_focus(to, rect)
		"tab": _draw_tab(to, rect)
		_: _draw_plain(to, rect)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(lift * 2.0 + 6.0)


func _flat(r: Rect2, tone: Color, line: Color, width: int, shadow: float, to: RID) -> void:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = tone
	b.set_corner_radius_all(int(minf(radius, minf(r.size.x, r.size.y) / 2.0)))
	b.corner_detail = 10 if radius > 10.0 else 5
	if line.a > 0.0:
		b.border_color = line
		b.set_border_width_all(width)
	if shadow > 0.0:
		b.shadow_color = Color(0.02, 0.05, 0.07, 0.34)
		b.shadow_size = int(maxf(shadow, 1.0))
		b.shadow_offset = Vector2(0, shadow * 0.4)
	b.draw(to, r)


func _draw_plain(to: RID, rect: Rect2) -> void:
	_flat(rect, fill, edge if kind != "button" or edge.a < 0.99 or Ui.strong() else Color.TRANSPARENT, 2 if Ui.strong() else 1, lift, to)
	if Ui.strong():
		return
	if kind == "sheet" or kind == "card":
		grain(to, rect.grow(-1.0), 0.8 if kind == "sheet" else 0.5)
	if shaded > 0.0:
		_age(to, rect)
	if stripe:
		_airmail(to, Rect2(rect.position, Vector2(rect.size.x, 6)))
	if rule:
		frame(to, rect.grow(-7.0) if not stripe else Rect2(rect.position + Vector2(7, 12), rect.size - Vector2(14, 19)), Color(Ui.pen(), 0.26))
	if kind == "button" and edge.a > 0.99:
		# An enamel plate: lighter towards the top, with a brass line just inside the edge.
		var top: Color = Color(Ui.col("plate_top"), fill.a * 0.8)
		var r: Rect2 = Rect2(rect.position + Vector2(2, radius * 0.6), rect.size - Vector2(4, radius))
		quad(to, r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), top, Color(top, 0.0))
		grain(to, rect.grow(-2.0), 0.5)
		_flat(rect.grow(-3.0), Color.TRANSPARENT, Color(edge, 0.72), 1, 0.0, to)
	elif kind == "button" and lift > 0.0:
		grain(to, rect.grow(-1.0), 0.5)
		_flat(rect.grow(-3.0), Color.TRANSPARENT, Color(Ui.col("rule"), 0.42), 1, 0.0, to)


func _draw_tab(to: RID, rect: Rect2) -> void:
	if fill.a > 0.0:
		_flat(rect, fill, Color.TRANSPARENT, 0, 0.0, to)
	if shaded > 0.0:
		var y: float = rect.end.y - 3.0
		RenderingServer.canvas_item_add_line(to, Vector2(rect.position.x + 6, y), Vector2(rect.end.x - 6, y), Ui.pen() if Ui.strong() else Ui.col("plate"), 3.0, true)


func _draw_focus(to: RID, rect: Rect2) -> void:
	_flat(rect.grow(4.0), Color.TRANSPARENT, Color.BLACK if Ui.strong() else Ui.col("night"), 5, 0.0, to)
	_flat(rect.grow(3.0), Color.TRANSPARENT, Color.WHITE if Ui.strong() else Ui.col("focus"), 3, 0.0, to)


func _draw_stamp(to: RID, rect: Rect2) -> void:
	if lift > 0.0:
		perforated(to, rect.grow(0.8), Color(0.02, 0.05, 0.07, 0.22))
		perforated(to, Rect2(rect.position + Vector2(0.8, 2.2), rect.size), Color(0.02, 0.05, 0.07, 0.3))
	perforated(to, rect, fill)
	if not Ui.strong():
		grain(to, rect.grow(-4.0), 0.5)


# Shapes other scripts reuse

static func grain(to: RID, rect: Rect2, strength: float) -> void:
	if _grain == null:
		_grain = load(GRAIN)
	RenderingServer.canvas_item_add_set_transform(to, Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO))
	RenderingServer.canvas_item_add_texture_rect(to, Rect2(rect.position * 2.0, rect.size * 2.0), _grain.get_rid(), true, Color(1, 1, 1, strength))
	RenderingServer.canvas_item_add_set_transform(to, Transform2D.IDENTITY)


static func quad(to: RID, a: Vector2, b: Vector2, c: Vector2, d: Vector2, near: Color, far: Color) -> void:
	## Four corners in order. The first two take one colour and the last two the other.
	RenderingServer.canvas_item_add_triangle_array(to, PackedInt32Array([0, 1, 2, 0, 2, 3]), PackedVector2Array([a, b, c, d]), PackedColorArray([near, near, far, far]))


func _age(to: RID, r: Rect2) -> void:
	## Paper darkens towards its edges.
	var t: Color = Color(Ui.col("paper_edge"), shaded)
	var none: Color = Color(t, 0.0)
	var w: float = minf(34.0, minf(r.size.x, r.size.y) * 0.3)
	var a: Vector2 = r.position
	var c: Vector2 = r.end
	quad(to, a, Vector2(c.x, a.y), Vector2(c.x, a.y + w), Vector2(a.x, a.y + w), t, none)
	quad(to, Vector2(a.x, c.y), c, Vector2(c.x, c.y - w), Vector2(a.x, c.y - w), t, none)
	quad(to, a, Vector2(a.x, c.y), Vector2(a.x + w, c.y), Vector2(a.x + w, a.y), t, none)
	quad(to, Vector2(c.x, a.y), c, Vector2(c.x - w, c.y), Vector2(c.x - w, a.y), t, none)


func _airmail(to: RID, r: Rect2) -> void:
	## The slanted band along the top of an airmail letter.
	var step: float = 15.0
	var n: int = maxi(1, roundi((r.size.x - 8.0) / step))
	step = (r.size.x - 8.0) / n
	for i: int in n:
		var x: float = r.position.x + 4.0 + i * step
		var tone: Color = Ui.col("plate") if i % 2 == 0 else Ui.col("stripe")
		quad(to, Vector2(x + 4, r.position.y + 1), Vector2(x + step - 1, r.position.y + 1), Vector2(x + step - 5, r.end.y), Vector2(x, r.end.y), Color(tone, 0.85), Color(tone, 0.85))


static func frame(to: RID, r: Rect2, tone: Color, notch: float = 6.0) -> void:
	## A hairline frame with small hollow corners.
	var pts: PackedVector2Array = PackedVector2Array()
	for corner: int in 4:
		var at: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][corner]
		var from: float = [PI / 2, PI, PI * 1.5, 0.0][corner]
		for i: int in 5:
			pts.append(at + Vector2.from_angle(from - PI / 2 * i / 4.0) * notch)
	pts.append(pts[0])
	RenderingServer.canvas_item_add_polyline(to, pts, PackedColorArray([tone]), 1.0, true)


static func perforated(to: RID, r: Rect2, tone: Color, pitch: float = 8.0, bite: float = 2.6) -> void:
	## A rectangle with half-round holes along every edge, like a stamp torn from its sheet.
	var pts: PackedVector2Array = PackedVector2Array()
	var idx: PackedInt32Array = PackedInt32Array()
	var line: PackedVector2Array = PackedVector2Array()
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for side: int in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var along: Vector2 = (b - a).normalized()
		var inward: Vector2 = Vector2(-along.y, along.x)
		var length: float = a.distance_to(b)
		var n: int = maxi(2, roundi(length / pitch))
		var step: float = length / n
		var marks: Array[Vector2] = []
		for k: int in n + 1:
			for j: int in 7:
				var ang: float = PI - PI * j / 6.0
				marks.append(Vector2(k * step + cos(ang) * bite, sin(ang) * bite))
		for m: Vector2 in marks:
			# The hole at each corner belongs to the side that ends there.
			if m.x < bite - 0.01 or m.x > length + 0.01:
				continue
			var s: float = clampf(m.x, bite, length - bite)
			line.append(a + along * m.x + inward * m.y)
			pts.append(line[-1])
			pts.append(a + along * s + inward * bite)
			if pts.size() >= 4 and pts.size() % 2 == 0:
				var i: int = pts.size() - 4
				idx.append_array([i, i + 2, i + 1, i + 1, i + 2, i + 3])
	RenderingServer.canvas_item_add_rect(to, r.grow(-bite), tone)
	var tones: PackedColorArray = PackedColorArray()
	tones.resize(pts.size())
	tones.fill(tone)
	RenderingServer.canvas_item_add_triangle_array(to, idx, pts, tones)
	line.append(line[0])
	if tone.a > 0.9:
		RenderingServer.canvas_item_add_polyline(to, line, PackedColorArray([tone]), 0.8, true)
