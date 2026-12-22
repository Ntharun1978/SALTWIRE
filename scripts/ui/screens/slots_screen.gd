extends GameScreen
## Three local slots, for a new voyage or for loading one.

var _difficulty: String = ""


func build() -> void:
	dim = 0.45
	var fresh: bool = screen_id == "voyage"
	if _difficulty == "":
		_difficulty = Settings.get_value("default_difficulty")
	var v: VBoxContainer = Ui.column(10)
	var stacked: bool = narrow(500.0)
	var slots: BoxContainer = Ui.column(8) if stacked else Ui.row(10)
	for n: int in range(1, int(Data.tune("save", "slots")) + 1):
		slots.add_child(_slot(n, fresh, stacked))
	v.add_child(slots)
	if fresh:
		v.add_child(DifficultyRow.make(_difficulty, func(d: String) -> void: _difficulty = d))
	else:
		_add_before(v)
	centred(v, 640, 380, header(Data.text("new_voyage" if fresh else "load")))
	if not _shown:
		Motion.stagger(slots, 2, Vector2(0, 26))


func _add_before(v: VBoxContainer) -> void:
	## Voyages that have an ending can go back to the desk.
	var h: HBoxContainer = Ui.row(10)
	var any: bool = false
	for n: int in range(1, int(Data.tune("save", "slots")) + 1):
		var on: bool = Decision.can_load_before(n)
		any = any or on
		var b: Button = Ui.button(Data.text("load_before", [n]), _ask_before.bind(n), 14, "paper", "back")
		b.name = "Before%d" % n
		b.disabled = not on
		h.add_child(Ui.grow(b))
	if any:
		v.add_child(h)
	else:
		h.free()


func _ask_before(n: int) -> void:
	App.push_screen("confirm", {"text": Data.text("load_before_ask"), "yes": Data.text("load"), "action": func() -> void:
		if Decision.load_before(n):
			App.continue_slot(n)
		else:
			Events.toast.emit(Data.text("load_failed"))})


func _slot(n: int, fresh: bool, stacked: bool) -> Control:
	## Each voyage is a letter: its stamp shows the island where it rests.
	var s: Dictionary = SaveStore.peek(n)
	var used: bool = not s.is_empty()
	var body_box: BoxContainer = Ui.row(20) if stacked else Ui.column(4)
	var region: String = s["region"] if used else "SEA"
	var stamp: StampView = StampView.make("stamp_" + region, Ui.region_ink(region) if used else Ui.pen_soft(), 58 if stacked else 74, "", Data.text("region_" + region) if used else "")
	stamp.empty = not used
	body_box.add_child(stamp)
	var words: VBoxContainer = Ui.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.grow(words)
	body_box.add_child(words)
	if used:
		words.add_child(Ui.title(Data.text("region_" + region), 18))
		words.add_child(Ui.note(SlotText.goal(s), 14.5))
		words.add_child(Ui.soft(Data.text("slot_time", [n, SlotText.clock(s["playtime_s"])]), 13))
		words.add_child(Ui.soft(Data.text("slot_date", [Data.text("name_" + str(s["difficulty"])), SlotText.date(s["saved_at"])]), 13))
	else:
		words.add_child(Ui.title(Data.text("slot_free"), 18))
		words.add_child(Ui.soft(Data.text("slot_free_note" if fresh else "slot_free_load", [n]), 13.5))
	if not stacked:
		for l: Node in words.get_children():
			Ui.centre(l)
	var b: CardButton = CardButton.make(body_box, _pick.bind(n, used), 12)
	b.disabled = not fresh and not used
	return Ui.grow(b)


func _pick(n: int, used: bool) -> void:
	if screen_id == "load":
		App.continue_slot(n)
	elif used:
		App.push_screen("confirm", {"text": Data.text("replace_ask", [SlotText.summary(n)]),
			"yes": Data.text("replace"), "action": App.new_voyage.bind(n, _difficulty)})
	else:
		App.new_voyage(n, _difficulty)
