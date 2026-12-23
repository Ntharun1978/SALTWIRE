extends Control
## The top edge: vitals on the left, compass or boss in the middle, chart and pause on the right.

var _chart: Button
var _pause: Button
var _vitals: HudVitals
var compass: HudCompass
var _boss: HudBoss
var _hint: PanelContainer
var _way: Button
var corner: CornerMap
## The touch controls that are on screen, for the corner map to keep clear of. The HUD fills it in.
var controls: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals = HudVitals.new()
	compass = HudCompass.new()
	_boss = HudBoss.new()
	for c: Control in [_vitals, compass, _boss]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(c)
	corner = CornerMap.new()
	add_child(corner)
	_build()
	Events.settings_changed.connect(func(key: String) -> void:
		if key in ["text_size", "high_contrast"]:
			_build())


func _build() -> void:
	for old: Control in [_chart, _pause, _hint, _way]:
		if old != null:
			old.queue_free()
	_chart = Ui.icon_button("chart", func() -> void: App.push_screen("chart"), "glass")
	_pause = Ui.icon_button("pause", func() -> void: App.push_screen("pause"), "glass")
	_way = Button.new()
	_way.flat = true
	_way.tooltip_text = Data.text("show_way")
	for state: String in ["normal", "hover", "pressed"]:
		_way.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_way.pressed.connect(func() -> void: App.world.nav.show_way())
	for b: Button in [_chart, _pause, _way]:
		b.focus_mode = Control.FOCUS_NONE
		add_child(b)
	_hint = PanelContainer.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override("panel", InkBox.plate(8))
	_hint.add_child(Ui.light(Ui.label(Data.text("thread_hint"), 14, true, false)))
	_hint.visible = false
	add_child(_hint)


func holds(p: Vector2) -> bool:
	## True where a finger belongs to the top edge and not to the camera or the stick.
	var s: Rect2 = App.safe_rect()
	if p.y < 60.0 and p.x > s.end.x - 112.0:
		return true
	if _way.visible and _way.get_rect().has_point(p):
		return true
	return corner.visible and p.distance_to(corner.position + corner.size / 2.0) < corner.size.x / 2.0 + 2.0


func _process(delta: float) -> void:
	var s: Rect2 = App.safe_rect()
	_pause.position = Vector2(s.end.x - 50, 8)
	_chart.position = Vector2(s.end.x - 106, 8)
	_pause.size = Vector2(48, 48)
	_chart.size = Vector2(48, 48)
	if App.world == null or App.world.player == null:
		return
	compass.visible = App.world.boss == null
	_boss.visible = App.world.boss != null
	_way.visible = compass.visible
	_way.position = HudCompass.tap_zone(size).position
	_way.size = HudCompass.tap_zone(size).size
	corner.refresh(delta, controls, compass.words_box)
	_hint.visible = App.world.player.thread.is_previewing() and not Settings.get_value("tap_to_cycle")
	if _hint.visible:
		_hint.size = _hint.get_combined_minimum_size()
		_hint.position = Vector2((size.x - _hint.size.x) / 2.0, size.y * 0.74 - _hint.size.y)
