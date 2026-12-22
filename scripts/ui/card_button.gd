class_name CardButton
extends Button
## A button whose face is any arrangement of controls. It grows to fit them.

var _face: MarginContainer


static func make(content: Control, action: Callable, pad: float = 12.0, kind: String = "paper") -> CardButton:
	var b: CardButton = CardButton.new()
	Ui.dress(b, kind)
	b._face = Ui.pad(content, pad)
	b.add_child(b._face)
	b._face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b._ignore(content)
	b._face.minimum_size_changed.connect(b._fit)
	b.resized.connect(b._fit)
	b.pressed.connect(func() -> void:
		Audio.play("ui_tap")
		action.call())
	Motion.press(b)
	return b


func _ready() -> void:
	_fit()


func _fit() -> void:
	var need: Vector2 = _face.get_combined_minimum_size()
	custom_minimum_size = Vector2(maxf(48, need.x), maxf(48, need.y))


func _ignore(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: Node in c.get_children():
		if k is Control:
			_ignore(k)
