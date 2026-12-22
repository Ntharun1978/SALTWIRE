extends GameScreen
## Drag touch controls to new places, or reset them.

var _logic: TouchLogic = TouchLogic.new()
var _held: String = ""
var _grab: Vector2 = Vector2.ZERO


func build() -> void:
	dim = 0.7
	mouse_filter = Control.MOUSE_FILTER_STOP
	_logic.rebuild(get_viewport_rect().size, App.safe_rect())
	var v: VBoxContainer = Ui.column()
	v.add_child(header(Data.text("move_buttons")))
	v.add_child(Ui.button(Data.text("reset"), func() -> void:
		Settings.set_value("hud_offsets", {})
		rebuild.call_deferred()))
	var f: Rect2 = frame()
	place(v, Rect2(f.get_center().x - 130, 12, 260, 110))
	queue_redraw()


func _draw() -> void:
	for id: String in _logic.layout:
		var c: Dictionary = _logic.layout[id]
		draw_circle(c["centre"], c["diameter"] / 2.0, Color(Ui.col("button"), 0.9))
		draw_arc(c["centre"], c["diameter"] / 2.0, 0, TAU, 40, Ui.col("focus") if id == _held else Ui.ink(), 2.0, true)
		draw_string(Ui.font(true), c["centre"] + Vector2(-40, 5), Data.text("act_" + id), HORIZONTAL_ALIGNMENT_CENTER, 80, Ui.px(12), Ui.ink())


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
		queue_redraw()
