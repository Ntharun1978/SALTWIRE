class_name ThreadSlider
extends HSlider
## A brass bead on a thread.

var held: bool = false


static func make(low: float, high: float, by: float, now: float) -> ThreadSlider:
	var s: ThreadSlider = ThreadSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = by
	s.value = now
	s.custom_minimum_size = Vector2(150, 48)
	s.scrollable = false
	for id: String in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
		s.add_theme_stylebox_override(id, StyleBoxEmpty.new())
	var none: ImageTexture = ImageTexture.create_from_image(Image.create_empty(26, 26, false, Image.FORMAT_RGBA8))
	for id: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(id, none)
	s.drag_started.connect(func() -> void: s.held = true)
	s.drag_ended.connect(func(_c: bool) -> void: s.held = false)
	return s


func _draw() -> void:
	var y: float = size.y / 2.0
	var x: float = 13.0 + (size.x - 26.0) * inverse_lerp(min_value, max_value, value)
	var dim: Color = Color.BLACK if Ui.strong() else Ui.col("rule")
	draw_line(Vector2(13, y), Vector2(size.x - 13, y), Color(dim, 0.75), 2.0, true)
	for i: int in 5:
		var t: float = lerpf(13, size.x - 13, i / 4.0)
		draw_line(Vector2(t, y + 6), Vector2(t, y + 10), Color(dim, 0.75), 1.2, true)
	draw_line(Vector2(13, y), Vector2(x, y), Ui.pen() if Ui.strong() else Ui.col("plate"), 4.0, true)
	if has_focus():
		draw_arc(Vector2(x, y), 16.5, 0, TAU, 32, Ui.col("night"), 4.0, true)
		draw_arc(Vector2(x, y), 16.0, 0, TAU, 32, Ui.col("focus"), 2.4, true)
	draw_circle(Vector2(x, y + 1.5), 12.0, Color(0.02, 0.05, 0.07, 0.28), true, -1.0, true)
	draw_circle(Vector2(x, y), 11.5, Ui.pen() if Ui.strong() else Ui.col("brass_dark"), true, -1.0, true)
	draw_circle(Vector2(x, y), 10.0, Color.WHITE if Ui.strong() else Ui.col("brass"), true, -1.0, true)
	draw_circle(Vector2(x - 2.2, y - 2.6), 5.4, Color(Ui.col("brass_light"), 0.75), true, -1.0, true)
	draw_circle(Vector2(x, y), 2.4, Ui.col("pen"), true, -1.0, true)
