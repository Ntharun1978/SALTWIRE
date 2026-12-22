extends Control
## Draws the touch controls and feeds fingers to TouchLogic.

const LABELS: Array[String] = ["strike", "dodge", "thread", "step", "heal", "swap"]

var logic: TouchLogic = TouchLogic.new()
var _press: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rebuild()
	resized.connect(_rebuild)
	Events.settings_changed.connect(func(_k: String) -> void: _rebuild())
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			logic.cancel_all())


func _rebuild() -> void:
	logic.cancel_all()
	logic.rebuild(get_viewport_rect().size, App.safe_rect())


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		logic.cancel_all()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _on_top_buttons(event.position):
				return
			var role: String = logic.press(event.index, event.position)
			if role in LABELS and Settings.get_value("haptics"):
				Input.vibrate_handheld(12)
		else:
			logic.release(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag:
		logic.drag(event.index, event.position)


func _on_top_buttons(p: Vector2) -> bool:
	var s: Rect2 = App.safe_rect()
	return p.y < 60.0 and p.x > s.end.x - 112.0


func _process(delta: float) -> void:
	var player: Node = App.world.player if App.world != null else null
	if player != null:
		logic.hidden["heal"] = not player.show_heal()
		logic.hidden["swap"] = player.skiff != null or player.combat.owned().size() < 2
	for id: String in LABELS:
		var down: float = 1.0 if Input.is_action_pressed(id) else 0.0
		_press[id] = move_toward(_press.get(id, 0.0), down, delta * 9.0)
	queue_redraw()


func _draw() -> void:
	if App.world == null or App.world.player == null:
		return
	var touch_on: bool = App.router.mode == "touch"
	var a: float = Settings.get_value("button_opacity")
	var ink: Color = Color(Ui.ink(), a)
	var fill: Color = Color(Ui.col("button"), a * 0.62)
	if touch_on:
		var m: Dictionary = logic.layout["move"]
		var r: float = m["diameter"] / 2.0
		draw_circle(logic.stick_centre, r, Color(fill, a * 0.35))
		draw_arc(logic.stick_centre, r, 0, TAU, 48, Color(ink, a * 0.55), 2.0, true)
		draw_circle(logic.stick_centre + logic.stick * r * 0.7, r * 0.38, Color(ink, a * 0.6))
	var player: Node = App.world.player
	for id: String in LABELS:
		if logic.hidden.get(id, false):
			continue
		if not touch_on and id != "step" and id != "thread":
			continue
		var c: Dictionary = logic.layout[id]
		var p: float = _press.get(id, 0.0)
		var rad: float = c["diameter"] / 2.0 * (1.0 - 0.08 * p)
		var text: String = player.label_for(id)
		if not touch_on and text == "":
			continue
		var live: bool = player.is_action_live(id)
		draw_circle(c["centre"], rad, fill.lightened(0.35 * p))
		draw_arc(c["centre"], rad, 0, TAU, 40, Ui.col("focus") if live else Color(ink, a * 0.7), 3.0 if live else 1.5, true)
		_icon(id, c["centre"] - Vector2(0, 5), rad * 0.42, ink, player)
		var size_px: int = Ui.px(11)
		draw_string_outline(Ui.font(true), c["centre"] + Vector2(-46, rad * 0.62 + 2), text, HORIZONTAL_ALIGNMENT_CENTER, 92, size_px, 4, Color(0, 0, 0, 0.6 * a))
		draw_string(Ui.font(true), c["centre"] + Vector2(-46, rad * 0.62 + 2), text, HORIZONTAL_ALIGNMENT_CENTER, 92, size_px, ink)


func _icon(id: String, c: Vector2, r: float, ink: Color, player: Node) -> void:
	match id:
		"strike":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(0, -r * 0.35), c + Vector2(r, 0), c + Vector2(0, r * 0.35)]), ink)
			draw_line(c + Vector2(-r * 0.5, 0), c + Vector2(r * 0.5, 0), Ui.col("button"), 2.0)
		"dodge":
			for i: int in 2:
				var x: float = -r * 0.6 + i * r * 0.7
				draw_polyline(PackedVector2Array([c + Vector2(x, -r * 0.6), c + Vector2(x + r * 0.6, 0), c + Vector2(x, r * 0.6)]), ink, 2.5, true)
		"thread":
			draw_arc(c + Vector2(-r * 0.6, 0), r * 0.42, 0, TAU, 20, ink, 2.5, true)
			draw_arc(c + Vector2(r * 0.6, 0), r * 0.42, 0, TAU, 20, ink, 2.5, true)
			draw_line(c + Vector2(-r * 0.2, 0), c + Vector2(r * 0.2, 0), ink, 2.5)
		"step":
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.7, r * 0.3), c + Vector2(0, -r * 0.6), c + Vector2(r * 0.7, r * 0.3)]), ink, 3.0, true)
		"swap": _weapon_icon(player.combat.weapon(), c, r, ink)
		"heal":
			draw_circle(c + Vector2(0, r * 0.15), r * 0.55, ink)
			draw_rect(Rect2(c + Vector2(-r * 0.2, -r * 0.8), Vector2(r * 0.4, r * 0.6)), ink)
			draw_string(Ui.font(true), c + Vector2(-10, r * 0.15 + 5), str(player.flasks), HORIZONTAL_ALIGNMENT_CENTER, 20, Ui.px(13), Ui.col("button"))


func _weapon_icon(id: String, c: Vector2, r: float, ink: Color) -> void:
	match id:
		"shuttle":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(0, -r * 0.4), c + Vector2(r, 0), c + Vector2(0, r * 0.4)]), ink)
		"needles":
			for s: float in [-1.0, 1.0]:
				draw_line(c + Vector2(-r * 0.7 * s, r * 0.8), c + Vector2(r * 0.7 * s, -r * 0.8), ink, 3.0, true)
				draw_arc(c + Vector2(-r * 0.7 * s, r * 0.8), r * 0.2, 0, TAU, 12, ink, 2.0, true)
		"spool":
			draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.9), Vector2(r * 1.6, r * 0.4)), ink)
			draw_rect(Rect2(c + Vector2(-r * 0.8, r * 0.5), Vector2(r * 1.6, r * 0.4)), ink)
			draw_rect(Rect2(c + Vector2(-r * 0.45, -r * 0.5), Vector2(r * 0.9, r)), Color(ink, ink.a * 0.7))
