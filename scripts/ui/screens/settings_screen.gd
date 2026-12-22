extends GameScreen
## Every option from data/settings.json, grouped into tabs. Works from the title and from pause.

var _group: String = "Display"


func build() -> void:
	dim = 0.75
	var v: VBoxContainer = Ui.column()
	v.add_child(header(Data.text("settings")))
	var tabs: HBoxContainer = Ui.row(6)
	for g: String in ["Display", "Controls", "Assists", "Sound"]:
		var b: Button = Ui.button(g, _show.bind(g), 14)
		b.toggle_mode = true
		b.set_pressed_no_signal(g == _group)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	v.add_child(tabs)
	var list: VBoxContainer = Ui.column(6)
	if _group == "Assists" and SaveStore.slot > 0:
		list.add_child(DifficultyRow.make(SaveStore.state["difficulty"], func(d: String) -> void:
			SaveStore.state["difficulty"] = d
			SaveStore.commit("difficulty")))
	for e: Dictionary in Data.file("settings"):
		if e["group"] == _group:
			list.add_child(SettingRow.make(e["id"]))
	if _group == "Controls":
		list.add_child(Ui.button(Data.text("move_buttons"), func() -> void: App.push_screen("layout")))
	v.add_child(Ui.scroll(list))
	var f: Rect2 = frame()
	var w: float = minf(620.0, f.size.x)
	place(Ui.panel(v), Rect2(f.position.x + (f.size.x - w) / 2.0, f.position.y, w, f.size.y))


func _show(g: String) -> void:
	_group = g
	rebuild.call_deferred()
