extends CanvasLayer
## The cable ride: Tuck folds around the screen, or a short fade.

var _rect: ColorRect
var _mark: Label
var _seal: Control
var _words: String = "travelling"
## How much of the voyage is built, or below zero when there is nothing to wait for.
var _share: float = -1.0


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://scripts/ui/envelope.gdshader")
	m.set_shader_parameter("grain", load(InkBox.GRAIN))
	_rect.material = m
	add_child(_rect)
	_seal = Control.new()
	_seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_seal.draw.connect(_draw_seal)
	add_child(_seal)
	_mark = Ui.label("", 16, true, false)
	_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_mark)


func show_progress(share: float) -> void:
	_share = share
	_seal.queue_redraw()


func run(on: bool, words: String = "travelling") -> void:
	visible = true
	if on:
		_words = words
		_share = 0.0 if words == "unfolding" else -1.0
	var quick: bool = Settings.get_value("short_fade_travel") or Settings.get_value("reduced_motion")
	var length: float = 0.25 if quick else float(Data.tune("post", "cable_s")) / 2.0
	_rect.material.set_shader_parameter("plain", quick)
	_rect.material.set_shader_parameter("dp", _rect.get_viewport_rect().size)
	_mark.text = Data.text(_words) if on and quick else ""
	_mark.add_theme_font_override("font", Ui.italic(600))
	_mark.add_theme_font_size_override("font_size", Ui.px(24))
	Ui.light(_mark)
	_seal.visible = not quick
	_seal.queue_redraw()
	_seal.offset_transform_enabled = true
	_seal.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var t: Tween = create_tween()
	t.tween_method(_step, 0.0 if on else 1.0, 1.0 if on else 0.0, length)
	await t.finished
	if not on:
		visible = false


func _step(v: float) -> void:
	_rect.material.set_shader_parameter("closed", v)
	# The seal comes down as the last flap shuts, and lifts before it opens.
	var press: float = smoothstep(0.80, 0.97, v)
	_seal.modulate.a = press
	_seal.offset_transform_scale = Vector2.ONE * lerpf(1.6, 1.0, press)


func _draw_seal() -> void:
	## A brass seal with the swallow of the Quay, and the words under it.
	var c: Vector2 = _seal.size / 2.0
	var r: float = clampf(_seal.size.y * 0.13, 40.0, 70.0)
	var edge: PackedVector2Array = PackedVector2Array()
	for i: int in 73:
		var a: float = i / 72.0 * TAU
		edge.append(c + Vector2.from_angle(a) * r * (1.0 + 0.035 * sin(a * 7.0) + 0.02 * sin(a * 11.0 + 1.0)))
	_seal.draw_colored_polygon(Transform2D(0.0, Vector2(0, 5)) * edge.slice(0, 72), Color(0.02, 0.05, 0.07, 0.35))
	_seal.draw_colored_polygon(edge.slice(0, 72), Ui.col("brass"))
	_seal.draw_polyline(edge, Ui.col("brass_light"), 2.0, true)
	_seal.draw_circle(c, r * 0.76, Ui.col("brass_dark"), true, -1.0, true)
	_seal.draw_circle(c + Vector2(0, 1.5), r * 0.73, Ui.col("brass").lightened(0.06), true, -1.0, true)
	var bird: Rect2 = Rect2(c - Vector2.ONE * r * 0.48, Vector2.ONE * r * 0.96)
	_seal.draw_texture_rect(Ui.icon("travel"), Rect2(bird.position + Vector2(0, -1.5), bird.size), false, Ui.col("brass_dark"))
	_seal.draw_texture_rect(Ui.icon("travel"), bird, false, Ui.col("brass_light"))
	_seal.draw_string(Ui.italic(600), Vector2(0, c.y + r + Ui.px(30)), Data.text(_words), HORIZONTAL_ALIGNMENT_CENTER, _seal.size.x, Ui.px(22), Ui.col("pen"))
	if _share >= 0.0:
		# A thread drawn from left to right, with the needle at its end.
		var a: Vector2 = Vector2(c.x - 110.0, c.y + r + Ui.px(52))
		var tip: Vector2 = a + Vector2(220.0 * _share, 0)
		_seal.draw_line(a, a + Vector2(220, 0), Color(Ui.col("pen"), 0.22), 2.0, true)
		_seal.draw_line(a, tip, Ui.col("brass_dark"), 3.0, true)
		_seal.draw_circle(tip, 4.5, Ui.col("brass_dark"), true, -1.0, true)
