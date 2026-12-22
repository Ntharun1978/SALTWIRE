extends GameScreen
## Everything said this session.

func build() -> void:
	dim = 0.75
	var v: VBoxContainer = Ui.column()
	v.add_child(header(Data.text("log")))
	if Dialogue.log_lines.is_empty():
		v.add_child(Ui.label(Data.text("log_empty"), 15))
	for line: Dictionary in Dialogue.log_lines:
		v.add_child(Ui.label("%s: %s" % [line["who"], line["text"]], 15))
	centred(v, 600)
