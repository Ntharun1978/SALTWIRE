extends GameScreen
## Shown after the app loses focus.

func build() -> void:
	dim = 0.7
	var v: VBoxContainer = Ui.column(10)
	v.add_child(Ui.centre(Ui.title(Data.text("welcome_back"), 26)))
	v.add_child(ThreadRule.make())
	v.add_child(Ui.button(Data.text("resume"), App.pop_screen, 17, "main", "resume"))
	centred(v, 340, 180)


func on_back() -> void:
	App.pop_screen()
