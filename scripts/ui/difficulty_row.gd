class_name DifficultyRow
## Three difficulty buttons with a one-line explanation.


static func make(now: String, chosen: Callable) -> Control:
	var v: VBoxContainer = Ui.column(4)
	var h: HBoxContainer = Ui.row()
	var note: Label = Ui.label(Data.text("difficulty_" + now), 14)
	var buttons: Dictionary = {}
	for id: String in Data.tuning["difficulty"]:
		var b: Button = Ui.button(Data.text("name_" + id), func() -> void:
			chosen.call(id)
			note.text = Data.text("difficulty_" + id)
			for k: String in buttons:
				buttons[k].set_pressed_no_signal(k == id))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_pressed_no_signal(id == now)
		buttons[id] = b
		h.add_child(b)
	v.add_child(h)
	v.add_child(note)
	return v
