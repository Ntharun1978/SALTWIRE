extends GameScreen
## New Voyage, Continue if valid, Load, Settings, Credits.

func build() -> void:
	dim = 0.0
	var scene: Control = preload("res://scripts/ui/title_backdrop.gd").new()
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scene)
	Audio.set_layer("sea_loop", 0.7)
	Audio.set_region_music("title_loop", 0.6)
	var f: Rect2 = frame(16)
	var v: VBoxContainer = Ui.column(6)
	v.add_child(Ui.outline(Ui.label(Data.title(), 46, true, false)))
	v.add_child(Ui.outline(Ui.label(Data.tuning["project"]["subtitle"], 18, false, false)))
	var newest: int = SaveStore.newest_slot()
	if newest > 0:
		v.add_child(Ui.button(Data.text("continue"), App.continue_slot.bind(newest)))
		v.add_child(Ui.outline(Ui.label(SlotText.summary(newest), 13)))
	v.add_child(Ui.button(Data.text("new_voyage"), func() -> void: App.push_screen("voyage")))
	var h: HBoxContainer = Ui.row()
	for id: String in ["load", "settings", "credits"]:
		var b: Button = Ui.button(Data.text(id), func() -> void: App.push_screen(id))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(h)
	place(Ui.scroll(v), Rect2(f.position, Vector2(minf(330.0, f.size.x), f.size.y)))


func on_back() -> void:
	App.push_screen("confirm", {"text": Data.text("quit_ask"), "yes": Data.text("quit"), "action": App.quit_game})
