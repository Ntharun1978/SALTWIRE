extends GameScreen
## The Quay bench: spend seals on upgrades and swap fittings for free.

func build() -> void:
	dim = 0.7
	var v: VBoxContainer = Ui.column(10)
	v.add_child(header(Data.text("bench")))
	v.add_child(Ui.label(Data.text("seals_free", [QuestBook.seals_free()]), 16, true))
	for id: String in Data.file("upgrades"):
		v.add_child(_entry(id))
	centred(v, 640)


func _entry(id: String) -> Control:
	var u: Dictionary = Data.file("upgrades")[id]
	var box: VBoxContainer = Ui.column(4)
	box.add_child(Ui.label(Data.text("up_" + id), 17, true))
	var owned: bool = SaveStore.state["upgrades"].has(id)
	if not owned:
		var b: Button = Ui.button(Data.text("buy", [int(u["cost"])]), func() -> void:
			if QuestBook.buy_upgrade(id):
				Audio.play("post_stamp")
				rebuild.call_deferred())
		b.disabled = QuestBook.seals_free() < int(u["cost"])
		box.add_child(b)
	for fit: String in u["fittings"]:
		var line: HBoxContainer = Ui.row()
		var l: Label = Ui.label(Data.text("fit_" + fit), 14)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(l)
		if owned:
			var active: bool = SaveStore.state["upgrades"][id] == fit
			var b2: Button = Ui.button(Data.text("fitted" if active else "fit"), func() -> void:
				QuestBook.fit(id, fit)
				rebuild.call_deferred(), 14)
			b2.disabled = active
			line.add_child(b2)
		box.add_child(line)
	return Ui.panel(box, Color(Ui.col("button"), 0.35))
