class_name HudVitals
extends Control
## Health, dodges, the weapon in hand and, away from touch, the flasks.
## It steps back when nothing is happening and redraws only when a value moves.

const REST_S: float = 5.0

var _health: float = 0.0
var _ghost: float = 0.0
var _ghost_wait: float = 0.0
var _quiet: float = 0.0
var _named: float = 0.0
var _weapon: String = ""
var _last: Array = []
var _beat: float = 0.0


func _process(delta: float) -> void:
	var world: Node = App.world
	if world == null or world.player == null or not is_visible_in_tree():
		return
	var p: Node = world.player
	var full: float = QuestBook.max_health()
	if _health <= 0.0 and p.health > 0.0:
		_health = p.health
		_ghost = p.health
	if p.health < _ghost - 0.5 and absf(_health - p.health) > 0.5:
		_ghost_wait = 0.45
	_health = p.health if Ui.calm() else lerpf(_health, p.health, minf(1.0, delta * 14.0))
	_ghost_wait -= delta
	if _ghost < _health:
		_ghost = _health
	elif _ghost_wait <= 0.0:
		_ghost = move_toward(_ghost, _health, delta * full * 0.7)
	var arm: String = p.combat.weapon()
	if arm != _weapon:
		_named = 2.8 if _weapon != "" else 0.0
		_weapon = arm
	_named = maxf(_named - delta, 0.0)
	var busy: bool = p.health < full - 0.5 or p.dodge_charge < p.max_dodges() - 0.01 or world.in_combat() or world.boss != null or _named > 0.0
	_quiet = 0.0 if busy else _quiet + delta
	modulate.a = move_toward(modulate.a, 0.55 if _quiet > REST_S and not Ui.strong() else 1.0, delta * 2.0)
	var low: bool = p.health < full * 0.3
	_beat = _beat + delta if low and not Ui.calm() else 0.0
	var now: Array = [snappedf(_health, 0.2), snappedf(_ghost, 0.2), snappedf(p.dodge_charge, 0.04), arm, snappedf(minf(_named, 0.4), 0.05), full, p.flasks, App.router.mode, low, snappedf(_beat, 0.05), Ui.strong(), Ui.px(10)]
	if now != _last:
		_last = now
		queue_redraw()


func _draw() -> void:
	if App.world == null or App.world.player == null:
		return
	var p: Node = App.world.player
	var full: float = QuestBook.max_health()
	var low: bool = p.health < full * 0.3
	if low:
		_draw_edges(0.5 + 0.2 * sin(_beat * 5.0))
	var at: Vector2 = Vector2(App.safe_rect().position.x + 4, 13)
	var w: float = bar_width()
	var bar: Rect2 = Rect2(at, Vector2(w, 13))
	var glass: Color = Ui.glass()
	draw_style_box(Ui.box(Color(glass, 0.8), 7, 0, Color.WHITE if Ui.strong() else Color(Ui.col("brass_light"), 0.75), 1), bar.grow(1.5))
	var tone: Color = Ui.col("health_low" if low else "health")
	if _ghost > _health + 0.5:
		draw_style_box(Ui.box(Color(Ui.ink(), 0.75), 5, 0), Rect2(at + Vector2(1.5, 1.5), Vector2(maxf((w - 3) * _ghost / full, 8), 10)))
	if _health > 0.5:
		var fill: Rect2 = Rect2(at + Vector2(1.5, 1.5), Vector2(maxf((w - 3) * _health / full, 8), 10))
		draw_style_box(Ui.box(tone, 5, 0), fill)
		draw_style_box(Ui.box(Color(1, 1, 1, 0.28), 2, 0), Rect2(fill.position + Vector2(3, 1.5), Vector2(maxf(fill.size.x - 6, 1), 3)))
	for i: int in range(1, int(full / 25.0)):
		var x: float = at.x + w * i * 25.0 / full
		draw_line(Vector2(x, at.y + 2), Vector2(x, at.y + 11), Color(0.03, 0.10, 0.13, 0.45), 1.2)
	var y: float = at.y + 27.0
	for i: int in p.max_dodges():
		_draw_pip(Vector2(at.x + 9 + i * 21, y), clampf(p.dodge_charge - i, 0.0, 1.0))
	_draw_arm(Vector2(at.x + 6 + p.max_dodges() * 21, y))


static func bar_width() -> float:
	return minf(144.0 * QuestBook.max_health() / 100.0, App.safe_rect().size.x * 0.25)


static func middle_room(mid: float) -> float:
	## Width free around the middle of the top edge, between the vitals and the corner buttons.
	var s: Rect2 = App.safe_rect()
	return 2.0 * minf(mid - (s.position.x + 4.0 + bar_width()), s.end.x - 106.0 - mid) - 28.0


func _draw_pip(c: Vector2, fill: float) -> void:
	var out: PackedVector2Array = PackedVector2Array([c + Vector2(0, -7.5), c + Vector2(8.5, 0), c + Vector2(0, 7.5), c + Vector2(-8.5, 0)])
	draw_colored_polygon(out, Color(Ui.glass(), 0.8))
	if fill > 0.02:
		# A spent dodge fills from the bottom, like a flask.
		var level: float = c.y + 6.0 - 12.0 * fill
		var inner: PackedVector2Array = PackedVector2Array([c + Vector2(0, -5.2), c + Vector2(6, 0), c + Vector2(0, 5.2), c + Vector2(-6, 0)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(inner, PackedVector2Array([Vector2(c.x - 9, level), Vector2(c.x + 9, level), Vector2(c.x + 9, c.y + 9), Vector2(c.x - 9, c.y + 9)])):
			draw_colored_polygon(piece, Ui.ink() if fill >= 1.0 else Color(Ui.ink(), 0.5))
	out.append(out[0])
	draw_polyline(out, Color.WHITE if Ui.strong() else Color(Ui.col("brass_light"), 0.8), 1.2, true)


func _draw_arm(at: Vector2) -> void:
	var touch: bool = App.router.mode == "touch"
	var ink: Color = Ui.ink()
	if not touch:
		_icon(_weapon, at + Vector2(10, 0), 18.0, ink)
		at.x += 26.0
		if QuestBook.puzzle("has_flask", false):
			_icon("heal", at + Vector2(9, 0), 18.0, ink)
			_say(str(App.world.player.flasks), at + Vector2(22, Ui.px(14) * 0.35), 14, 1.0)
			at.x += 24.0 + Ui.px(14)
	if _named > 0.0 and Data.file("weapons_r1").has(_weapon):
		_say(Data.file("weapons_r1")[_weapon]["name"], at + Vector2(6, Ui.px(14) * 0.35), 14, minf(_named * 2.5, 1.0))


func _icon(id: String, c: Vector2, edge: float, tone: Color) -> void:
	if Ui.icon(id) == null:
		return
	draw_texture_rect(Ui.icon(id), Rect2(c - Vector2.ONE * edge / 2.0 + Vector2(0, 1.2), Vector2.ONE * edge), false, Color(0.02, 0.06, 0.08, 0.6))
	draw_texture_rect(Ui.icon(id), Rect2(c - Vector2.ONE * edge / 2.0, Vector2.ONE * edge), false, tone)


func _say(text: String, at: Vector2, base: float, a: float) -> void:
	draw_string_outline(Ui.font(true), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.px(base), 5, Color(0.03, 0.08, 0.12, 0.8 * a))
	draw_string(Ui.font(true), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.px(base), Color(Ui.ink(), a))


func _draw_edges(strength: float) -> void:
	## The world closes in a little when health is low.
	var t: Color = Color(Ui.col("night"), strength)
	var none: Color = Color(t, 0.0)
	var w: float = size.x * 0.16
	var rid: RID = get_canvas_item()
	InkBox.quad(rid, Vector2.ZERO, Vector2(0, size.y), Vector2(w, size.y), Vector2(w, 0), t, none)
	InkBox.quad(rid, Vector2(size.x, 0), size, Vector2(size.x - w, size.y), Vector2(size.x - w, 0), t, none)
