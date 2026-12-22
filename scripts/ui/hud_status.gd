extends Control
## The top edge: vitals on the left, compass or boss in the middle, chart and pause on the right.

var _chart: Button
var _pause: Button
var _vitals: HudVitals
var _compass: HudCompass
var _boss: HudBoss
var _hint: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals = HudVitals.new()
	_compass = HudCompass.new()
	_boss = HudBoss.new()
	for c: Control in [_vitals, _compass, _boss]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(c)
	_build()
	Events.settings_changed.connect(func(key: String) -> void:
		if key in ["text_size", "high_contrast"]:
			_build())


func _build() -> void:
	for old: Control in [_chart, _pause, _hint]:
		if old != null:
			old.queue_free()
	_chart = Ui.icon_button("chart", func() -> void: App.push_screen("chart"), "glass")
	_pause = Ui.icon_button("pause", func() -> void: App.push_screen("pause"), "glass")
	for b: Button in [_chart, _pause]:
		b.focus_mode = Control.FOCUS_NONE
		add_child(b)
	_hint = PanelContainer.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override("panel", InkBox.plate(8))
	_hint.add_child(Ui.light(Ui.label(Data.text("thread_hint"), 14, true, false)))
	_hint.visible = false
	add_child(_hint)


func _process(_delta: float) -> void:
	var s: Rect2 = App.safe_rect()
	_pause.position = Vector2(s.end.x - 50, 8)
	_chart.position = Vector2(s.end.x - 106, 8)
	_pause.size = Vector2(48, 48)
	_chart.size = Vector2(48, 48)
	if App.world == null or App.world.player == null:
		return
	_compass.visible = App.world.boss == null
	_boss.visible = App.world.boss != null
	_hint.visible = App.world.player.thread.is_previewing() and not Settings.get_value("tap_to_cycle")
	if _hint.visible:
		_hint.size = _hint.get_combined_minimum_size()
		_hint.position = Vector2((size.x - _hint.size.x) / 2.0, size.y * 0.74 - _hint.size.y)
