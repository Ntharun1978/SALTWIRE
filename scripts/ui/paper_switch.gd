class_name PaperSwitch
extends Button
## An on and off switch with the word beside it, so the state never depends on colour.

var _slide: float = 0.0
var _word: String = ""


static func make(on: bool, changed: Callable) -> PaperSwitch:
	var b: PaperSwitch = PaperSwitch.new()
	b.toggle_mode = true
	b.button_pressed = on
	b._slide = 1.0 if on else 0.0
	b._word = Data.text("on") if on else Data.text("off")
	b.custom_minimum_size = Vector2(62 + Ui.px(34), 48)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", InkBox.focus())
	b.toggled.connect(func(now: bool) -> void:
		Audio.play("ui_tap")
		b._word = Data.text("on") if now else Data.text("off")
		b._run(1.0 if now else 0.0)
		changed.call(now))
	return b


func _run(to: float) -> void:
	if Ui.calm():
		_slide = to
		queue_redraw()
		return
	create_tween().tween_method(func(v: float) -> void:
		_slide = v
		queue_redraw(), _slide, to, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var r: Rect2 = Rect2(size.x - 54, size.y / 2.0 - 13, 50, 26)
	var on: Color = Color.BLACK if Ui.strong() else Ui.col("plate")
	var off: Color = Color.WHITE if Ui.strong() else Ui.col("paper_edge")
	draw_style_box(Ui.box(off.lerp(on, _slide), 13, 0, Color(Ui.pen(), 0.55), 1), r)
	var c: Vector2 = Vector2(lerpf(r.position.x + 13, r.end.x - 13, _slide), size.y / 2.0)
	draw_circle(c + Vector2(0, 1.2), 10.5, Color(0.02, 0.05, 0.07, 0.3), true, -1.0, true)
	draw_circle(c, 10.0, Color.WHITE if Ui.strong() and _slide > 0.5 else Color.BLACK if Ui.strong() else Ui.col("card"), true, -1.0, true)
	draw_arc(c, 6.4, 0, TAU, 24, Color(Ui.col("brass_dark"), 0.7), 1.2, true)
	var px: int = Ui.px(15)
	draw_string(Ui.font(true), Vector2(0, size.y / 2.0 + px * 0.34), _word, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 62, px, Ui.pen())
