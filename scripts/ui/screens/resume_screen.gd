extends GameScreen
## Shown after the app loses focus.

func build() -> void:
	var v: VBoxContainer = Ui.column()
	v.add_child(Ui.label(Data.text("welcome_back"), 20, true))
	v.add_child(Ui.button(Data.text("resume"), App.pop_screen))
	centred(v, 300, 150)


func on_back() -> void:
	App.pop_screen()
