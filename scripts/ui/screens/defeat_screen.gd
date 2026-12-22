extends GameScreen
## Retry Encounter, Change Assists or Leave Arena.

func build() -> void:
	var v: VBoxContainer = Ui.column()
	v.add_child(Ui.label(Data.text("defeat_title"), 22, true))
	v.add_child(Ui.label(Data.text("defeat_note"), 15))
	v.add_child(Ui.button(Data.text("retry"), _retry))
	v.add_child(Ui.button(Data.text("change_assists"), func() -> void:
		var s: Control = App.push_screen("settings")
		s._show("Assists")))
	v.add_child(Ui.button(Data.text("leave_arena"), _leave))
	centred(v, 360, 330)


func _retry() -> void:
	App.pop_screen()
	App.world.retry_encounter()


func _leave() -> void:
	App.pop_screen()
	App.world.leave_encounter()


func on_back() -> void:
	_leave()
