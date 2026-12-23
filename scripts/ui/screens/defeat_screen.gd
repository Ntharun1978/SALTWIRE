extends GameScreen
## Retry Encounter, Change Assists or Leave Arena.

func build() -> void:
	dim = 0.86
	var v: VBoxContainer = Ui.column(9)
	v.add_child(Ui.centre(Ui.light(Ui.title(Data.text("defeat_title"), 32))))
	v.add_child(ThreadRule.make(0.5, Color.WHITE if Ui.strong() else Ui.col("brass_light")))
	v.add_child(Ui.centre(Ui.light(Ui.note(Data.text("defeat_note"), 17))))
	v.add_child(Ui.gap(4))
	v.add_child(Ui.button(Data.text("retry"), _retry, 17, "main", "reset"))
	v.add_child(Ui.button(Data.text("change_assists"), func() -> void:
		var s: Control = App.push_screen("settings")
		s._show("Assists"), 16, "paper", "assists"))
	v.add_child(Ui.button(Data.text("leave_arena"), _leave, 16, "paper", "flag"))
	var f: Rect2 = frame()
	var w: float = minf(400.0 * lerpf(1.0, float(Settings.get_value("text_size")), 0.7), f.size.x)
	var holder: VBoxContainer = Ui.column(0)
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.add_child(v)
	var s: ScrollContainer = Ui.scroll(holder)
	holder.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	place(s, Rect2(f.position.x + (f.size.x - w) / 2.0, f.position.y, w, f.size.y))
	if not _shown:
		Motion.stagger(v, 2)


func _retry() -> void:
	App.pop_screen()
	App.world.retry_encounter()


func _leave() -> void:
	App.pop_screen()
	App.world.leave_encounter()


func on_back() -> void:
	_leave()
