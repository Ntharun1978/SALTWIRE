extends GameScreen
## The card at the end of the first voyage. Play continues afterwards.

func build() -> void:
	dim = 0.35
	var v: VBoxContainer = Ui.column(12)
	v.add_child(Ui.label(Data.text("ending_title"), 26, true))
	v.add_child(Ui.label(Data.text("ending_body"), 17))
	v.add_child(Ui.label(Data.text("ending_time", [SlotText.clock(SaveStore.state["playtime_s"])]), 15))
	v.add_child(Ui.button(Data.text("keep_exploring"), App.pop_screen))
	centred(v, 460, 250)
