extends GameScreen
## Everything said this session.

func build() -> void:
	dim = 0.6
	var v: VBoxContainer = Ui.column(8)
	if Dialogue.log_lines.is_empty():
		v.add_child(Ui.centre(Ui.note(Data.text("log_empty"), 17)))
	var scene: String = ""
	var speaker: String = ""
	for line: Dictionary in Dialogue.log_lines:
		if scene != "" and line["scene"] != scene:
			v.add_child(ThreadRule.make(0.5))
			speaker = ""
		scene = line["scene"]
		v.add_child(_line(line["who"], line["text"], line["who"] != speaker))
		speaker = line["who"]
	centred(v, 620, 0, header(Data.text("log")))
	_to_end.call_deferred(v)


func _line(who: String, text: String, named: bool) -> Control:
	if who == "Caption":
		return Ui.centre(Ui.note(text, 15))
	var h: HBoxContainer = Ui.row(12)
	var face: Control = Portrait.make(who, 44) if named else Ui.gap(1)
	face.custom_minimum_size.x = 36
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(face)
	var words: VBoxContainer = Ui.column(0)
	if named:
		words.add_child(Ui._label(who, Ui.capitals(), 14, Ui.pen_soft(), true))
	words.add_child(Ui._label(text, Ui.serif(500), 16.5, Ui.pen(), true))
	h.add_child(Ui.grow(words))
	return h


func _to_end(v: Control) -> void:
	## The newest words are at the bottom, so the log opens there.
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(v) and v.is_inside_tree():
		var s: ScrollContainer = v.get_parent().get_parent()
		s.scroll_vertical = int(s.get_v_scroll_bar().max_value)
