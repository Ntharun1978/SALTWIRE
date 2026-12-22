extends Control
## Speaker, a short line, advance, log and skip, plus choices.

const LETTERS_PER_S: float = 55.0

var _who: Label
var _line: Label
var _corner: HBoxContainer
var _choices: HBoxContainer
var _strip: PanelContainer
var _face: MarginContainer
var _next_button: Button
var _speaker: String = ""
var _shown: float = 0.0
var _options: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	Events.line_shown.connect(_on_line)
	Events.choice_requested.connect(_on_choice)
	get_viewport().size_changed.connect(_build)
	Events.settings_changed.connect(func(_k: String) -> void: _build())
	visibility_changed.connect(func() -> void:
		if visible:
			Motion.enter(_strip, 0, Vector2(0, 26)))


func _build() -> void:
	## The words stay in the lowest third, because the camera frames a face above them.
	## Log and Skip wait in the corner where Chart and Pause are during play.
	var said: String = _line.text if _line != null else ""
	for c: Node in get_children():
		c.queue_free()
	var s: Rect2 = App.safe_rect()
	_corner = Ui.row(8)
	_corner.add_child(Ui.icon_button("log", func() -> void: App.push_screen("log"), "glass"))
	_corner.add_child(Ui.icon_button("skip", Dialogue.skip, "glass"))
	add_child(_corner)
	_corner.position = Vector2(s.end.x - 106, 8)
	var words: VBoxContainer = Ui.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	_who = Ui._label(_speaker, Ui.capitals(800), 15, Ui.region_ink("H"), false)
	_line = Ui._label(said, Ui.serif(500), 19, Ui.pen(), true)
	_line.custom_minimum_size.y = Ui.serif(500).get_height(Ui.px(19)) * 2.0
	words.add_child(_who)
	words.add_child(_line)
	_choices = Ui.row(10)
	_choices.visible = false
	words.add_child(_choices)
	_next_button = Ui.icon_button("next", _next, "main")
	_next_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for b: Button in [_corner.get_child(0), _corner.get_child(1), _next_button]:
		b.focus_mode = Control.FOCUS_NONE
	var h: HBoxContainer = Ui.row(14)
	_face = Ui.pad(Ui.gap(0), 0)
	_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_face)
	h.add_child(Ui.grow(words))
	h.add_child(_next_button)
	_strip = PanelContainer.new()
	var box: InkBox = InkBox.sheet(12)
	box.content_margin_left = 16.0
	box.content_margin_right = 16.0
	box.content_margin_top = 13.0
	box.content_margin_bottom = 8.0
	_strip.add_theme_stylebox_override("panel", box)
	_strip.add_child(h)
	# A tap on the paper turns the page, like a tap anywhere else.
	_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_strip)
	var wide: float = minf(s.size.x, 700.0 * lerpf(1.0, float(Settings.get_value("text_size")), 0.5))
	_strip.anchor_left = 0.5
	_strip.anchor_right = 0.5
	_strip.anchor_top = 1.0
	_strip.anchor_bottom = 1.0
	_strip.offset_left = -wide / 2.0
	_strip.offset_right = wide / 2.0
	_strip.offset_top = -8
	_strip.offset_bottom = -8
	_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_set_face()
	# A question stays open when the window or the text size changes.
	if Dialogue.waiting_for_choice and not _options.is_empty():
		_on_choice("", _options)


func top_edge() -> float:
	return _strip.position.y


func _set_face() -> void:
	for c: Node in _face.get_children():
		c.queue_free()
	_who.visible = _speaker != ""
	_face.visible = _speaker != "" and App.safe_rect().size.x / float(Settings.get_value("text_size")) > 420.0
	if _speaker != "":
		_face.add_child(Portrait.make(_speaker, 76))


func _on_line(who: String, text: String) -> void:
	if Dialogue.is_bark(Dialogue.current):
		return
	_choices.visible = false
	_corner.visible = true
	_next_button.visible = true
	_line.visible = true
	var next: String = "" if who == "Caption" else who
	if next != _speaker:
		_speaker = next
		_set_face()
		Motion.enter(_face, 0, Vector2(-10, 0))
	_who.text = _speaker
	_who.visible = _speaker != ""
	_line.add_theme_font_override("font", Ui.serif(500) if next != "" else Ui.italic(500))
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if next != "" else HORIZONTAL_ALIGNMENT_CENTER
	_line.text = text
	_line.visible_ratio = 1.0 if Ui.calm() else 0.0
	_shown = 0.0


func _on_choice(_id: String, options: Array) -> void:
	_options = options
	for c: Node in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()
	_choices.visible = true
	_corner.visible = false
	_next_button.visible = false
	_line.visible = false
	_who.visible = true
	_who.text = Data.text("choose")
	for i: int in options.size():
		var b: Button = Ui.button(options[i], Dialogue.choose.bind(i), 17)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 60
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_choices.add_child(b)
		if i == 0 and App.router.mode != "touch":
			b.grab_focus.call_deferred()
	Motion.stagger(_choices, 1)


func _next() -> void:
	if _line.visible_ratio < 1.0 and _line.visible:
		_line.visible_ratio = 1.0
	else:
		Dialogue.advance()


func _process(delta: float) -> void:
	if is_visible_in_tree() and _line.visible_ratio < 1.0:
		_shown += delta * LETTERS_PER_S
		_line.visible_ratio = clampf(_shown / maxf(_line.text.length(), 1.0), 0.0, 1.0)


func _draw() -> void:
	## A shadow at the foot of the picture sets the strip apart from the world.
	var tone: Color = Color(Ui.col("night"), 0.7)
	InkBox.quad(get_canvas_item(), Vector2(0, size.y), size, Vector2(size.x, size.y * 0.58), Vector2(0, size.y * 0.58), tone, Color(tone, 0.0))


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or Dialogue.waiting_for_choice:
		return
	if event.is_action_pressed("step") or event.is_action_pressed("strike"):
		get_viewport().set_input_as_handled()
		_next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not Dialogue.waiting_for_choice:
		_next()
