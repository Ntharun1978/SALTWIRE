extends GameScreen
## Resume, Settings, Save and Quit, Return to Last Post, Title. Warns where a fight restarts.

func build() -> void:
	dim = 0.6
	var menu: VBoxContainer = Ui.column(2)
	var fight: String = App.world.active_encounter() if App.world != null else ""
	menu.add_child(Ui.button(Data.text("resume"), App.pop_screen, 17, "main", "resume"))
	if fight != "":
		var warn: Label = Ui.note(Data.text("fight_warning"), 15)
		menu.add_child(warn)
		menu.add_child(_item("leave_arena", "flag", _leave))
	menu.add_child(_item("settings", "settings", func() -> void: App.push_screen("settings")))
	menu.add_child(_item("log", "log", func() -> void: App.push_screen("log")))
	if fight == "" and SaveStore.state.get("posts", []).size() > 0:
		menu.add_child(_item("last_post", "travel", _last_post))
	menu.add_child(_item("save_quit", "quit", App.quit_game))
	menu.add_child(_item("to_title", "home", func() -> void:
		App.world.safe_autosave()
		App.to_title()))
	var words: HBoxContainer = Ui.row(4)
	words.add_child(Ui.title(Data.text("paused"), 25, false))
	words.add_child(ThreadRule.make(0.6))
	if narrow(540.0) or App.world == null:
		centred(menu, 360, 0, words)
	else:
		var f: Rect2 = frame()
		var w: float = minf(650.0 * lerpf(1.0, float(Settings.get_value("text_size")), 0.5), f.size.x)
		var tall: float = minf(f.size.y, 440.0)
		var left: VBoxContainer = Ui.column(6)
		left.add_child(words)
		left.add_child(Ui.scroll(menu))
		var h: HBoxContainer = Ui.row(18)
		h.add_child(Ui.grow(left, 1.1))
		h.add_child(Ui.grow(_postcard()))
		place(Ui.panel(h), Rect2(f.position.x + (f.size.x - w) / 2.0, f.position.y + (f.size.y - tall) / 2.0, w, tall))
	if not _shown:
		Motion.stagger(menu, 1, Vector2(-14, 0))


func _item(key: String, icon_id: String, action: Callable) -> Button:
	var b: Button = Ui.button(Data.text(key), action, 16, "quiet", icon_id)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


func _postcard() -> Control:
	## Where Iri is and what she is doing, at a glance.
	var s: Dictionary = SaveStore.state
	var region: String = App.world.region_now
	var v: VBoxContainer = Ui.column(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var tall: float = frame().size.y
	v.add_child(StampView.make("stamp_" + region, Ui.region_ink(region), clampf(tall * 0.30, 78.0, 124.0), "", Data.text("region_" + region)))
	v.add_child(Ui.centre(Ui.title(Data.text("region_" + region), 21)))
	var goal: String = App.world.objective_text()
	v.add_child(Ui.centre(Ui.note(goal if goal != "" else Data.text("free_sailing"), 15)))
	v.add_child(ThreadRule.make())
	var facts: HBoxContainer = Ui.row(14)
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	for pair: Array in [["clock", SlotText.clock(s["playtime_s"])], ["letters", str(s["quests_done"].size())], ["stamp", str(s["posts"].size())]]:
		var one: HBoxContainer = Ui.row(5)
		one.add_child(Ui.glyph(pair[0], 20, Ui.pen_soft()))
		one.add_child(Ui.label(pair[1], 15, true, false))
		facts.add_child(one)
	v.add_child(facts)
	return Ui.scroll(v)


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
