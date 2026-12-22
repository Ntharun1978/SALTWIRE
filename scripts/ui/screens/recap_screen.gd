extends GameScreen
## The last event, the goal and the nearest post after coming back.

func build() -> void:
	var v: VBoxContainer = Ui.column()
	v.add_child(Ui.label(Data.text("recap"), 20, true))
	for line: String in Recap.lines():
		v.add_child(Ui.label(line, 16))
	v.add_child(Ui.button(Data.text("set_off"), App.pop_screen))
	centred(v, 460, 240)
