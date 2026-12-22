extends Control
## Health, dodge pips, compass or boss health, and the chart and pause buttons.

var _shown_health: float = 0.0
var _boss_shown: float = 1.0
var _chart: Button
var _pause: Button
var _icons: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chart = Ui.button("", func() -> void: App.push_screen("chart"))
	_pause = Ui.button("", func() -> void: App.push_screen("pause"))
	for b: Button in [_chart, _pause]:
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = ""
		add_child(b)
	var icons: Control = Control.new()
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icons.draw.connect(_draw_icons.bind(icons))
	add_child(icons)
	_icons = icons


func _process(delta: float) -> void:
	var s: Rect2 = App.safe_rect()
	_pause.position = Vector2(s.end.x - 50, 8)
	_chart.position = Vector2(s.end.x - 106, 8)
	_pause.size = Vector2(48, 48)
	_chart.size = Vector2(48, 48)
	var player: Node = App.world.player if App.world != null else null
	if player != null:
		_shown_health = lerpf(_shown_health, player.health, minf(1.0, delta * 8.0))
	queue_redraw()
	_icons.queue_redraw()


func _draw() -> void:
	var world: Node = App.world
	if world == null or world.player == null:
		return
	var s: Rect2 = App.safe_rect()
	var player: Node = world.player
	var full: float = QuestBook.max_health()
	var at: Vector2 = Vector2(s.position.x + 4, 14)
	var w: float = 130.0 * full / 100.0
	draw_style_box(Ui.box(Color(0.03, 0.08, 0.12, 0.7), 6, 0), Rect2(at, Vector2(w + 6, 16)))
	if _shown_health > 0.5:
		draw_style_box(Ui.box(Ui.col("health"), 4, 0), Rect2(at + Vector2(3, 3), Vector2(w * _shown_health / full, 10)))
	for i: int in player.max_dodges():
		var c: Vector2 = at + Vector2(9 + i * 20, 28)
		draw_circle(c, 6, Color(0.03, 0.08, 0.12, 0.7))
		var fill: float = clampf(player.dodge_charge - i, 0.0, 1.0)
		if fill >= 1.0:
			draw_circle(c, 4.5, Ui.ink())
		elif fill > 0.0:
			draw_arc(c, 4, -PI / 2, -PI / 2 + TAU * fill, 16, Ui.ink(), 2.0, true)
	if world.boss != null:
		_draw_boss(world.boss, s)
	else:
		_draw_compass(world, player, s)


func _draw_icons(on: Control) -> void:
	var ink: Color = Ui.ink()
	var c: Vector2 = _chart.position + Vector2(24, 24)
	for i: int in 3:
		var x: float = -11.0 + i * 7.5
		var skew: float = 3.0 if i % 2 == 0 else -3.0
		on.draw_polyline(PackedVector2Array([c + Vector2(x, -8 + skew), c + Vector2(x + 7.5, -8 - skew), c + Vector2(x + 7.5, 8 - skew), c + Vector2(x, 8 + skew), c + Vector2(x, -8 + skew)]), ink, 2.0, true)
	var p: Vector2 = _pause.position + Vector2(24, 24)
	on.draw_rect(Rect2(p + Vector2(-8, -9), Vector2(5, 18)), ink)
	on.draw_rect(Rect2(p + Vector2(3, -9), Vector2(5, 18)), ink)


func _draw_boss(boss: Node, s: Rect2) -> void:
	var w: float = minf(320.0, s.size.x * 0.42)
	var at: Vector2 = Vector2(size.x / 2.0 - w / 2.0, 30)
	_text(boss.display_name(), Vector2(size.x / 2.0, 24), 15)
	var share: float = boss.health / boss.max_health
	_boss_shown = lerpf(_boss_shown, share, 0.2)
	draw_style_box(Ui.box(Color(0.03, 0.08, 0.12, 0.75), 6, 0), Rect2(at, Vector2(w, 14)))
	if _boss_shown > 0.01:
		draw_style_box(Ui.box(Ui.col("boss"), 4, 0), Rect2(at + Vector2(3, 3), Vector2((w - 6) * _boss_shown, 8)))
	var mid: float = at.x + w / 2.0
	for share_at: float in boss.bar_marks():
		draw_line(at + Vector2(w * share_at, 0), at + Vector2(w * share_at, 14), Ui.ink(), 2.0)
	if boss.is_exposed():
		draw_arc(Vector2(mid, at.y + 28), 8, -PI / 2, -PI / 2 + TAU * boss.opening_left(), 24, Ui.ink(), 3.0, true)
		_text(Data.text("clasp_open"), Vector2(mid + 52, at.y + 33), 12)


func _draw_compass(world: Node, player: Node, s: Rect2) -> void:
	var w: float = minf(260.0, s.size.x * 0.36)
	var c: Vector2 = Vector2(size.x / 2.0, 22)
	draw_style_box(Ui.box(Color(0.03, 0.08, 0.12, 0.5), 10, 0), Rect2(c - Vector2(w / 2.0, 12), Vector2(w, 24)))
	var yaw: float = world.camera_yaw()
	for mark: Array in [["N", 0.0], ["W", PI / 2], ["S", PI], ["E", -PI / 2]]:
		_mark(c, w, wrapf(yaw - mark[1], -PI, PI), mark[0], Color(Ui.ink(), 0.7))
	var goal: Variant = world.tracked_point()
	if goal is Vector3:
		var d: float = Geo.flat_distance(goal, player.global_position)
		var off: float = clampf(wrapf(yaw - Geo.yaw_to(player.global_position, goal), -PI, PI), -1.05, 1.05)
		var x: float = c.x + off / 1.05 * (w / 2.0 - 10.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, c.y - 9), Vector2(x + 6, c.y), Vector2(x, c.y + 9), Vector2(x - 6, c.y)]), Ui.col("focus"))
		_text(Data.text("metres", [roundi(d)]), Vector2(c.x, 48), 13)
	if world.objective_text() != "":
		_text(world.objective_text(), Vector2(c.x, 64), 13)


func _mark(c: Vector2, w: float, off: float, text: String, tone: Color) -> void:
	if absf(off) < 1.0:
		draw_string(Ui.font(true), Vector2(c.x + off / 1.05 * (w / 2.0) - 10, c.y + 5), text, HORIZONTAL_ALIGNMENT_CENTER, 20, Ui.px(13), tone)


func _text(text: String, at: Vector2, base: float) -> void:
	var w: float = 380.0
	draw_string_outline(Ui.font(true), at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_CENTER, w, Ui.px(base), 5, Color(0.03, 0.08, 0.12, 0.85))
	draw_string(Ui.font(true), at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_CENTER, w, Ui.px(base), Ui.ink())
