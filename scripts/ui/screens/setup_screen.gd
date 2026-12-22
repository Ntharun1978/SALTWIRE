extends GameScreen
## First visit: text size, contrast, handedness, difficulty and subtitles with a live sample.

func build() -> void:
	dim = 0.45
	var v: VBoxContainer = Ui.column(6)
	v.add_child(Ui.title(Data.text("setup_title"), 26))
	v.add_child(ThreadRule.make(0.3))
	v.add_child(_sample())
	for key: String in ["text_size", "high_contrast", "left_handed", "subtitles"]:
		v.add_child(SettingRow.make(key))
	v.add_child(DifficultyRow.make(Settings.get_value("default_difficulty"), func(d: String) -> void:
		Settings.set_value("default_difficulty", d)))
	v.add_child(Ui.button(Data.text("setup_start"), done, 17, "main", "check"))
	centred(v, 560)
	if not _shown:
		Motion.stagger(v, 1)


func _sample() -> Control:
	## The same strip that people speak from later, so the choice shows what it changes.
	var line: PackedStringArray = Data.text("setup_sample").split(": ")
	var h: HBoxContainer = Ui.row(12)
	h.add_child(Portrait.make(line[0], 52))
	var words: VBoxContainer = Ui.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Ui.light(Ui._label(line[0], Ui.capitals(), 15, Ui.pen(), true), Ui.ink() if Ui.strong() else Ui.col("speaker")))
	words.add_child(Ui.light(Ui._label(line[1], Ui.serif(500), 18, Ui.pen(), true)))
	h.add_child(words)
	var p: PanelContainer = PanelContainer.new()
	var plate: InkBox = InkBox.plate(10)
	plate.fill = Color.BLACK if Ui.strong() else Ui.col("night")
	p.add_theme_stylebox_override("panel", plate)
	p.add_child(h)
	return p


func done() -> void:
	Settings.set_value("setup_done", true)
	App.pop_screen()


func on_back() -> void:
	done()
