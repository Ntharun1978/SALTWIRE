extends GameScreen

func build() -> void:
	dim = 0.8
	var v: VBoxContainer = Ui.column(10)
	v.add_child(header(Data.text("credits")))
	for line: String in Data.file("strings")["credits_lines"]:
		v.add_child(Ui.label(line, 15))
	centred(v, 520)
