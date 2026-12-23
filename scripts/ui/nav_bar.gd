class_name NavBar
extends VBoxContainer
## "Where next" beside the chart: every open letter with its next step, its island and how far it is. Choosing one follows it.

signal chosen(id: String)
signal shut

var _far: Dictionary = {}
var _total: Label
var _legs: HBoxContainer
var _nav: Navigator


static func make(tight: bool, order: Array[String]) -> NavBar:
	var b: NavBar = NavBar.new()
	b.add_theme_constant_override("separation", 7)
	b._nav = App.world.nav if App.world != null else null
	b._build(tight, order)
	return b


static func open_letters() -> Array[String]:
	## The main story first, then what people have asked for on the side. The followed letter leads its group.
	var main: Array[String] = []
	var side: Array[String] = []
	for id: String in QuestBook.open_quests():
		(side if id.begins_with("S_") else main).append(id)
	for group: Array[String] in [main, side]:
		if QuestBook.tracked() in group:
			group.erase(QuestBook.tracked())
			group.push_front(QuestBook.tracked())
	return main + side


func _build(tight: bool, ids: Array[String]) -> void:
	var head: HBoxContainer = Ui.row(4)
	var title: Label = Ui.title(Data.text("where_next"), 18)
	var words: VBoxContainer = Ui.column(-1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(title)
	_total = Ui.label("", 13.5, true)
	words.add_child(_total)
	head.add_child(Ui.grow(words))
	var away: Button = Ui.icon_button("next", func() -> void: shut.emit())
	away.tooltip_text = Data.text("where_shut")
	head.add_child(away)
	add_child(head)
	_legs = Ui.row(6)
	add_child(_legs)
	if App.world != null and App.world.pin is Vector3:
		add_child(_pin_row())
	if ids.is_empty():
		add_child(Ui.note(Data.text("free_sailing"), 16))
	var group: String = ""
	for id: String in ids:
		var now: String = "side_story" if id.begins_with("S_") else "main_story"
		if now != group:
			group = now
			add_child(_heading(now))
		add_child(_row(id, tight))
	add_child(Ui.soft(Data.text("map_help"), 13))
	if _nav != null:
		_nav.found.connect(func(_id: String) -> void: _refresh())
		_nav.survey(ids)
	_refresh()


func _heading(key: String) -> Control:
	var h: HBoxContainer = Ui.row(6)
	h.add_child(Ui.glyph("flag" if key == "main_story" else "letter_open", 16, Ui.col("brass_dark") if not Ui.strong() else Color.BLACK))
	h.add_child(Ui.grow(Ui._label(Data.text(key), Ui.capitals(800), 13.5, Ui.pen_soft(), true)))
	return h


func _row(id: String, tight: bool) -> Control:
	var region: String = SeaChart.quest_region(id)
	var on: bool = id == QuestBook.tracked() and not (App.world != null and App.world.pin is Vector3)
	var h: HBoxContainer = Ui.row(9)
	if not tight:
		h.add_child(StampView.make("stamp_" + region, Ui.region_ink(region), 40))
	var words: VBoxContainer = Ui.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Ui.title(LetterText.title(id), 16))
	var step: Label = Ui.note(_line(id), 14)
	if not on:
		# One line each keeps the list short. The followed letter says all of it.
		step.max_lines_visible = 1
		step.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(step)
	var foot: Label = Ui._label("", Ui.font(true), 12.5, Ui.region_ink(region) if not Ui.strong() else Color.BLACK, true)
	_far[id] = foot
	words.add_child(foot)
	h.add_child(Ui.grow(words))
	if on:
		h.add_child(Ui.glyph("check", 20, Ui.pen()))
	var b: CardButton = CardButton.make(h, _choose.bind(id), 9.0)
	b.tooltip_text = Data.text("following") if on else ""
	b.set_meta("letter", id)
	if on:
		for state: String in ["normal", "hover", "pressed"]:
			var s: InkBox = InkBox.card(9)
			s.edge = Color.BLACK if Ui.strong() else Ui.col("brass")
			s.lift = 4.0
			b.add_theme_stylebox_override(state, s)
	return b


func _line(id: String) -> String:
	var now: String = App.world.story.line_of(id) if App.world != null else ""
	return now if now != "" else str(Data.quest(id).get("next_step", ""))


func _pin_row() -> Control:
	var h: HBoxContainer = Ui.row(8)
	h.add_child(Ui.glyph("pin", 22, Ui.pen()))
	h.add_child(Ui.grow(Ui.title(Data.text("pin_name"), 16)))
	var v: VBoxContainer = Ui.column(6)
	v.add_child(h)
	v.add_child(Ui.button(Data.text("clear_pin"), func() -> void: _choose(""), 14, "paper"))
	return Ui.card(v, 9.0)


func _choose(id: String) -> void:
	App.world.set_pin(null)
	if id != "":
		QuestBook.track(id)
	chosen.emit(id)


func _refresh() -> void:
	if not is_instance_valid(_legs):
		return
	for id: String in _far:
		var place: String = Data.text("region_" + SeaChart.quest_region(id))
		var r: WayRoute = _nav.way_to(id) if _nav != null else null
		var here: bool = r != null and r.is_real()
		_far[id].text = "%s · %s" % [place, RouteInk.metres(r.length() + r.rest())] if here else place
	_show_legs(_nav.route if _nav != null else null)


func _show_legs(r: WayRoute) -> void:
	## On foot, by skiff and the whole distance of the way that is drawn.
	for c: Node in _legs.get_children():
		_legs.remove_child(c)
		c.queue_free()
	_total.visible = r != null and r.is_real()
	_total.text = Data.text("way_total", [RouteInk.metres(r.length() + r.rest())]) if _total.visible else ""
	var sail: float = r.metres_by(WayRoute.By.SAIL) if _total.visible else 0.0
	_legs.visible = sail > 0.0
	if not _legs.visible:
		return
	var v: HFlowContainer = HFlowContainer.new()
	v.add_theme_constant_override("h_separation", 12)
	v.add_theme_constant_override("v_separation", 0)
	for part: Array in [["walk", r.length() - sail], ["skiff", sail]]:
		var h: HBoxContainer = Ui.row(4)
		h.add_child(Ui.glyph(part[0], 16, Ui.pen_soft()))
		h.add_child(Ui.label(RouteInk.metres(part[1]), 13.5, false, false))
		v.add_child(h)
	_legs.add_child(Ui.grow(v))
