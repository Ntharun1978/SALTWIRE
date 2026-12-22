extends GameScreen
## New Voyage, Continue if valid, Load, Settings, Credits.

func build() -> void:
	dim = 0.0
	var scene: Control = preload("res://scripts/ui/title_backdrop.gd").new()
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scene)
	var fade: Control = Control.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.draw.connect(_draw_fade.bind(fade))
	add_child(fade)
	Audio.set_layer("sea_loop", 0.7)
	Audio.set_region_music("title_loop", 0.6)
	var f: Rect2 = frame(14)
	var short: bool = f.size.y < 340.0
	var v: VBoxContainer = Ui.column(8)
	v.add_child(Logo.make(minf(330.0, f.size.x), 52.0 if short else 66.0))
	v.add_child(Ui.gap(0 if short else 6))
	var newest: int = SaveStore.newest_slot()
	if newest > 0:
		v.add_child(_continue(newest))
	v.add_child(Ui.button(Data.text("new_voyage"), func() -> void: App.push_screen("voyage"), 17, "main" if newest == 0 else "paper", "voyage"))
	var h: HBoxContainer = Ui.row(8)
	for id: String in ["load", "settings", "credits"]:
		var b: Button = Ui.button(Data.text(id), func() -> void: App.push_screen(id), 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_slim(b)
		h.add_child(b)
	v.add_child(h)
	var wide: float = minf(340.0 * lerpf(1.0, float(Settings.get_value("text_size")), 0.6), f.size.x)
	var s: ScrollContainer = Ui.scroll(v)
	add_child(s)
	s.position = f.position
	s.size = Vector2(wide, f.size.y)
	if not _shown:
		Motion.stagger(v, 1, Vector2(-18, 0))


func _slim(b: Button) -> void:
	## Three words share one row, so the plates give up some of their side margin.
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var box: StyleBox = b.get_theme_stylebox(state)
		box.content_margin_left = 6.0
		box.content_margin_right = 6.0


func _continue(slot: int) -> Control:
	var s: Dictionary = SaveStore.peek(slot)
	var h: HBoxContainer = Ui.row(12)
	h.add_child(StampView.make("stamp_" + str(s["region"]), Ui.region_ink(s["region"]), 50))
	var words: VBoxContainer = Ui.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Ui.light(Ui.title(Data.text("continue"), 21)))
	words.add_child(Ui.light(Ui.label("%s · %s" % [Data.text("region_" + str(s["region"])), SlotText.goal(s)], 13.5)))
	words.add_child(Ui.light(Ui.label(Data.text("slot_time", [slot, SlotText.clock(s["playtime_s"])]), 13.5)))
	h.add_child(words)
	return CardButton.make(h, App.continue_slot.bind(slot), 10, "main")


func _draw_fade(on: Control) -> void:
	## A dusk shadow on the left keeps the words readable over any sky.
	var tone: Color = Ui.col("night")
	var w: float = on.size.x
	InkBox.quad(on.get_canvas_item(), Vector2.ZERO, Vector2(0, on.size.y), Vector2(w * 0.62, on.size.y), Vector2(w * 0.62, 0), Color(tone, 0.86 if not Ui.strong() else 1.0), Color(tone, 0.0))


func on_back() -> void:
	App.push_screen("confirm", {"text": Data.text("quit_ask"), "yes": Data.text("quit"), "action": App.quit_game})
