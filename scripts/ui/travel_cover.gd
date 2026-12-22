extends CanvasLayer
## The cable ride: Tuck folds around the screen, or a short fade.

var _rect: ColorRect
var _mark: Label


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://scripts/ui/envelope.gdshader")
	_rect.material = m
	add_child(_rect)
	_mark = Ui.label("", 16, true, false)
	_mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_mark)


func run(on: bool) -> void:
	visible = true
	var quick: bool = Settings.get_value("short_fade_travel") or Settings.get_value("reduced_motion")
	var length: float = 0.25 if quick else float(Data.tune("post", "cable_s")) / 2.0
	_rect.material.set_shader_parameter("plain", quick)
	_mark.text = Data.text("travelling") if on else ""
	var t: Tween = create_tween()
	t.tween_method(func(v: float) -> void: _rect.material.set_shader_parameter("closed", v),
		0.0 if on else 1.0, 1.0 if on else 0.0, length)
	await t.finished
	if not on:
		visible = false
