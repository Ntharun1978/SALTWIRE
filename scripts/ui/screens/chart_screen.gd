extends GameScreen
## Map, Letters, Gear and People. Closing returns to the same camera and focus.

const TABS: Array[String] = ["map", "letters", "gear", "people"]

## Whether "Where next" is folded away. It stays as the player left it for the rest of the session.
static var _folded: bool = false

var tab: String = "map"
var _side: VBoxContainer
var _map: Control
var _scroll: ScrollContainer
var _unfold: Button
var _order: Array[String] = []


func build() -> void:
	dim = 0.7
	var v: VBoxContainer = Ui.column(6)
	var roomy: bool = not narrow(520.0)
	var tabs: HBoxContainer = Ui.row(8)
	var out: Button = Ui.icon_button("back", on_back)
	out.set_meta("back", true)
	tabs.add_child(out)
	for t: String in TABS:
		tabs.add_child(Ui.tab(Data.text("tab_" + t), t if roomy else "", t == tab, show_tab.bind(t)))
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
	var before: Array = _map.view() if is_instance_valid(_map) else []
	_map = preload("res://scripts/ui/map_view.gd").new()
	_map.keep = before
	Ui.grow(_map, 1.35 if narrow(600.0) else 2.0)
	_map.picked.connect(_on_pick)
	h.add_child(_map)
	var tools: Array = [["plus", func() -> void: _map.zoom(1.35)], ["minus", func() -> void: _map.zoom(0.74)], ["track", func() -> void: _map.home()]]
	for i: int in tools.size():
		var b: Button = Ui.icon_button(tools[i][0], tools[i][1], "paper")
		for state: String in ["normal", "hover", "pressed"]:
			b.get_theme_stylebox(state).set_content_margin_all(8)
		_map.add_child(b)
		b.position = Vector2(12, 12 + i * 56)
	# Settled once, so the list does not jump under a finger when another letter is chosen.
	_order = NavBar.open_letters()
	_side = Ui.column(8)
	_scroll = Ui.scroll(_side)
	h.add_child(Ui.grow(_scroll))
	_unfold = Ui.button(Data.text("where_next"), _fold.bind(false), 15, "paper", "flag")
	_map.add_child(_unfold)
	_map.resized.connect(_seat_unfold)
	_on_pick("", "")
	_fold(_folded)
	return h


func _fold(away: bool) -> void:
	var on: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var had: bool = on != null and _scroll.is_ancestor_of(on)
	_folded = away
	_scroll.visible = not away
	_unfold.visible = away
	_seat_unfold()
	if away and had:
		_unfold.grab_focus()
	elif not away and _shown:
		focus_letter()


func _seat_unfold() -> void:
	_unfold.size = _unfold.get_combined_minimum_size()
	_unfold.position = Vector2(_map.size.x - _unfold.size.x - 12.0, 12.0)


func focus_letter() -> void:
	## Keys and gamepad go straight to the letter that is followed.
	if App.router.mode == "touch":
		return
	for b: Node in _side.find_children("*", "Button", true, false):
		if b.get_meta("letter", "") == QuestBook.tracked() and b.is_inside_tree():
			b.grab_focus()


func _follow(_id: String) -> void:
	_map.fit_way()
	_on_pick("", "")
	focus_letter()


func _on_pick(kind: String, id: String) -> void:
	for c: Node in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	if kind != "" and _folded:
		_fold(false)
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
		_: _show_letters()
	if kind != "":
		_side.add_child(Ui.button(Data.text("where_next"), _on_pick.bind("", ""), 15, "paper", "back"))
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


func _show_letters() -> void:
	var bar: NavBar = NavBar.make(narrow(800.0), _order)
	bar.chosen.connect(_follow)
	bar.shut.connect(_fold.bind(true))
	_side.add_child(bar)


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
		grid.free()
		return Ui.centre(Ui.note(Data.text("log_empty"), 17))
	return grid
