extends GameScreen
## The card at the end of the first voyage. Play continues afterwards.

func build() -> void:
	dim = 0.45
	var side: bool = not narrow(430.0)
	var v: VBoxContainer = Ui.column(10)
	v.add_child(Ui.title(Data.text("ending_title"), 28))
	v.add_child(ThreadRule.make(0.3))
	v.add_child(Ui.note(Data.text("ending_body"), 18))
	v.add_child(Ui.soft(Data.text("ending_time", [SlotText.clock(SaveStore.state["playtime_s"])]), 15))
	v.add_child(Ui.button(Data.text("keep_exploring"), App.pop_screen, 17, "main", "sail"))
	var all: HBoxContainer = Ui.row(20)
	all.add_child(Ui.grow(v))
	if side:
		var stamp: StampView = StampView.make("stamp_SEA", Ui.region_ink("SEA"), 128, "", Data.title())
		all.add_child(Ui.pad(stamp, 12, 4))
		if not _shown:
			Motion.thump(stamp, 0.35)
	centred(all, 580, 260)
