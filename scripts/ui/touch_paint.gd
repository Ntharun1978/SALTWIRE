class_name TouchPaint
## How touch controls and key hints look. The play view and the layout editor share it.


static func button(on: CanvasItem, at: Vector2, r: float, icon_id: String, text: String, a: float, press: float = 0.0, live: bool = false, main: bool = false) -> void:
	r *= 1.0 - 0.07 * press
	var ink: Color = Ui.ink()
	var glass: Color = Color.BLACK if Ui.strong() else Ui.col("night")
	var brass: Color = Color.WHITE if Ui.strong() else Ui.col("brass_light")
	if live:
		for i: int in 3:
			on.draw_circle(at, r + 7.0 - i * 2.0, Color(Ui.col("focus"), 0.10 * a), true, -1.0, true)
	on.draw_circle(at, r, Color(glass.lerp(Ui.col("plate_top"), press), a * lerpf(0.66, 0.92, press)), true, -1.0, true)
	on.draw_arc(at, r - 0.8, 0, TAU, 56, Color(Ui.col("focus") if live else brass, a * (1.0 if live or main else 0.7)), 2.6 if live else 1.6, true)
	if main:
		on.draw_arc(at, r - 4.6, 0, TAU, 56, Color(brass, a * 0.4), 1.0, true)
	var words: bool = text != ""
	var edge: float = r * (0.92 if words else 1.04)
	var c: Vector2 = at - Vector2(0, r * 0.17 if words else 0.0)
	var tex: Texture2D = Ui.icon(icon_id)
	if tex != null:
		on.draw_texture_rect(tex, Rect2(c - Vector2.ONE * edge / 2.0 + Vector2(0, 1.4), Vector2.ONE * edge), false, Color(0.01, 0.04, 0.06, 0.55 * a))
		on.draw_texture_rect(tex, Rect2(c - Vector2.ONE * edge / 2.0, Vector2.ONE * edge), false, Color(ink, minf(a * 1.25, 1.0)))
	if words:
		var f: Font = Ui.font(true)
		var px: int = Ui.px(12)
		while px > 9 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r * 2.0 + 12.0:
			px -= 1
		var from: Vector2 = at + Vector2(-60, r * 0.64 + px * 0.24)
		on.draw_string_outline(f, from, text, HORIZONTAL_ALIGNMENT_CENTER, 120, px, 5, Color(0.02, 0.07, 0.10, 0.85 * minf(a * 1.2, 1.0)))
		on.draw_string(f, from, text, HORIZONTAL_ALIGNMENT_CENTER, 120, px, Color(ink, minf(a * 1.3, 1.0)))


static func charge(on: CanvasItem, at: Vector2, r: float, share: float, a: float) -> void:
	## The rim of Dodge fills as dodges come back.
	if share < 0.99:
		on.draw_arc(at, r - 4.4, -PI / 2, -PI / 2 + TAU * clampf(share, 0.02, 1.0), 40, Color(Ui.ink(), a), 2.4, true)


static func badge(on: CanvasItem, at: Vector2, text: String, a: float) -> void:
	on.draw_circle(at, 9.5, Color(Color.WHITE if Ui.strong() else Ui.col("brass_light"), minf(a * 1.3, 1.0)), true, -1.0, true)
	on.draw_string(Ui.font(true), at + Vector2(-10, 4.8), text, HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Ui.col("night"))


static func stick(on: CanvasItem, at: Vector2, r: float, tilt: Vector2, a: float) -> void:
	var brass: Color = Color.WHITE if Ui.strong() else Ui.col("brass_light")
	var held: float = clampf(tilt.length() * 2.0, 0.0, 1.0)
	on.draw_circle(at, r, Color(Ui.col("night"), a * 0.30), true, -1.0, true)
	on.draw_arc(at, r - 0.8, 0, TAU, 64, Color(brass, a * lerpf(0.42, 0.7, held)), 1.6, true)
	for i: int in 4:
		var d: Vector2 = Vector2.from_angle(i * PI / 2)
		var side: Vector2 = d.orthogonal() * 4.0
		on.draw_polyline(PackedVector2Array([at + d * (r - 11) - side, at + d * (r - 6), at + d * (r - 11) + side]), Color(brass, a * 0.6), 1.6, true)
	var knob: Vector2 = at + tilt * r * 0.62
	on.draw_circle(knob + Vector2(0, 2), r * 0.36, Color(0.01, 0.04, 0.06, 0.3 * a), true, -1.0, true)
	on.draw_circle(knob, r * 0.36, Color(Ui.ink(), a * lerpf(0.62, 0.9, held)), true, -1.0, true)
	on.draw_arc(knob, r * 0.27, 0, TAU, 40, Color(Ui.col("plate"), a * 0.6), 1.4, true)


static func step_icon(player: Node) -> String:
	## The picture for whatever Step would do here.
	var i: Interactable = player.interactor.current
	if i != null and is_instance_valid(i):
		var id: String = i.label_key.trim_prefix("step_")
		return id if Ui.icon(id) != null else "use"
	if player.skiff != null:
		return "land"
	return "call" if player.label_for("step") == Data.text("step_call") else "step"


static func key_name(action: String) -> String:
	if App.router.mode == "gamepad":
		return {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y"}.get(InputActions.PAD.get(action, -1), "")
	return OS.get_keycode_string(InputActions.KEYS[action][0])


static func key_hint(on: CanvasItem, right: Vector2, key: String, text: String, icon_id: String) -> void:
	## A key cap, a picture and a word, ending at the right edge.
	var f: Font = Ui.font(true)
	var px: int = Ui.px(16)
	var words: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var cap: float = maxf(f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.px(14)).x + 14.0, 26.0)
	var wide: float = cap + 34.0 + words + 22.0
	var box: Rect2 = Rect2(right.x - wide, right.y - 19, wide, 38)
	InkBox.plate(0, 19).draw(on.get_canvas_item(), box)
	var k: Rect2 = Rect2(box.position + Vector2(7, 7), Vector2(cap, 24))
	on.draw_style_box(Ui.box(Ui.ink(), 5, 0), k)
	on.draw_string(f, Vector2(k.position.x, k.get_center().y + Ui.px(14) * 0.34), key, HORIZONTAL_ALIGNMENT_CENTER, cap, Ui.px(14), Ui.col("night"))
	on.draw_texture_rect(Ui.icon(icon_id), Rect2(k.end.x + 8, box.get_center().y - 10, 20, 20), false, Ui.ink())
	on.draw_string(f, Vector2(k.end.x + 34, box.get_center().y + px * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Ui.ink())
