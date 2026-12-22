extends GameScreen
## Every option from data/settings.json, grouped into tabs. Works from the title and from pause.

const GROUPS: Dictionary = {"Display": "display", "Controls": "controls", "Assists": "assists", "Sound": "sound"}

var _group: String = "Display"


func build() -> void:
	dim = 0.55
	var v: VBoxContainer = Ui.column(4)
	v.add_child(header(Data.text("settings")))
	var tabs: HBoxContainer = Ui.row(8)
	var roomy: bool = not narrow(560.0)
	for g: String in GROUPS:
		var b: Button = Ui.button(g, _show.bind(g), 15, "tab", GROUPS[g] if roomy else "")
		b.toggle_mode = true
		b.set_pressed_no_signal(g == _group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tabs.add_child(b)
	v.add_child(tabs)
	var list: VBoxContainer = Ui.column(2)
	if _group == "Assists" and SaveStore.slot > 0:
		list.add_child(DifficultyRow.make(SaveStore.state["difficulty"], func(d: String) -> void:
			SaveStore.state["difficulty"] = d
			SaveStore.commit("difficulty")))
	for e: Dictionary in Data.file("settings"):
		if e["group"] == _group:
			if list.get_child_count() > 0:
				list.add_child(_hairline())
			list.add_child(SettingRow.make(e["id"]))
	if _group == "Controls":
		list.add_child(Ui.gap(4))
		list.add_child(Ui.button(Data.text("move_buttons"), func() -> void: App.push_screen("layout"), 16, "paper", "move"))
	v.add_child(Ui.scroll(list))
	var f: Rect2 = frame()
	var w: float = minf(620.0 * lerpf(1.0, float(Settings.get_value("text_size")), 0.5), f.size.x)
	var tall: float = minf(f.size.y, 560.0)
	place(Ui.panel(v), Rect2(f.position.x + (f.size.x - w) / 2.0, f.position.y + (f.size.y - tall) / 2.0, w, tall))
	if not _shown:
		Motion.stagger(list, 2)


func _hairline() -> Control:
	var c: ColorRect = ColorRect.new()
	c.color = Color(Ui.pen(), 0.14)
	c.custom_minimum_size.y = 1
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _show(g: String) -> void:
	_group = g
	rebuild.call_deferred()
