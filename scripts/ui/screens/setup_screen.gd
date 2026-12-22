extends GameScreen
## First visit: text size, contrast, handedness, difficulty and subtitles with a live sample.

func build() -> void:
	dim = 0.7
	var v: VBoxContainer = Ui.column()
	v.add_child(Ui.label(Data.text("setup_title"), 22, true))
	var sample: PanelContainer = Ui.panel(Ui.label(Data.text("setup_sample"), 16))
	v.add_child(sample)
	for key: String in ["text_size", "high_contrast", "left_handed", "subtitles"]:
		v.add_child(SettingRow.make(key))
	v.add_child(DifficultyRow.make(Settings.get_value("default_difficulty"), func(d: String) -> void:
		Settings.set_value("default_difficulty", d)))
	v.add_child(Ui.button(Data.text("setup_start"), done))
	centred(v, 520)


func done() -> void:
	Settings.set_value("setup_done", true)
	App.pop_screen()


func on_back() -> void:
	done()
