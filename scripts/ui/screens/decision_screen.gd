extends GameScreen
## The decision at the desk: three ways to run the repaired network, each with its exact consequence.
## args may hold "chosen", a Callable that gets "A", "B" or "C". Without it the matching quest is completed here.

const VOLUNTEERS: Dictionary = {"S_A1": "Jaya", "S_B1": "Dev", "S_C1": "Nim", "S_D1": "Omi"}
const PICTURES: Dictionary = {"A": "skiff", "B": "bench", "C": "people"}

var _asking: String = ""


func build() -> void:
	dim = 0.66
	if _asking != "":
		_build_question()
		return
	var v: VBoxContainer = Ui.column(10)
	v.add_child(Ui.centre(Ui.note(Data.text("decide_intro"), 16)))
	var side: BoxContainer = Ui.column(10) if narrow(600.0) else Ui.row(12)
	for id: String in ["A", "B", "C"]:
		side.add_child(Ui.grow(_option(id)))
	v.add_child(side)
	var f: Rect2 = frame()
	centred(v, f.size.x, 0, header(Data.text("decide_title")))
	if not _shown:
		Motion.stagger(side, 1, Vector2(0, 26))


static func missing() -> Array[String]:
	## Names of the carriers who have not agreed yet.
	var out: Array[String] = []
	for id: String in VOLUNTEERS:
		if not QuestBook.is_done(id):
			out.append(VOLUNTEERS[id])
	return out


func _option(id: String) -> Control:
	var away: Array[String] = missing() if id == "C" else ([] as Array[String])
	var v: VBoxContainer = Ui.column(6)
	var top: HBoxContainer = Ui.row(8)
	top.add_child(Ui.glyph(PICTURES[id], 28, Ui.region_ink("H")))
	top.add_child(Ui.grow(Ui.title(Data.text("decide_%s" % id), 19)))
	v.add_child(top)
	if not away.is_empty():
		v.add_child(Ui.note(Data.text("decide_missing", [", ".join(away)]), 15.5))
	for line: String in Data.file("strings")["decide_%s_lines" % id]:
		var h: HBoxContainer = Ui.row(8)
		var dot: TextureRect = Ui.glyph("resume", 9, Ui.pen_soft())
		dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(Ui.pad(dot, 0, 4))
		h.add_child(Ui.grow(Ui.label(line, 14.5)))
		v.add_child(h)
	var push: Control = Ui.gap(0)
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(push)
	if not away.is_empty():
		v.add_child(Ui.button(Data.text("decide_world"), on_back, 14, "paper", "back"))
	else:
		v.add_child(Ui.button(Data.text("decide_pick"), func() -> void:
			_asking = id
			rebuild.call_deferred(), 15, "main"))
	var p: PanelContainer = Ui.card(v, 14)
	if not away.is_empty():
		var faint: InkBox = p.get_theme_stylebox("panel")
		faint.fill.a = 0.5
		faint.lift = 0.0
	return p


func _build_question() -> void:
	var v: VBoxContainer = Ui.column(10)
	v.add_child(Ui.centre(Ui.title(Data.text("decide_%s" % _asking), 24)))
	v.add_child(ThreadRule.make())
	v.add_child(Ui.centre(Ui.note(Data.text("decide_sure"), 17)))
	var h: HBoxContainer = Ui.row(12)
	h.add_child(Ui.grow(Ui.button(Data.text("back"), on_back)))
	h.add_child(Ui.grow(Ui.button(Data.text("decide_yes"), _choose, 16, "main", "check")))
	v.add_child(h)
	centred(v, 480, 240)


func _choose() -> void:
	var id: String = _asking
	App.pop_screen()
	if args.has("chosen"):
		args["chosen"].call(id)
	else:
		QuestBook.complete("Q_50" + id)


func on_back() -> void:
	## From the confirmation, Back returns to the three options first.
	if _asking == "":
		super()
		return
	Audio.play("ui_back")
	_asking = ""
	rebuild.call_deferred()
