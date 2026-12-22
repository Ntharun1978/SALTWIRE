extends GameScreen
## The last event, the goal and the nearest post after coming back.

func build() -> void:
	dim = 0.6
	var region: String = SaveStore.state.get("region", "H")
	var side: bool = not narrow(430.0)
	var v: VBoxContainer = Ui.column(8)
	v.add_child(Ui.title(Data.text("recap"), 24))
	v.add_child(ThreadRule.make(0.3))
	var lines: Array[String] = Recap.lines()
	for i: int in lines.size():
		var h: HBoxContainer = Ui.row(10)
		var g: TextureRect = Ui.glyph("check" if i == 0 else "stamp" if i == lines.size() - 1 and i > 1 else "track", 20, Ui.pen_soft())
		g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(g)
		h.add_child(Ui.grow(Ui.note(lines[i], 17)))
		v.add_child(h)
	v.add_child(Ui.gap(2))
	v.add_child(Ui.button(Data.text("set_off"), App.pop_screen, 17, "main", "sail"))
	var all: HBoxContainer = Ui.row(18)
	all.add_child(Ui.grow(v))
	if side:
		var corner: Control = Control.new()
		corner.custom_minimum_size = Vector2(140, 196)
		corner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var stamp: StampView = StampView.make("stamp_" + region, Ui.region_ink(region), 104, "", Data.text("region_" + region))
		corner.add_child(stamp)
		stamp.position = Vector2(14, 6)
		stamp.size = stamp.custom_minimum_size
		var back_mark: ReturnedMark = ReturnedMark.new()
		corner.add_child(back_mark)
		back_mark.position = Vector2(-10, 148)
		back_mark.size = Vector2(140, 44)
		if not _shown:
			Motion.thump(back_mark, 0.45)
		all.add_child(corner)
	centred(all, 560, 260)
