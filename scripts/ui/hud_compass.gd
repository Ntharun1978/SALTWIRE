class_name HudCompass
extends Control
## A strip of compass card with the tracked letter on it, the distance, and the next step.
## The words show when they change and while Iri stands still, then make room for the view.

const SPAN: float = 1.05
const SHOW_S: float = 6.0

## True while a banner or a tall stack of notes needs the space under the compass.
var crowded: bool = false
var _goal: String = ""
var _words: float = 0.0
var _alpha: float = 0.0
var _last: Array = []


func _process(delta: float) -> void:
	var world: Node = App.world
	if world == null or world.player == null or not is_visible_in_tree():
		return
	var text: String = world.objective_text()
	if text != _goal:
		_goal = text
		_words = SHOW_S
	if world.player.idle_time > 2.5:
		_words = maxf(_words, 0.5)
	_words = maxf(_words - delta, 0.0)
	_alpha = move_toward(_alpha, 1.0 if (_words > 0.0 or Ui.strong()) and not crowded else 0.0, delta * 3.0)
	var at: Variant = world.tracked_point()
	var far: int = roundi(Geo.flat_distance(at, world.player.global_position)) if at is Vector3 else -1
	var turn: float = Geo.yaw_to(world.player.global_position, at) if at is Vector3 else 0.0
	var now: Array = [snappedf(world.camera_yaw(), 0.004), snappedf(turn, 0.004), far, snappedf(_alpha, 0.04), _goal, Ui.px(10), Ui.strong(), size]
	if now != _last:
		_last = now
		queue_redraw()


func _draw() -> void:
	var world: Node = App.world
	if world == null or world.player == null:
		return
	var s: Rect2 = App.safe_rect()
	var w: float = minf(300.0, HudVitals.middle_room(size.x / 2.0) / 1.12)
	var c: Vector2 = Vector2(size.x / 2.0, 20)
	var yaw: float = world.camera_yaw()
	_band(c, w)
	for i: int in 24:
		var off: float = wrapf(yaw + i * TAU / 24.0, -PI, PI)
		if absf(off) < SPAN and i % 6 != 0:
			var x: float = c.x + off / SPAN * w / 2.0
			var tall: float = 5.0 if i % 3 == 0 else 3.0
			draw_line(Vector2(x, c.y + 9 - tall), Vector2(x, c.y + 9), Color(Ui.ink(), 0.75 * _fade(off)), 1.2)
	for mark: Array in [["N", 0.0], ["W", PI / 2], ["S", PI], ["E", -PI / 2]]:
		_mark(c, w, wrapf(yaw - mark[1], -PI, PI), mark[0])
	var goal: Variant = world.tracked_point()
	if goal is Vector3:
		_draw_goal(c, w, wrapf(yaw - Geo.yaw_to(world.player.global_position, goal), -PI, PI))
		var d: int = roundi(Geo.flat_distance(goal, world.player.global_position))
		_say(Data.text("metres", [d]), Vector2(c.x, 34 + Ui.px(13)), 13, 1.0, Ui.font(true), 160.0)
	if _goal != "" and _alpha > 0.01:
		_say(_goal, Vector2(c.x, 40 + Ui.px(13) + Ui.px(17)), 16, _alpha, Ui.italic(600), minf(s.size.x * 0.5, 440.0))


func _fade(off: float) -> float:
	return clampf((1.0 - absf(off) / SPAN) * 3.0, 0.0, 1.0)


func _band(c: Vector2, w: float) -> void:
	## Dark in the middle and gone at the ends, so letters read over any sky.
	var tone: Color = Color(Ui.col("night"), 0.9 if Ui.strong() else 0.55)
	var none: Color = Color(tone, 0.0)
	var rid: RID = get_canvas_item()
	var line: Color = Color(Ui.col("brass_light"), 0.9)
	for side: float in [-1.0, 1.0]:
		var mid: float = c.x + side * w * 0.22
		var out: float = c.x + side * w * 0.56
		InkBox.quad(rid, Vector2(mid, c.y - 11), Vector2(mid, c.y + 11), Vector2(out, c.y + 11), Vector2(out, c.y - 11), tone, none)
		InkBox.quad(rid, Vector2(mid, c.y + 10), Vector2(mid, c.y + 11.2), Vector2(out, c.y + 11.2), Vector2(out, c.y + 10), line, Color(line, 0.0))
	draw_rect(Rect2(c.x - w * 0.22, c.y - 11, w * 0.44, 22), tone)
	draw_rect(Rect2(c.x - w * 0.22, c.y + 10, w * 0.44, 1.2), line)


func _mark(c: Vector2, w: float, off: float, text: String) -> void:
	if absf(off) < SPAN:
		var px: int = mini(Ui.px(15), 20)
		draw_string(Ui.serif(800), Vector2(c.x + off / SPAN * w / 2.0 - 15, c.y + px * 0.28), text, HORIZONTAL_ALIGNMENT_CENTER, 30, px, Color(Ui.ink(), _fade(off)))


func _draw_goal(c: Vector2, w: float, off: float) -> void:
	var x: float = c.x + clampf(off, -SPAN, SPAN) / SPAN * (w / 2.0)
	var at: Vector2 = Vector2(x, c.y)
	var tone: Color = Color.WHITE if Ui.strong() else Ui.col("focus")
	draw_circle(at, 11.5, Color(Ui.col("night"), 0.85), true, -1.0, true)
	draw_arc(at, 11.0, 0, TAU, 28, tone, 1.8, true)
	draw_texture_rect(Ui.icon("letters"), Rect2(at - Vector2(7, 7), Vector2(14, 14)), false, tone)
	if absf(off) > SPAN:
		# Behind or beside the view: a pointer on the outside says which way to turn.
		var side: float = signf(off)
		var tip: Vector2 = at + Vector2(side * 21, 0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 6, -5), tip + Vector2(-side * 6, 5)]), tone)


func _say(text: String, at: Vector2, base: float, a: float, f: Font, w: float) -> void:
	var px: int = Ui.px(base)
	var from: Vector2 = at - Vector2(w / 2.0, 0)
	var box: Vector2 = f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, w, px, 2)
	BandBox.wash(get_canvas_item(), Vector2(at.x, at.y - f.get_ascent(px) + box.y / 2.0), box.x + 24.0, box.y + 2.0, 0.42 * a)
	draw_multiline_string_outline(f, from, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, 2, 4, Color(0.03, 0.08, 0.12, 0.8 * a))
	draw_multiline_string(f, from, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, 2, Color(Ui.ink(), a))
