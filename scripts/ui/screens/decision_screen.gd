extends GameScreen
## Three ways to run the repaired network, with what each one costs. Back leaves, choosing asks once more.
## args: done, called after an ending has been confirmed and saved.

func build() -> void:
	dim = 0.45
	var v: VBoxContainer = Ui.column(10)
	v.add_child(header(Data.text("decision_title")))
	v.add_child(Ui.label(Data.text("decision_shared"), 14))
	var h: HBoxContainer = Ui.row(10)
	for id: String in Decision.OPTIONS:
		h.add_child(_card(id))
	v.add_child(h)
	centred(v, 860)


func _card(id: String) -> PanelContainer:
	var missing: Array[String] = Decision.missing_carriers() if id == "C" else ([] as Array[String])
	var v: VBoxContainer = Ui.column(8)
	var title: Label = Ui.label(Data.quest_title(Decision.quest(id)), 18, true)
	title.custom_minimum_size.y = 50.0
	v.add_child(title)
	# The button stands above the text, so that it is on screen on every phone.
	if missing.is_empty():
		var b: Button = Ui.button(Data.text("decision_pick"), _ask.bind(id))
		b.name = "Pick" + id
		v.add_child(b)
	else:
		v.add_child(Ui.label(Data.text("decision_missing", [", ".join(missing)]), 14, true))
		var back: Button = Ui.button(Data.text("decision_return"), App.pop_screen)
		back.name = "Return"
		v.add_child(back)
	for line: String in Data.file("strings")["decision_facts"][id]:
		v.add_child(Ui.label(line, 14))
	if Decision.seen(id):
		v.add_child(Ui.label(Data.text("decision_seen"), 13, true))
	var p: PanelContainer = Ui.panel(v, Color(Ui.col("shade"), 0.55))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p


func _ask(id: String) -> void:
	App.push_screen("confirm", {"text": Data.text("decision_ask_" + id), "yes": Data.text("decision_yes"), "action": _confirm.bind(id)})


func _confirm(id: String) -> void:
	if not Decision.confirm(id):
		Events.toast.emit(Data.text("save_failed_note"))
		return
	var done: Callable = args.get("done", Callable())
	App.pop_screen()
	if done.is_valid():
		done.call()
