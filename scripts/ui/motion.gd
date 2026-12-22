class_name Motion
## Small interface movements. They move only the picture, never the layout or the touch area,
## and they stay still when Reduced motion is on.

const QUICK: float = 0.11
const EASE: float = 0.26


static func press(b: BaseButton) -> void:
	b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	b.button_down.connect(func() -> void: _scale(b, 0.955, QUICK * 0.6, Tween.TRANS_QUAD))
	b.button_up.connect(func() -> void: _scale(b, 1.0, QUICK * 2.2, Tween.TRANS_BACK))


static func _scale(c: Control, to: float, seconds: float, curve: Tween.TransitionType) -> void:
	if Ui.calm() or not c.is_inside_tree():
		return
	c.offset_transform_enabled = true
	_tween(c).tween_property(c, "offset_transform_scale", Vector2.ONE * to, seconds).set_trans(curve).set_ease(Tween.EASE_OUT)


static func enter(c: Control, order: int = 0, from: Vector2 = Vector2(0, 12)) -> void:
	## Fades and slides a control into its place. Later entries wait a little longer.
	if Ui.calm() or DisplayServer.get_name() == "headless":
		return
	c.offset_transform_enabled = true
	c.offset_transform_position = from
	c.modulate.a = 0.0
	var wait: float = order * 0.035
	var t: Tween = _tween(c).set_parallel(true)
	t.tween_property(c, "modulate:a", 1.0, EASE).set_delay(wait)
	t.tween_property(c, "offset_transform_position", Vector2.ZERO, EASE * 1.3).set_delay(wait).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func stagger(box: Node, start: int = 1, from: Vector2 = Vector2(0, 10)) -> void:
	for c: Node in box.get_children():
		if c is Control and c.visible:
			enter(c, mini(start, 12), from)
			start += 1


static func thump(c: Control, wait: float = 0.0) -> void:
	## A stamp coming down: large and faint, then hard onto the paper.
	if Ui.calm() or DisplayServer.get_name() == "headless":
		return
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	c.offset_transform_scale = Vector2.ONE * 1.7
	c.modulate.a = 0.0
	var t: Tween = _tween(c).set_parallel(true)
	t.tween_property(c, "modulate:a", 1.0, 0.12).set_delay(wait)
	t.tween_property(c, "offset_transform_scale", Vector2.ONE, 0.16).set_delay(wait).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


static func count(l: Label, to: int, form: String) -> void:
	## Ticks a number up from zero.
	if Ui.calm() or DisplayServer.get_name() == "headless" or to <= 0:
		l.text = form % to
		return
	l.text = form % 0
	_tween(l).tween_method(func(v: float) -> void: l.text = form % roundi(v), 0.0, float(to), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func _tween(c: Control) -> Tween:
	var t: Tween = c.create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	return t
