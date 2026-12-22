extends Control
## Captions, short notes and spoken barks. They stack upwards from the bottom, clear of both thumbs.

const KEEP_S: float = 2.6

## The lowest line the stack may use. The HUD moves it for the speech strip and the weapon button.
var floor_y: float = 0.0
var top_y: float = 9999.0
## In a fight the stack stays between the stick and the weapon button, below Iri. x is the left edge and y the right, or zero for the middle.
var slot: Vector2 = Vector2.ZERO
var _notes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor_y = size.y - 14.0
	Events.caption.connect(func(t: String) -> void:
		if Settings.get_value("captions"):
			_put(t.trim_prefix("[").trim_suffix("]"), 1.6, "caption"))
	Events.toast.connect(func(t: String) -> void:
		# A finished letter gets a banner of its own.
		if not t.begins_with(Data.text("quest_done").split("%s")[0]):
			_put(t, KEEP_S + t.length() * 0.03, "note"))
	Events.line_shown.connect(func(who: String, t: String) -> void:
		if Dialogue.is_bark(Dialogue.current) and Settings.get_value("subtitles"):
			_put(t, 2.0 + t.length() * 0.045, "bark", who))


func add(text: String, keep: float) -> void:
	_put(text, keep, "note")


func clear() -> void:
	for n: Dictionary in _notes:
		n["box"].queue_free()
	_notes.clear()


func _put(text: String, keep: float, kind: String, who: String = "") -> void:
	for n: Dictionary in _notes:
		if n["text"] == text:
			n["left"] = keep
			return
	var box: PanelContainer = _strip(text, kind, who)
	add_child(box)
	_notes.append({"text": text, "left": keep, "box": box})
	while _notes.size() > (2 if slot != Vector2.ZERO else 4):
		_notes.pop_front()["box"].queue_free()
	_stack()
	Motion.enter(box, 0, Vector2(0, 10))


func _strip(text: String, kind: String, who: String) -> PanelContainer:
	var h: HBoxContainer = Ui.row(8)
	var p: PanelContainer = PanelContainer.new()
	var paper: bool = kind == "note"
	var ink: Color = Ui.pen() if paper else Ui.ink()
	if kind == "bark":
		# There is no room for a face in a fight. The name says who speaks.
		if slot == Vector2.ZERO:
			h.add_child(Portrait.make(who, 40))
		var words: VBoxContainer = Ui.column(-2)
		words.add_child(Ui.light(Ui._label(who, Ui.capitals(), 13 if slot == Vector2.ZERO else 11.5, ink, false), Ui.ink() if Ui.strong() else Ui.col("speaker")))
		words.add_child(_words(text, Ui.serif(500), 16 if slot == Vector2.ZERO else 14.5, ink, 54.0 if slot == Vector2.ZERO else 2.0))
		h.add_child(words)
	else:
		h.add_child(Ui.glyph("caption" if kind == "caption" else "letters", 18, ink))
		h.add_child(_words(text, Ui.italic(600) if kind == "caption" else Ui.font(true), 14.5, ink))
	var box: InkBox = InkBox.card(8) if paper else InkBox.plate(8, 6)
	box.content_margin_left = 12.0
	box.content_margin_right = 14.0
	box.content_margin_top = 5.0
	box.content_margin_bottom = 6.0
	p.add_theme_stylebox_override("panel", box)
	p.add_child(h)
	_quiet(p)
	return p


func _quiet(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: Node in c.get_children():
		if k is Control:
			_quiet(k)


func _words(text: String, f: Font, base: float, ink: Color, beside: float = 54.0) -> Label:
	## As wide as the words, up to the space between the thumbs. Longer notes wrap.
	var l: Label = Ui._label(text, f, base, ink, false)
	var room: float = (minf(App.safe_rect().size.x * 0.44, 440.0) if slot == Vector2.ZERO else slot.y - slot.x - 26.0) - beside
	if f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.px(base)).x > room:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = room
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _process(delta: float) -> void:
	if _notes.is_empty():
		top_y = 9999.0
		return
	for n: Dictionary in _notes.duplicate():
		n["left"] -= delta
		if n["left"] < 0.3:
			n["box"].modulate.a = clampf(n["left"] / 0.3, 0.0, 1.0)
		if n["left"] <= 0.0:
			n["box"].queue_free()
			_notes.erase(n)
	_stack()


func _stack() -> void:
	var y: float = floor_y
	var mid: float = size.x / 2.0 if slot == Vector2.ZERO else (slot.x + slot.y) / 2.0
	top_y = 9999.0
	for i: int in range(_notes.size() - 1, -1, -1):
		var box: PanelContainer = _notes[i]["box"]
		box.size = box.get_combined_minimum_size()
		y -= box.size.y
		top_y = y
		box.position = Vector2(roundf(mid - box.size.x / 2.0), y)
		y -= 6.0
