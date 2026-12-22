class_name Shade
extends Control
## Darkens what is behind a menu, a little more towards the edges.

var depth: float = 0.55


static func make(how_dark: float) -> Shade:
	var s: Shade = Shade.new()
	s.depth = how_dark
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return s


func _draw() -> void:
	var mid: Vector2 = size / 2.0
	var tone: Color = Ui.col("night")
	var a: Color = Color(tone, minf(depth * 0.85, 1.0))
	var b: Color = Color(tone, minf(depth * 1.22, 0.96))
	var pts: PackedVector2Array = PackedVector2Array([mid])
	var tones: PackedColorArray = PackedColorArray([a])
	var idx: PackedInt32Array = PackedInt32Array()
	for i: int in 33:
		pts.append(mid + Vector2.from_angle(i / 32.0 * TAU) * size.length() * 0.52)
		tones.append(b)
		if i > 0:
			idx.append_array([0, i, i + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, tones)
