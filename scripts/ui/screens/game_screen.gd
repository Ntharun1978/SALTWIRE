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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rebuild()
	Events.settings_changed.connect(_on_setting)
	get_viewport().size_changed.connect(rebuild)


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	if dim > 0.0:
		var shade: ColorRect = ColorRect.new()
		shade.color = Color(Ui.col("shade"), dim)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(shade)
	build()


func build() -> void:
	pass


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
		if not c.disabled and c.is_visible_in_tree():
			b = c
			break
	if b != null and b.is_inside_tree():
		b.grab_focus()


func place(c: Control, area: Rect2) -> void:
	add_child(c)
	c.position = area.position
	c.size = area.size


func frame(margin: float = 12.0) -> Rect2:
	var r: Rect2 = App.safe_rect()
	return Rect2(r.position.x, margin, r.size.x, r.size.y - margin * 2.0)


func centred(child: Control, width: float, height: float = 0.0) -> PanelContainer:
	## A panel in the middle of the safe area, scrolling if it does not fit.
	var f: Rect2 = frame()
	var w: float = minf(width, f.size.x)
	var h: float = f.size.y if height <= 0.0 else minf(height, f.size.y)
	var p: PanelContainer = Ui.panel(Ui.scroll(child))
	place(p, Rect2(f.position.x + (f.size.x - w) / 2.0, f.position.y + (f.size.y - h) / 2.0, w, h))
	return p


func header(text: String) -> HBoxContainer:
	var h: HBoxContainer = Ui.row()
	h.add_child(Ui.button(Data.text("back"), on_back))
	var l: Label = Ui.label(text, 22, true, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	return h
