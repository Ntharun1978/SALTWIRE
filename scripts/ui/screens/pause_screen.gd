extends GameScreen
## Resume, Settings, Save and Quit, Return to Last Post, Title. Warns where a fight restarts.

func build() -> void:
	var v: VBoxContainer = Ui.column()
	v.add_child(Ui.label(Data.text("paused"), 22, true))
	var fight: String = App.world.active_encounter() if App.world != null else ""
	if fight != "":
		v.add_child(Ui.label(Data.text("fight_warning"), 14))
	v.add_child(Ui.button(Data.text("resume"), App.pop_screen))
	if fight != "":
		v.add_child(Ui.button(Data.text("leave_arena"), _leave))
	v.add_child(Ui.button(Data.text("settings"), func() -> void: App.push_screen("settings")))
	v.add_child(Ui.button(Data.text("log"), func() -> void: App.push_screen("log")))
	if fight == "" and SaveStore.state.get("posts", []).size() > 0:
		v.add_child(Ui.button(Data.text("last_post"), _last_post))
	v.add_child(Ui.button(Data.text("save_quit"), App.quit_game))
	v.add_child(Ui.button(Data.text("to_title"), func() -> void:
		App.world.safe_autosave()
		App.to_title()))
	centred(v, 340)


func _leave() -> void:
	App.pop_screen()
	App.world.leave_encounter()


func _last_post() -> void:
	App.pop_screen()
	var id: String = SaveStore.state["posts"].back()
	var why: String = Travel.blocked_reason(id)
	if why == "":
		Travel.go_to_post(id)
	else:
		Events.toast.emit(Data.text(why))
