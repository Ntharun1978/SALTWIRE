extends GameScreen
## Three local slots, for a new voyage or for loading one.

var _difficulty: String = ""


func build() -> void:
	dim = 0.7
	var fresh: bool = screen_id == "voyage"
	if _difficulty == "":
		_difficulty = Settings.get_value("default_difficulty")
	var v: VBoxContainer = Ui.column()
	v.add_child(header(Data.text("new_voyage" if fresh else "load")))
	if fresh:
		v.add_child(DifficultyRow.make(_difficulty, func(d: String) -> void: _difficulty = d))
	for n: int in range(1, int(Data.tune("save", "slots")) + 1):
		var used: bool = not SaveStore.peek(n).is_empty()
		var b: Button = Ui.button(SlotText.summary(n), _pick.bind(n, used))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not fresh and not used
		v.add_child(b)
	centred(v, 560)


func _pick(n: int, used: bool) -> void:
	if screen_id == "load":
		App.continue_slot(n)
	elif used:
		App.push_screen("confirm", {"text": Data.text("replace_ask", [SlotText.summary(n)]),
			"yes": Data.text("replace"), "action": App.new_voyage.bind(n, _difficulty)})
	else:
		App.new_voyage(n, _difficulty)
