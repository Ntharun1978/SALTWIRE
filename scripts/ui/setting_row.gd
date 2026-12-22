class_name SettingRow
## Builds one labelled control for an entry in data/settings.json.


static func entry(id: String) -> Dictionary:
	for e: Dictionary in Data.file("settings"):
		if e["id"] == id:
			return e
	return {}


static func make(id: String) -> Control:
	var e: Dictionary = entry(id)
	var h: HBoxContainer = Ui.row()
	var l: Label = Ui.label(e["label"], 15)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	if e["kind"] == "bool":
		var b: Button
		b = Ui.button("", func() -> void:
			Settings.set_value(id, not Settings.get_value(id))
			b.text = _on_off(Settings.get_value(id)))
		b.text = _on_off(Settings.get_value(id))
		b.custom_minimum_size = Vector2(84, 48)
		h.add_child(b)
	else:
		var value: Label = Ui.label(_percent(id), 15, true, false)
		value.custom_minimum_size = Vector2(52, 48)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var nudge: Callable = func(step: float) -> void:
			var next: float = snappedf(clampf(float(Settings.get_value(id)) + step, e["min"], e["max"]), 0.01)
			Settings.set_value(id, next)
			if is_instance_valid(value):
				value.text = _percent(id)
		var step_size: float = maxf(e["step"], (float(e["max"]) - float(e["min"])) / 20.0)
		h.add_child(Ui.button("–", nudge.bind(-step_size)))
		h.add_child(value)
		h.add_child(Ui.button("+", nudge.bind(step_size)))
	return h


static func _on_off(v: bool) -> String:
	return Data.text("on") if v else Data.text("off")


static func _percent(id: String) -> String:
	return "%d%%" % roundi(float(Settings.get_value(id)) * 100.0)
