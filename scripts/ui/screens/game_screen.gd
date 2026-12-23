class_name GameScreen
extends Control
## Base for every full-screen layer. Back closes one screen.

var screen_id: String = ""
var args: Dictionary = {}
var pauses: bool = true
## An overlay leaves the layer beneath it visible.
var overlay: bool = false
var dim: float = 0.55
var body: Control
## True after the first build. Entrances play only once.
var _shown: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rebuild()
	_shown = true
	Events.settings_changed.connect(_on_setting)
	get_viewport().size_changed.connect(rebuild)


func rebuild() -> void:
	var at: Array = _remember()
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	if App.world == null and not overlay and screen_id != "title":
		_harbour()
	if dim > 0.0:
		add_child(Shade.make(dim))
	build()
	if _shown:
		_restore.call_deferred(at)


func build() -> void:
	pass


func _harbour() -> void:
	## Menus opened from the title keep the harbour behind them.
	var scene: Control = preload("res://scripts/ui/title_backdrop.gd").new()
	scene.still = true
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scene)


func _remember() -> Array:
	## Which control had focus and how far each list was scrolled, so a rebuild feels like a change in place.
	var focus: int = -1
	var spots: Array[int] = []
	if is_inside_tree():
		focus = _stops().find(get_viewport().gui_get_focus_owner())
	for s: Node in find_children("*", "ScrollContainer", true, false):
		spots.append(s.scroll_vertical)
	return [focus, spots]


func _restore(at: Array) -> void:
	if not is_inside_tree():
		return
	var lists: Array[Node] = find_children("*", "ScrollContainer", true, false)
	if lists.size() == at[1].size():
		for i: int in lists.size():
			lists[i].scroll_vertical = at[1][i]
	var stops: Array[Control] = _stops()
	if at[0] >= 0 and at[0] < stops.size() and App.router.mode != "touch":
		stops[at[0]].grab_focus()


func _stops() -> Array[Control]:
	var out: Array[Control] = []
	for c: Node in find_children("*", "Control", true, false):
		if c.focus_mode == Control.FOCUS_ALL:
			out.append(c)
	return out


func _on_setting(key: String) -> void:
	if key in ["text_size", "high_contrast"]:
		rebuild.call_deferred()


func on_back() -> void:
	Audio.play("ui_back")
	App.pop_screen()


func closing() -> void:
	pass


func focus_first() -> void:
	if App.router.mode == "touch":
		return
	var b: Control = find_next_valid_focus()
	for c: Node in find_children("*", "Button", true, false):
		if not c.disabled and c.is_visible_in_tree() and not c.has_meta("back"):
			b = c
			break
	if b != null and b.is_inside_tree():
		b.grab_focus()


func place(c: Control, area: Rect2) -> void:
	add_child(c)
	c.position = area.position
	c.size = area.size
	if not _shown:
		Motion.enter(c, 0, Vector2(0, 18))


func frame(margin: float = 12.0) -> Rect2:
	var r: Rect2 = App.safe_rect()
	return Rect2(r.position.x, margin, r.size.x, r.size.y - margin * 2.0)


func narrow(width: float = 600.0) -> bool:
	## True when two columns would be cramped for this screen and text size.
	return frame().size.x / float(Settings.get_value("text_size")) < width


func centred(child: Control, width: float, height: float = 0.0, header_row: Control = null) -> PanelContainer:
	## A letter in the middle of the safe area. Without a height it is as tall as its words, and scrolls if they do not fit.
	var f: Rect2 = frame()
	var w: float = minf(width * lerpf(1.0, float(Settings.get_value("text_size")), 0.7), f.size.x)
	var inner: Control = Ui.scroll(child)
	if header_row != null:
		var v: VBoxContainer = Ui.column(6)
		v.add_child(header_row)
		v.add_child(inner)
		inner = v
	var p: PanelContainer = Ui.panel(inner)
	var h: float = f.size.y if height <= 0.0 else minf(height, f.size.y)
	place(p, Rect2(f.position.x + (f.size.x - w) / 2.0, f.position.y + (f.size.y - h) / 2.0, w, h))
	if height > 0.0:
		# Wrapped words only know their height once they have a width, so the letter fits itself again when they settle.
		child.minimum_size_changed.connect(_fit_height.bind(p, child, f))
		_fit_height.call_deferred(p, child, f)
	return p


func _fit_height(p: PanelContainer, child: Control, f: Rect2) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	var spare: float = p.get_combined_minimum_size().y - child.get_parent().get_parent().get_combined_minimum_size().y
	var h: float = minf(child.get_combined_minimum_size().y + 8.0 + spare, f.size.y)
	p.size.y = h
	p.position.y = f.position.y + (f.size.y - h) / 2.0


func header(text: String) -> HBoxContainer:
	var h: HBoxContainer = Ui.row(4)
	var b: Button = Ui.icon_button("back", on_back)
	b.tooltip_text = Data.text("back")
	b.set_meta("back", true)
	h.add_child(b)
	var l: Label = Ui.title(text, 24, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	h.add_child(ThreadRule.make(0.72))
	h.add_child(Ui.gap(1))
	return h
