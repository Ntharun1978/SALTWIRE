class_name PatternView
extends Control
## An attack pattern as knots on a thread. The gap between knots is time, the size of a knot is damage,
## and an open ring round it means the swing hits everything near.

const SECONDS: float = 1.9

var _hits: Array = []


static func make(weapon: Dictionary) -> PatternView:
	var p: PatternView = PatternView.new()
	p._hits = weapon["chain"]
	p.custom_minimum_size = Vector2(110, 34)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _draw() -> void:
	var y: float = size.y / 2.0
	var ink: Color = Color.BLACK if Ui.strong() else Ui.col("plate")
	draw_line(Vector2(2, y), Vector2(size.x - 4, y), Color(Color.BLACK if Ui.strong() else Ui.col("rule"), 0.8), 1.4, true)
	draw_line(Vector2(2, y - 5), Vector2(2, y + 5), ink, 1.6, true)
	var t: float = 0.0
	for h: Dictionary in _hits:
		t += float(h["at_s"])
		var at: Vector2 = Vector2(2 + (size.x - 20) * t / SECONDS, y)
		var r: float = 2.0 + sqrt(float(h["damage"])) * 1.45
		draw_circle(at, r, ink, true, -1.0, true)
		draw_circle(at - Vector2(r, r) * 0.28, r * 0.34, Color(Ui.col("card"), 0.45), true, -1.0, true)
		if h.get("all", false):
			draw_arc(at, r + 3.5, 0, TAU, 28, ink, 1.2, true)
