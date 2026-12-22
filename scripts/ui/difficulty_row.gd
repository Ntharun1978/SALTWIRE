class_name DifficultyRow
## Three difficulty buttons with a one-line explanation.


static func make(now: String, chosen: Callable) -> Control:
	var v: VBoxContainer = Ui.column(4)
	var h: HBoxContainer = Ui.row(8)
	var note: Label = Ui.note(Data.text("difficulty_" + now), 15)
	# Two lines are kept free, so nothing below moves when the choice changes.
	note.custom_minimum_size.y = Ui.italic().get_height(Ui.px(15)) * 2.0
	var buttons: Dictionary = {}
	for id: String in Data.tuning["difficulty"]:
		var b: Button = Ui.button(Data.text("name_" + id), func() -> void:
			chosen.call(id)
			note.text = Data.text("difficulty_" + id)
			for k: String in buttons:
				buttons[k].set_pressed_no_signal(k == id))
		pick(b)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_pressed_no_signal(id == now)
		buttons[id] = b
		h.add_child(b)
	v.add_child(h)
	v.add_child(note)
	return v


static func pick(b: Button) -> void:
	## One of several: the chosen one is inked in.
	b.toggle_mode = true
	b.clip_text = false
	for state: String in ["pressed", "hover_pressed"]:
		var s: StyleBox = InkBox.button("main", state)
		s.content_margin_left = 8.0
		s.content_margin_right = 8.0
		b.add_theme_stylebox_override(state, s)
		b.add_theme_color_override("font_%s_color" % state, Ui.ink())
		b.add_theme_color_override("icon_%s_color" % state, Ui.ink())
	for state: String in ["normal", "hover"]:
		var s: StyleBox = b.get_theme_stylebox(state)
		s.content_margin_left = 8.0
		s.content_margin_right = 8.0
