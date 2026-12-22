extends GameScreen
## Words and black bars over a staged ending. The stage runs the show, this screen only prints it.
## args: stage, an EndingStage.

var _who: Label
var _line: Label
var _note: Label
var _black: ColorRect


func _init() -> void:
	pauses = false
	dim = 0.0


func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var full: Vector2 = get_viewport_rect().size
	var bar: float = full.y * 0.10
	for y: float in [0.0, full.y - bar]:
		var r: ColorRect = ColorRect.new()
		r.color = Ui.col("shade")
		place(r, Rect2(0, y, full.x, bar))
	var f: Rect2 = frame(0.0)
	var v: VBoxContainer = Ui.column(0)
	v.alignment = BoxContainer.ALIGNMENT_END
	_who = Ui.outline(Ui.label("", 15, true, false))
	_who.add_theme_color_override("font_color", Ui.col("speaker"))
	_line = Ui.outline(Ui.label("", 20))
	for l: Label in [_who, _line]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	place(v, Rect2(f.position.x + f.size.x * 0.12, full.y - bar - 96, f.size.x * 0.76, 90))
	_note = Ui.label("", 15)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note.add_theme_color_override("font_color", Ui.col("text"))
	place(_note, Rect2(f.position.x, full.y - bar, f.size.x, bar))
	_black = ColorRect.new()
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(_black, Rect2(Vector2.ZERO, full))
	var skip: Button = Ui.button(Data.text("fin_skip"), on_back, 14)
	skip.name = "Skip"
	add_child(skip)
	skip.position = Vector2(f.end.x - 92, 4)
	_show_now()


func on_back() -> void:
	## Skipping leads straight to the credits. The choice was saved long before.
	args["stage"].finish()


func _process(_delta: float) -> void:
	_show_now()


func _show_now() -> void:
	var s: EndingStage = args["stage"]
	if not is_instance_valid(s):
		return
	_who.text = s.speaker
	_line.text = s.text
	_note.text = s.caption
	_black.color = Color(0, 0, 0, s.black)
