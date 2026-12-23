extends GameScreen
## The Quay bench: spend seals on upgrades and swap fittings for free.

const ICONS: Dictionary = {"sail": "sail", "flask": "heal", "dodge": "dodge", "tuck": "travel"}


func build() -> void:
	dim = 0.6
	var grid: GridContainer = GridContainer.new()
	grid.columns = 1 if narrow(560.0) else 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for id: String in Data.file("upgrades"):
		grid.add_child(_entry(id))
	var top: HBoxContainer = header(Data.text("bench"))
	var purse: HBoxContainer = Ui.row(4)
	purse.add_child(Ui.glyph("seal", 26, Ui.pen() if Ui.strong() else Ui.col("brass_dark")))
	purse.add_child(Ui.label(str(QuestBook.seals_free()), 20, true, false))
	purse.tooltip_text = Data.text("seals_free", [QuestBook.seals_free()])
	top.add_child(purse)
	centred(grid, 700, 0, top)
	if not _shown:
		Motion.stagger(grid, 1)


func _entry(id: String) -> Control:
	var u: Dictionary = Data.file("upgrades")[id]
	var owned: bool = SaveStore.state["upgrades"].has(id)
	var v: VBoxContainer = Ui.column(6)
	var top: HBoxContainer = Ui.row(10)
	top.custom_minimum_size.y = 48
	top.add_child(Ui.glyph(ICONS[id], 30, Ui.region_ink("H")))
	var l: Label = Ui.title(Data.text("up_" + id), 20)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(Ui.grow(l))
	if not owned:
		var b: Button = Ui.button(Data.text("buy", [int(u["cost"])]), func() -> void:
			if QuestBook.buy_upgrade(id):
				Audio.play("post_stamp")
				rebuild.call_deferred(), 14, "main", "seal")
		b.disabled = QuestBook.seals_free() < int(u["cost"])
		top.add_child(b)
	v.add_child(top)
	for fit: String in u["fittings"]:
		v.add_child(_fitting(id, fit, owned))
	var p: PanelContainer = Ui.card(v)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p


func _fitting(id: String, fit: String, owned: bool) -> Control:
	var words: PackedStringArray = Data.text("fit_" + fit).split(". ", true, 1)
	var active: bool = owned and SaveStore.state["upgrades"][id] == fit
	var h: HBoxContainer = Ui.row(10)
	h.add_child(Ui.glyph("check" if active else "lock" if not owned else "plus", 18, Ui.pen() if active else Ui.pen_soft()))
	var v: VBoxContainer = Ui.column(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Ui.label(words[0], 15.5, true))
	v.add_child(Ui.soft(words[1] if words.size() > 1 else "", 13.5))
	h.add_child(Ui.grow(v))
	if not owned:
		return Ui.pad(h, 8, 3)
	if active:
		h.add_child(Ui.label(Data.text("fitted"), 13, true, false))
	var b: CardButton = CardButton.make(h, func() -> void:
		if QuestBook.fit(id, fit):
			rebuild.call_deferred(), 8)
	b.disabled = active
	return b
