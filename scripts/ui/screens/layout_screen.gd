extends GameScreen
## Drag touch controls to new places, or reset them.

const ICONS: Dictionary = {"strike": "shuttle", "dodge": "dodge", "thread": "thread", "step": "step", "heal": "heal", "swap": "swap"}

var _logic: TouchLogic = TouchLogic.new()
var _held: String = ""
var _grab: Vector2 = Vector2.ZERO
var _face: Control


func build() -> void:
	dim = 0.72
	mouse_filter = Control.MOUSE_FILTER_STOP
	_logic.rebuild(get_viewport_rect().size, App.safe_rect())
	for c: Node in get_children():
		if c is Shade:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.draw.connect(_draw_face)
	add_child(_face)
	var v: VBoxContainer = Ui.column(2)
	var top: HBoxContainer = Ui.row(4)
	var out: Button = Ui.icon_button("back", on_back)
	out.set_meta("back", true)
	top.add_child(out)
	var l: Label = Ui.title(Data.text("move_buttons"), 19)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(Ui.grow(l))
	v.add_child(top)
	v.add_child(Ui.label(Data.text("layout_help"), 14))
	v.add_child(Ui.button(Data.text("reset"), func() -> void:
		Settings.set_value("hud_offsets", {})
		rebuild.call_deferred(), 15, "paper", "reset"))
	var p: PanelContainer = Ui.panel(v)
	p.add_theme_stylebox_override("panel", InkBox.sheet(12))
	add_child(p)
	var f: Rect2 = App.safe_rect()
	var w: float = minf(236.0 * lerpf(1.0, float(Settings.get_value("text_size")), 0.6), f.size.x * 0.44)
	p.custom_minimum_size.x = w
	p.size = Vector2(w, 0)
	# Wrapped text knows its height only after the first layout, so the sheet shrinks to fit then.
	p.minimum_size_changed.connect(func() -> void: p.set_deferred("size", Vector2(w, 0)))
	p.position = Vector2(f.get_center().x - w / 2.0 - f.size.x * 0.02 * (1.0 if not Settings.get_value("left_handed") else -1.0), 8)


func _draw_face() -> void:
	## A squared chart under the controls, and the safe edge they stay inside.
	var f: Rect2 = App.safe_rect()
	var line: Color = Color(Ui.ink(), 0.10)
	for i: int in range(1, int(size.x / 32.0) + 1):
		_face.draw_line(Vector2(i * 32, 0), Vector2(i * 32, size.y), line, 1.0)
	for i: int in range(1, int(size.y / 32.0) + 1):
		_face.draw_line(Vector2(0, i * 32), Vector2(size.x, i * 32), line, 1.0)
	_face.draw_rect(f.grow(-1.5), Color(Ui.col("brass_light"), 0.6), false, 1.5)
	var a: float = Settings.get_value("button_opacity")
	for id: String in _logic.layout:
		var c: Dictionary = _logic.layout[id]
		if id == "move":
			TouchPaint.stick(_face, c["centre"], c["diameter"] / 2.0, Vector2.ZERO, 1.0 if id == _held else a)
			continue
		TouchPaint.button(_face, c["centre"], c["diameter"] / 2.0, ICONS[id], Data.text("act_" + id), 1.0 if id == _held else a, 0.0, id == _held, id == "strike")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for id: String in _logic.layout:
				if event.position.distance_to(_logic.layout[id]["centre"]) <= _logic.layout[id]["diameter"] / 2.0:
					_held = id
					_grab = event.position
		elif _held != "":
			var all: Dictionary = Settings.get_value("hud_offsets").duplicate(true)
			var o: Array = all.get(_held, [0.0, 0.0])
			var d: Vector2 = event.position - _grab
			all[_held] = [o[0] + d.x, o[1] + d.y]
			_held = ""
			Settings.set_value("hud_offsets", all)
			rebuild.call_deferred()
	elif event is InputEventMouseMotion and _held != "":
		_logic.layout[_held]["centre"] = event.position
		_face.queue_redraw()
