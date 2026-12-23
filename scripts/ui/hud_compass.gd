class_name HudCompass
extends Control
## A strip of compass card with the tracked letter on it, the distance, and the next step.
## The words show when they change and while Iri stands still, then make room for the view.

const SPAN: float = 1.05
const SHOW_S: float = 6.0

## True while a banner or a tall stack of notes needs the space under the compass.
var crowded: bool = false
## Where the words of the next step stand right now. Empty while they are hidden.
var words_box: Rect2 = Rect2()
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
	var at: Variant = world.nav.aim()
	var turn: float = Geo.yaw_to(world.player.global_position, at) if at is Vector3 else 0.0
	var now: Array = [world.nav.is_bend(), snappedf(world.camera_yaw(), 0.004), snappedf(turn, 0.004), roundi(world.nav.left_m()), snappedf(_alpha, 0.04), _goal, Ui.px(10), Ui.strong(), size]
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
			HudInk.block(get_canvas_item(), Rect2(x - 0.6, c.y + 9 - tall, 1.2, tall), Color(Ui.ink(), 0.75 * _fade(off)))
	var goal: Variant = world.nav.aim()
	var goal_off: float = wrapf(yaw - Geo.yaw_to(world.player.global_position, goal), -PI, PI) if goal is Vector3 else INF
	if goal is Vector3:
		_draw_goal(c, w, goal_off)
	for mark: Array in [["N", 0.0], ["W", PI / 2], ["S", PI], ["E", -PI / 2]]:
		var off: float = wrapf(yaw - mark[1], -PI, PI)
		# The tracked letter covers a compass point that it sits on.
		if absf(clampf(goal_off, -SPAN, SPAN) - off) / SPAN * w / 2.0 > 15.0:
			_mark(c, w, off, mark[0])
	if goal is Vector3:
		_say(Data.text("metres", [roundi(world.nav.left_m())]), Vector2(c.x, 34 + Ui.px(13)), 13, 1.0, Ui.font(true), 160.0)
	words_box = Rect2()
	if _goal != "" and _alpha > 0.01:
		_say(_goal, Vector2(c.x, 40 + Ui.px(13) + Ui.px(17)), 16, _alpha, Ui.italic(600), words_width(s))


static func words_width(s: Rect2) -> float:
	return minf(s.size.x * 0.5, 440.0) if s.size.x >= 560.0 else 220.0


static func tap_zone(screen: Vector2) -> Rect2:
	## Touching the strip or the distance under it shows the way.
	var w: float = clampf(HudVitals.middle_room(screen.x / 2.0), 96.0, 300.0)
	return Rect2(screen.x / 2.0 - w / 2.0, 0.0, w, 52.0)


func _fade(off: float) -> float:
	return clampf((1.0 - absf(off) / SPAN) * 3.0, 0.0, 1.0)


func _band(c: Vector2, w: float) -> void:
	## Dark in the middle and gone at the ends, so letters read over any sky.
	var tone: Color = Color(Ui.col("night"), 0.9 if Ui.strong() else 0.55)
	HudInk.band(get_canvas_item(), c, w * 1.12, 22.0, tone)
	HudInk.band(get_canvas_item(), c + Vector2(0, 10.6), w * 1.12, 1.2, Color(Ui.col("brass_light"), 0.9))


func _mark(c: Vector2, w: float, off: float, text: String) -> void:
	if absf(off) < SPAN:
		var px: int = mini(Ui.px(15), 20)
		draw_string(Ui.serif(800), Vector2(c.x + off / SPAN * w / 2.0 - 15, c.y + px * 0.28), text, HORIZONTAL_ALIGNMENT_CENTER, 30, px, Color(Ui.ink(), _fade(off)))


func _draw_goal(c: Vector2, w: float, off: float) -> void:
	var x: float = c.x + clampf(off, -SPAN, SPAN) / SPAN * (w / 2.0)
	var at: Vector2 = Vector2(x, c.y)
	var tone: Color = Color.WHITE if Ui.strong() else Ui.col("focus")
	var to: RID = get_canvas_item()
	HudInk.disc(to, at, 11.5, Color(Ui.col("night"), 0.85))
	HudInk.ring(to, at, 12.0, tone, "rim")
	if App.world.nav.is_bend():
		# The way turns before the letter, so the mark is an arrow and not the letter itself.
		for lift: float in [2.5, -3.5]:
			draw_polyline(PackedVector2Array([at + Vector2(-5, lift + 3), at + Vector2(0, lift - 2), at + Vector2(5, lift + 3)]), tone, 2.2, true)
	else:
		HudInk.icon(to, "letters", at, 14.0, tone)
	if absf(off) > SPAN:
		# Behind or beside the view: a pointer on the outside says which way to turn.
		var side: float = signf(off)
		var tip: Vector2 = at + Vector2(side * 21, 0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 6, -5), tip + Vector2(-side * 6, 5)]), tone)


func _say(text: String, at: Vector2, base: float, a: float, f: Font, w: float) -> void:
	var px: int = Ui.px(base)
	var from: Vector2 = at - Vector2(w / 2.0, 0)
	var box: Vector2 = f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, w, px, 2)
	if base == 16:
		words_box = Rect2(at.x - box.x / 2.0, at.y - f.get_ascent(px), box.x, box.y)
	BandBox.wash(get_canvas_item(), Vector2(at.x, at.y - f.get_ascent(px) + box.y / 2.0), box.x + 24.0, box.y + 2.0, 0.42 * a)
	draw_multiline_string_outline(f, from, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, 2, 4, Color(0.03, 0.08, 0.12, 0.8 * a))
	draw_multiline_string(f, from, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, 2, Color(Ui.ink(), a))
