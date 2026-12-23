class_name SettingRow
## Builds one labelled control for an entry in data/settings.json.


static func entry(id: String) -> Dictionary:
	for e: Dictionary in Data.file("settings"):
		if e["id"] == id:
			return e
	return {}


static func make(id: String) -> Control:
	var e: Dictionary = entry(id)
	var h: HBoxContainer = Ui.row(12)
	h.custom_minimum_size.y = 48
	var l: Label = Ui.label(e["label"], 16)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	if e["kind"] == "bool":
		h.add_child(PaperSwitch.make(Settings.get_value(id), func(on: bool) -> void: Settings.set_value(id, on)))
	else:
		_add_slider(h, id, e)
	return h


static func _add_slider(h: HBoxContainer, id: String, e: Dictionary) -> void:
	var s: ThreadSlider = ThreadSlider.make(float(e["min"]), float(e["max"]), float(e["step"]), float(Settings.get_value(id)))
	var value: Label = Ui.label(_percent(s.value), 15, true, false)
	value.custom_minimum_size = Vector2(Ui.px(42), 48)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	s.value_changed.connect(func(v: float) -> void:
		value.text = _percent(v)
		# While a finger holds the bead only the number follows. The setting lands on release.
		if not s.held:
			Settings.set_value(id, snappedf(v, 0.01)))
	s.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			Settings.set_value(id, snappedf(s.value, 0.01)))
	h.add_child(s)
	h.add_child(value)


static func _percent(v: float) -> String:
	return "%d%%" % roundi(v * 100.0)
