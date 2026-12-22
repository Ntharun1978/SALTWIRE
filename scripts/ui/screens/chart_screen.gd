extends GameScreen
## Map, Letters, Gear and People. Closing returns to the same camera and focus.

const TABS: Array[String] = ["map", "letters", "gear", "people"]

var tab: String = "map"
var _side: VBoxContainer
var _map: Control


func build() -> void:
	dim = 0.7
	var v: VBoxContainer = Ui.column(6)
	var roomy: bool = not narrow(520.0)
	var tabs: HBoxContainer = Ui.row(8)
	var out: Button = Ui.icon_button("back", on_back)
	out.set_meta("back", true)
	tabs.add_child(out)
	for t: String in TABS:
		var b: Button = Ui.button(Data.text("tab_" + t), show_tab.bind(t), 16, "tab", t if roomy else "")
		b.toggle_mode = true
		b.set_pressed_no_signal(t == tab)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	v.add_child(tabs)
	var list: Control = null
	match tab:
		"map": v.add_child(_build_map())
		"letters": list = LettersPage.make(narrow(560.0), rebuild)
		"gear": list = GearPage.make(narrow(560.0), rebuild)
		"people": list = _build_people()
	if list != null:
		v.add_child(Ui.scroll(list))
	place(Ui.panel(v), frame(8))
	if not _shown and list != null:
		Motion.stagger(list, 1)


func show_tab(t: String) -> void:
	if t != tab:
		_shown = false
	tab = t
	_change.call_deferred()


func _change() -> void:
	rebuild()
	_shown = true


# Map

func _build_map() -> Control:
	var h: HBoxContainer = Ui.row(12)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map = preload("res://scripts/ui/map_view.gd").new()
	Ui.grow(_map, 2.1)
	_map.picked.connect(_on_pick)
	h.add_child(_map)
	var tools: Array = [["plus", func() -> void: _map.zoom(1.35)], ["minus", func() -> void: _map.zoom(0.74)], ["track", func() -> void: _map.home()]]
	for i: int in tools.size():
		var b: Button = Ui.icon_button(tools[i][0], tools[i][1], "paper")
		for state: String in ["normal", "hover", "pressed"]:
			b.get_theme_stylebox(state).set_content_margin_all(8)
		_map.add_child(b)
		b.position = Vector2(12, 12 + i * 56)
	_side = Ui.column(8)
	h.add_child(Ui.grow(Ui.scroll(_side)))
	_on_pick("", "")
	return h


func _on_pick(kind: String, id: String) -> void:
	for c: Node in _side.get_children():
		c.queue_free()
	var pres: Dictionary = Data.file("presentation_r1")
	match kind:
		"post": _show_post(id, pres["posts"][id])
		"landmark":
			_picture(id, "")
			_side.add_child(Ui.centre(Ui.title(pres["landmarks"][id]["name"], 20)))
			_side.add_child(Ui.note(pres["landmarks"][id]["rumour"], 16))
			if Data.max_release() < "HABCDE".find(id):
				_side.add_child(Ui.soft(Data.text("later_voyage"), 14))
		"spot":
			_side.add_child(Ui.note(Data.text("empty_spot"), 16))
			_side.add_child(Ui.button(Data.text("place_pin"), _pin.bind(_map.spot), 15, "main", "pin"))
		_: _show_goal()
	if _shown:
		Motion.stagger(_side, 0, Vector2(10, 0))


func _picture(region: String, mark: String) -> void:
	if frame().size.y > 330.0:
		_side.add_child(StampView.make("stamp_" + region, Ui.region_ink(region), 76, "", mark))


func _show_post(id: String, post: Dictionary) -> void:
	var stamped: bool = QuestBook.has_post(id)
	_picture(post["region"], post["name"] if stamped else "")
	_side.add_child(Ui.centre(Ui.title(post["name"], 20)))
	if stamped:
		var why: String = Travel.blocked_reason(id)
		var b: Button = Ui.button(Data.text("travel"), _travel.bind(id), 16, "main", "travel")
		b.disabled = why != ""
		_side.add_child(b)
		_side.add_child(Ui.note(Data.text(why) if why != "" else _next_step(), 15))
	else:
		_side.add_child(Ui.note(post["hint"], 15))
		_side.add_child(Ui.soft(Data.text("travel_unstamped"), 14))
		_side.add_child(Ui.button(Data.text("place_pin"), _pin.bind(Travel.pad(id)), 15, "paper", "pin"))


func _show_goal() -> void:
	var id: String = QuestBook.tracked()
	if id != "":
		_side.add_child(Ui.title(LetterText.title(id), 20))
		_side.add_child(Ui.note(App.world.objective_text() if App.world != null else _next_step(), 16))
		_side.add_child(ThreadRule.make(0.3))
	if App.world != null and App.world.pin is Vector3:
		_side.add_child(Ui.button(Data.text("clear_pin"), _pin.bind(null), 15, "paper", "pin"))
	_side.add_child(Ui.soft(Data.text("map_help"), 14))


func _next_step() -> String:
	var q: Dictionary = Data.quest(QuestBook.tracked())
	return q.get("next_step", Data.text("free_sailing"))


func _travel(id: String) -> void:
	App.pop_screen()
	Travel.go_to_post(id)


func _pin(at: Variant) -> void:
	App.world.set_pin(at)
	_map.queue_redraw()
	_on_pick("", "")


# People

func _build_people() -> Control:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 1 if narrow(560.0) else 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var people: Dictionary = Data.file("presentation_r1")["people"]
	for who: String in LetterText.met_people():
		var h: HBoxContainer = Ui.row(12)
		h.add_child(Portrait.make(who, 78))
		var words: VBoxContainer = Ui.column(2)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(Ui.title(who, 19))
		words.add_child(Ui.label(people[who], 14.5))
		h.add_child(Ui.grow(words))
		grid.add_child(Ui.grow(Ui.card(h)))
	if grid.get_child_count() == 0:
		return Ui.centre(Ui.note(Data.text("log_empty"), 17))
	return grid
