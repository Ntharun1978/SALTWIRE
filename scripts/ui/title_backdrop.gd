extends Control
## A painted harbour horizon behind the title, drawn with gradients and simple shapes.

var _t: float = 0.0


func _process(delta: float) -> void:
	if not Settings.get_value("reduced_motion"):
		_t += delta
		queue_redraw()


func _draw() -> void:
	if size.x < 8.0:
		return
	var c: Dictionary = Data.file("colours_r1")["title"]
	var w: float = size.x
	var h: float = size.y
	var sea: float = h * 0.62
	_band(0, sea, Color(c["sky_top"]), Color(c["sky_low"]))
	for i: int in 9:
		var x: float = fposmod(i * 197.0 + _t * (2.0 + i % 3), w + 300.0) - 150.0
		var y: float = h * (0.16 + 0.05 * (i % 4))
		for k: int in 5:
			draw_circle(Vector2(x + k * 26 - 50, y - 12 * sin(k * 0.8)), 24.0 - absf(k - 2) * 4.0, Color(1, 0.98, 0.93, 0.5))
	_band(sea, h, Color(c["sea_top"]), Color(c["sea_low"]))
	_island(w * 0.62, sea, w * 0.16, h * 0.10, Color(c["far"]))
	_island(w * 0.93, sea, w * 0.13, h * 0.13, Color(c["far"]))
	var tree: Vector2 = Vector2(w * 0.78, sea + 2)
	_island(tree.x, sea + 2, w * 0.17, h * 0.12, Color(c["near"]))
	draw_rect(Rect2(tree + Vector2(-9, -h * 0.40), Vector2(18, h * 0.34)), Color(c["bark"]))
	for i: int in 11:
		var a: float = lerpf(-1.35, 1.35, i / 10.0)
		var top: Vector2 = tree + Vector2(0, -h * 0.38)
		var mid: Vector2 = top + Vector2(sin(a) * w * 0.07, -h * 0.07 * cos(a) - 8)
		draw_polyline(PackedVector2Array([top, mid, mid + Vector2(sin(a) * w * 0.05, h * 0.05 * absf(a) - 4.0)]), Color(c["bark"]), 6.0 - absf(a) * 2.0, true)
	for i: int in 46:
		var rx: float = tree.x + sin(i * 12.9) * w * 0.13
		var ry: float = sea - fposmod(_t * 38.0 + i * 37.0, h * 0.5)
		draw_line(Vector2(rx, ry), Vector2(rx, ry - 9), Color(0.86, 0.96, 0.93, 0.5), 1.5)
	for i: int in 16:
		var y2: float = lerpf(sea + 8, h, pow(i / 16.0, 1.4))
		var x2: float = fposmod(i * 141.0 + sin(_t * 0.4 + i) * 20.0, w)
		draw_line(Vector2(x2, y2), Vector2(x2 + 40 + i * 5, y2), Color(1, 1, 1, 0.16), 2.0)
	var b: Vector2 = Vector2(w * 0.60, sea + h * 0.16 + sin(_t) * 2.0)
	draw_colored_polygon(PackedVector2Array([b + Vector2(-34, 0), b + Vector2(34, 0), b + Vector2(22, 13), b + Vector2(-24, 13)]), Color(c["bark"]))
	draw_colored_polygon(PackedVector2Array([b + Vector2(2, -52), b + Vector2(28, -14), b + Vector2(2, -8)]), Color(c["sail"]))
	draw_colored_polygon(PackedVector2Array([b + Vector2(-2, -46), b + Vector2(-20, -10), b + Vector2(-2, -8)]), Color(c["sail"]).darkened(0.08))


func _band(top: float, low: float, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, low), Vector2(0, low)]), PackedColorArray([a, a, b, b]))


func _island(x: float, y: float, w: float, h: float, tone: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([Vector2(x - w, y)])
	for i: int in 13:
		var t: float = i / 12.0
		pts.append(Vector2(lerpf(x - w, x + w, t), y - h * sin(t * PI) * (0.7 + 0.3 * sin(i * 2.3)) - 1.0))
	pts.append(Vector2(x + w, y))
	draw_colored_polygon(pts, tone)
