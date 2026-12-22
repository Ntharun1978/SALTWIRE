class_name ThreadRule
extends Control
## A divider made of thread: a line with one loop, pulled by a needle.

var tone: Color = Color.TRANSPARENT
var loop_at: float = 0.5


static func make(at: float = 0.5, colour: Variant = null) -> ThreadRule:
	var r: ThreadRule = ThreadRule.new()
	r.loop_at = at
	r.tone = (Color.BLACK if Ui.strong() else Ui.col("rule")) if colour == null else colour
	r.custom_minimum_size = Vector2(40, 12)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _draw() -> void:
	thread(self, Vector2(2, size.y * 0.6), Vector2(size.x - 4, size.y * 0.6), tone, loop_at)


static func thread(on: CanvasItem, a: Vector2, b: Vector2, colour: Color, at: float = 0.5, width: float = 1.4) -> void:
	var w: float = b.x - a.x
	var pts: PackedVector2Array = PackedVector2Array([a])
	var c: Vector2 = Vector2(a.x + w * at, a.y)
	for i: int in range(1, 8):
		pts.append(Vector2(lerpf(a.x, c.x - 7, i / 8.0), a.y + sin(i / 8.0 * PI) * 1.6))
	# The loop: the line runs through, turns over itself and carries on.
	for i: int in 21:
		var t: float = i / 20.0
		pts.append(c + Vector2(lerpf(-7, 7, t) + sin(t * TAU) * 6.5, -(1.0 - cos(t * TAU)) * 3.6))
	for i: int in range(1, 8):
		pts.append(Vector2(lerpf(c.x + 7, b.x - 13, i / 7.0), a.y - sin(i / 7.0 * PI) * 1.6))
	on.draw_polyline(pts, colour, width, true)
	on.draw_colored_polygon(PackedVector2Array([Vector2(b.x - 14, b.y - 1.8), Vector2(b.x - 9, b.y - 2.2), Vector2(b.x, b.y), Vector2(b.x - 9, b.y + 2.2), Vector2(b.x - 14, b.y + 1.8)]), colour)
