extends Control
## Captions, short notes and spoken barks. They stack above the bottom edge, clear of both thumbs.

const KEEP_S: float = 2.6

var _notes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.caption.connect(func(t: String) -> void:
		if Settings.get_value("captions"):
			add(t, 1.6))
	Events.toast.connect(func(t: String) -> void: add(t, KEEP_S + t.length() * 0.03))
	Events.line_shown.connect(func(who: String, t: String) -> void:
		if Dialogue.is_bark(Dialogue.current) and Settings.get_value("subtitles"):
			add("%s: %s" % [who, t], 2.0 + t.length() * 0.045))


func add(text: String, keep: float) -> void:
	for n: Dictionary in _notes:
		if n["text"] == text:
			n["left"] = keep
			return
	_notes.append({"text": text, "left": keep})
	if _notes.size() > 4:
		_notes.pop_front()


func _process(delta: float) -> void:
	for n: Dictionary in _notes:
		n["left"] -= delta
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n["left"] > 0.0)
	queue_redraw()


func _draw() -> void:
	var y: float = size.y - 22.0
	var w: float = minf(size.x * 0.44, 420.0)
	for i: int in range(_notes.size() - 1, -1, -1):
		var n: Dictionary = _notes[i]
		var a: float = clampf(n["left"] * 3.0, 0.0, 1.0)
		var f: Font = Ui.font(true)
		var s: Vector2 = f.get_multiline_string_size(n["text"], HORIZONTAL_ALIGNMENT_CENTER, w, Ui.px(14))
		var r: Rect2 = Rect2(size.x / 2.0 - s.x / 2.0 - 10, y - s.y - 6, s.x + 20, s.y + 8)
		draw_style_box(Ui.box(Color(Ui.back(), 0.72 * a), 8, 0), r)
		draw_multiline_string(f, Vector2(size.x / 2.0 - w / 2.0, r.position.y + 4 + f.get_ascent(Ui.px(14))), n["text"], HORIZONTAL_ALIGNMENT_CENTER, w, Ui.px(14), -1, Color(Ui.ink(), a))
		y = r.position.y - 6
