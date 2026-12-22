class_name LettersPage
## The Letters tab: open letters first, then side letters, discoveries and what has been delivered.


static func make(single: bool, changed: Callable) -> Control:
	var v: VBoxContainer = Ui.column(10)
	var main: Array[String] = []
	var side: Array[String] = []
	for id: String in QuestBook.open_quests():
		(side if id.begins_with("S_") else main).append(id)
	var now: String = QuestBook.tracked()
	main.sort_custom(func(a: String, b: String) -> bool: return a == now and b != now)
	v.add_child(heading(Data.text("letters_open"), "letters"))
	v.add_child(_cards(main, single, changed))
	if not side.is_empty():
		v.add_child(heading(Data.text("letters_side"), "letter_open"))
		v.add_child(_cards(side, single, changed))
	_add_finds(v, single)
	if QuestBook.puzzle("tuck_route", false):
		v.add_child(heading(Data.text("route_title"), "travel"))
		v.add_child(Ui.card(Ui.note(Data.text("route_body"), 16.5), 14))
	var done: Array = SaveStore.state["quests_done"]
	if not done.is_empty():
		v.add_child(heading("%s · %d" % [Data.text("letters_done"), done.size()], "check"))
		v.add_child(_delivered(done, single))
	return v


static func heading(text: String, icon_id: String) -> Control:
	var h: HBoxContainer = Ui.row(8)
	h.add_child(Ui.glyph(icon_id, 20, Ui.pen_soft()))
	h.add_child(Ui.title(text, 19, false))
	h.add_child(ThreadRule.make(0.8))
	return h


static func _grid(single: bool, across: int = 2) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.columns = 1 if single else across
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	return g


static func _cards(ids: Array[String], single: bool, changed: Callable) -> Control:
	if ids.is_empty():
		return Ui.note(Data.text("free_sailing"), 16)
	var g: GridContainer = _grid(single or ids.size() == 1)
	for id: String in ids:
		g.add_child(Ui.grow(_card(id, changed)))
	return g


static func _card(id: String, changed: Callable) -> Control:
	var q: Dictionary = Data.quest(id)
	var region: String = SeaChart.quest_region(id)
	var h: HBoxContainer = Ui.row(12)
	h.add_child(StampView.make("stamp_" + region, Ui.region_ink(region), 54))
	var words: VBoxContainer = Ui.column(1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Ui.title(LetterText.title(id), 17))
	words.add_child(Ui.note(q["next_step"], 15))
	if "volunteer" in str(q["grants"]):
		var boat: HBoxContainer = Ui.row(6)
		boat.add_child(Ui.glyph("skiff", 16, Ui.pen_soft()))
		boat.add_child(Ui.grow(Ui.soft(Data.text("recruits"), 13)))
		words.add_child(boat)
	h.add_child(Ui.grow(words))
	var on: bool = QuestBook.tracked() == id
	var b: Button = Ui.button(Data.text("tracked" if on else "track"), func() -> void:
		QuestBook.track(id)
		changed.call_deferred(), 14, "quiet" if on else "paper", "check" if on else "track")
	b.disabled = on
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return Ui.card(h, 10)


static func _add_finds(v: VBoxContainer, single: bool) -> void:
	var found: Array = SaveStore.state["discoveries"]
	var total: int = 0
	for f: String in Data.files:
		if f.begins_with("strings"):
			for key: String in Data.file(f):
				total += int(key.begins_with("DISC_"))
	v.add_child(heading(Data.text("discoveries_all", [found.size(), maxi(total, found.size())]), "look"))
	if found.is_empty():
		v.add_child(Ui.soft(Data.text("discoveries_none"), 14.5))
		return
	var g: GridContainer = _grid(single, 3)
	for d: String in found:
		var h: HBoxContainer = Ui.row(8)
		h.add_child(Ui.glyph("credits", 18, Color.BLACK if Ui.strong() else Ui.col("brass_dark")))
		h.add_child(Ui.grow(Ui.label(Data.text(d), 14)))
		g.add_child(Ui.grow(Ui.card(h, 10)))
	v.add_child(g)
	if found.has("DISC_CROWN_NEST") and found.has("DISC_FERRY_PUNCH") and found.has("DISC_GOURD_RAIN"):
		v.add_child(Ui.note(Data.text("disc_spread"), 16))


static func _delivered(done: Array, single: bool) -> Control:
	var g: GridContainer = _grid(single, 3)
	for id: String in done:
		var h: HBoxContainer = Ui.row(6)
		h.add_child(Ui.glyph("check", 15, Ui.region_ink(SeaChart.quest_region(id))))
		h.add_child(Ui.grow(Ui.label(LetterText.title(id), 14.5)))
		g.add_child(Ui.grow(h))
	return g
