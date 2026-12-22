extends Control
## Speaker, a short line, advance, log and skip, plus choices.

var _who: Label
var _line: Label
var _buttons: HBoxContainer
var _choices: HBoxContainer
var _shown: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	Events.line_shown.connect(_on_line)
	Events.choice_requested.connect(_on_choice)
	Events.settings_changed.connect(func(_k: String) -> void: _build())


func _build() -> void:
	for c: Node in get_children():
		c.queue_free()
	var v: VBoxContainer = Ui.column(4)
	_who = Ui.label("", 15, true, false)
	_who.add_theme_color_override("font_color", Ui.col("speaker"))
	_line = Ui.label("", 18)
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_buttons = Ui.row()
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	_buttons.add_child(Ui.button(Data.text("log"), func() -> void: App.push_screen("log"), 13))
	_buttons.add_child(Ui.button(Data.text("skip"), Dialogue.skip, 13))
	_buttons.add_child(Ui.button(Data.text("next"), _next, 13))
	for b: Button in _buttons.get_children():
		b.focus_mode = Control.FOCUS_NONE
	_choices = Ui.row()
	_choices.visible = false
	v.add_child(_who)
	v.add_child(_line)
	v.add_child(_choices)
	v.add_child(_buttons)
	var p: PanelContainer = Ui.panel(v)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	p.anchor_left = 0.18
	p.anchor_right = 0.82
	p.anchor_top = 1.0
	p.offset_left = 0
	p.offset_right = 0
	p.offset_top = -172
	p.offset_bottom = -10
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(p)


func _on_line(who: String, text: String) -> void:
	if Dialogue.is_bark(Dialogue.current):
		return
	_choices.visible = false
	_who.text = "" if who == "Caption" else who
	_line.text = text
	_line.visible_ratio = 1.0 if Settings.get_value("reduced_motion") else 0.0
	_shown = 0.0


func _on_choice(_id: String, options: Array) -> void:
	for c: Node in _choices.get_children():
		c.queue_free()
	_choices.visible = true
	_line.text = Data.text("choose")
	for i: int in options.size():
		var b: Button = Ui.button(options[i], Dialogue.choose.bind(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_choices.add_child(b)
		if i == 0 and App.router.mode != "touch":
			b.grab_focus.call_deferred()


func _next() -> void:
	if _line.visible_ratio < 1.0:
		_line.visible_ratio = 1.0
	else:
		Dialogue.advance()


func _process(delta: float) -> void:
	if is_visible_in_tree() and _line.visible_ratio < 1.0:
		_shown += delta * 55.0
		_line.visible_ratio = clampf(_shown / maxf(_line.text.length(), 1.0), 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or Dialogue.waiting_for_choice:
		return
	if event.is_action_pressed("step") or event.is_action_pressed("strike"):
		get_viewport().set_input_as_handled()
		_next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not Dialogue.waiting_for_choice:
		_next()
