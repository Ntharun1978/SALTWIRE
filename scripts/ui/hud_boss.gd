class_name HudBoss
extends Control
## The boss: a name in small capitals, a bar with a mark where each part ends, and the time left while the clasp is open.

var _shown: float = 1.0
var _ghost: float = 1.0
var _wait: float = 0.0
var _open: float = 0.0
var _grow: float = 0.0
var _last: Array = []


func _process(delta: float) -> void:
	var boss: Node = App.world.boss if App.world != null else null
	if boss == null or not is_visible_in_tree():
		_grow = 0.0
		_shown = 1.0
		_ghost = 1.0
		return
	var share: float = clampf(boss.health / boss.max_health, 0.0, 1.0)
	if share < _shown - 0.004:
		_wait = 0.5
	_shown = share if Ui.calm() else lerpf(_shown, share, minf(1.0, delta * 14.0))
	_wait -= delta
	_ghost = maxf(_shown, _ghost if _wait > 0.0 else move_toward(_ghost, _shown, delta * 0.35))
	_grow = 1.0 if Ui.calm() else move_toward(_grow, 1.0, delta * 1.6)
	_open = move_toward(_open, 1.0 if boss.is_exposed() else 0.0, delta * 6.0)
	var left: float = boss.opening_left() if boss.is_exposed() else 0.0
	var now: Array = [snappedf(_shown, 0.002), snappedf(_ghost, 0.002), snappedf(_grow, 0.01), snappedf(_open, 0.05), snappedf(left, 0.005), boss.display_name(), Ui.px(10), Ui.strong(), size]
	if now != _last:
		_last = now
		queue_redraw()


func _draw() -> void:
	var boss: Node = App.world.boss if App.world != null else null
	if boss == null:
		return
	var s: Rect2 = App.safe_rect()
	var clear: float = HudVitals.middle_room(size.x / 2.0)
	var w: float = minf(360.0, minf(s.size.x * 0.40, clear - 24.0)) * (0.4 + 0.6 * ease(_grow, 0.3))
	var mid: float = size.x / 2.0
	var px: int = Ui.px(16)
	var f: Font = Ui.capitals(800)
	var room: float = minf(clear, 420.0)
	while px > 11 and f.get_string_size(boss.display_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	var base: float = 6.0 + px
	BandBox.wash(get_canvas_item(), Vector2(mid, base - px * 0.32), f.get_string_size(boss.display_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 30.0, px * 1.3, 0.45)
	_say(f, boss.display_name(), Vector2(mid, base), px, room)
	var bar: Rect2 = Rect2(mid - w / 2.0, base + 7, w, 11)
	var line: Color = Color.WHITE if Ui.strong() else Color(Ui.col("brass_light"), 0.8).lerp(Color.WHITE, _open)
	draw_style_box(Ui.box(Color(Ui.glass(), 0.85), 6, 0, line, 1), bar.grow(1.5))
	if _ghost > _shown + 0.004:
		draw_style_box(Ui.box(Color(Ui.ink(), 0.8), 4, 0), Rect2(bar.position + Vector2(1.5, 1.5), Vector2((w - 3) * _ghost, 8)))
	if _shown > 0.01:
		var fill: Rect2 = Rect2(bar.position + Vector2(1.5, 1.5), Vector2(maxf((w - 3) * _shown, 8), 8))
		draw_style_box(Ui.box(Ui.col("boss"), 4, 0), fill)
		draw_style_box(Ui.box(Color(1, 1, 1, 0.3), 1, 0), Rect2(fill.position + Vector2(3, 1.2), Vector2(maxf(fill.size.x - 6, 1), 2.4)))
	var c: Vector2 = Vector2(mid, bar.get_center().y)
	for mark: float in boss.bar_marks():
		_diamond(Vector2(bar.position.x + w * mark, c.y))
	for side: float in [-1.0, 1.0]:
		# A thread runs out from each end of the bar and finishes in a knot.
		var from: Vector2 = Vector2(mid + side * (w / 2.0 + 3), c.y)
		draw_line(from, from + Vector2(side * 14, 0), line, 1.4, true)
		draw_circle(from + Vector2(side * 16, 0), 2.6, line, true, -1.0, true)
	if _open > 0.02:
		_draw_opening(boss, bar.end.y + 7.0, w * 0.6, mid)


func _diamond(c: Vector2) -> void:
	for d: Array in [[8.5, Ui.col("night")], [6.5, Color.WHITE if Ui.strong() else Ui.col("brass_light")]]:
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d[0]), c + Vector2(d[0] * 0.75, 0), c + Vector2(0, d[0]), c + Vector2(-d[0] * 0.75, 0)]), d[1])


func _draw_opening(boss: Node, y: float, w: float, mid: float) -> void:
	## Two lines that shrink towards the clasp. Length, word and picture all say how long is left.
	var left: float = boss.opening_left() if boss.is_exposed() else 0.0
	var ink: Color = Color(Ui.ink(), _open)
	var word: String = Data.text("clasp_open")
	var f: Font = Ui.font(true)
	var px: int = Ui.px(14)
	var wide: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 28
	var box: Rect2 = Rect2(mid - wide / 2.0 - 8, y, wide + 16, px + 9)
	draw_style_box(Ui.box(Color(Ui.glass(), 0.85 * _open), 10, 0), box)
	draw_texture_rect(Ui.icon("clasp"), Rect2(box.position.x + 7, box.get_center().y - 9, 18, 18), false, ink)
	draw_string(f, Vector2(box.position.x + 31, box.get_center().y + px * 0.34), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	var low: float = box.end.y + 5.0
	draw_line(Vector2(mid - w / 2.0, low), Vector2(mid + w / 2.0, low), Color(Ui.col("night"), 0.6 * _open), 5.0, true)
	draw_line(Vector2(mid - w / 2.0 * left, low), Vector2(mid + w / 2.0 * left, low), ink, 3.0, true)


func _say(f: Font, text: String, at: Vector2, px: int, w: float) -> void:
	draw_string_outline(f, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_CENTER, w, px, 4, Color(0.03, 0.08, 0.12, 0.8))
	draw_string(f, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_CENTER, w, px, Ui.ink())
