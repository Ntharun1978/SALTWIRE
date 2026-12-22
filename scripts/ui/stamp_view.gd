class_name StampView
extends Control
## A perforated stamp with an engraved picture, a small-capitals name and an optional postmark.

var picture: String = ""
var tone: Color = Color.BLACK
var caption: String = ""
var worth: String = ""
var marked: bool = false
var mark_text: String = ""
## An empty stamp is only an outline, for something not earned yet.
var empty: bool = false


static func make(pic: String, ink: Color, wide: float, words: String = "", postmark: String = "") -> StampView:
	var s: StampView = StampView.new()
	s.picture = pic
	s.tone = ink
	s.caption = words
	s.marked = postmark != ""
	s.mark_text = postmark
	s.custom_minimum_size = Vector2(wide, roundf(wide * 1.26))
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s


func _draw() -> void:
	var all: Rect2 = Rect2(Vector2.ZERO, size)
	if empty:
		var line: Color = Color(Ui.pen(), 0.35)
		for side: Array in [[all.position, Vector2(all.end.x, 0)], [Vector2(all.end.x, 0), all.end], [all.end, Vector2(0, all.end.y)], [Vector2(0, all.end.y), all.position]]:
			draw_dashed_line(side[0], side[1], line, 1.5, 5.0)
	else:
		InkBox.stamp().draw(get_canvas_item(), all)
	var margin: float = clampf(size.x * 0.085, 5.0, 11.0)
	var words: float = 0.0 if caption == "" else clampf(size.x * 0.15, 11.0, 22.0)
	var inner: Rect2 = Rect2(margin, margin, size.x - margin * 2.0, size.y - margin * 2.0 - words)
	var tex: Texture2D = Ui.art(picture)
	if tex != null:
		var share: float = inner.size.x / inner.size.y
		var full: Vector2 = tex.get_size()
		var part: Vector2 = Vector2(full.x, full.x / share) if full.x / share <= full.y else Vector2(full.y * share, full.y)
		draw_texture_rect_region(tex, inner, Rect2((full - part) / 2.0, part), Color(tone, 0.25 if empty else 1.0))
	draw_rect(inner, Color(tone, 0.3 if empty else 0.9), false, 1.0)
	if words > 0.0:
		var f: Font = Ui.capitals(800)
		var px: int = int(words * 0.86)
		while px > 7 and f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > inner.size.x:
			px -= 1
		draw_string(f, Vector2(margin, size.y - margin - words * 0.12), caption, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, px, Color(tone, 0.6 if empty else 1.0))
	if marked:
		postmark(self, Vector2(size.x * 0.84, size.y * 0.2), size.x * 0.32, Color(Ui.col("night"), 0.78), mark_text, -0.25)


static func postmark(on: CanvasItem, at: Vector2, r: float, ink: Color, words: String, turn: float = 0.0, waves: bool = true) -> void:
	## Two rings with words running round between them, and the wavy bars that cancel a stamp.
	on.draw_set_transform(at, turn, Vector2.ONE)
	on.draw_arc(Vector2.ZERO, r, 0, TAU, 48, ink, maxf(r * 0.055, 1.0), true)
	on.draw_arc(Vector2.ZERO, r * 0.62, 0, TAU, 40, ink, maxf(r * 0.035, 0.8), true)
	if waves:
		for i: int in 4:
			var pts: PackedVector2Array = PackedVector2Array()
			for k: int in 17:
				pts.append(Vector2(-r * 1.02 - k * r * 0.085, (i - 1.5) * r * 0.34 + sin(k * 0.95) * r * 0.08))
			on.draw_polyline(pts, ink, maxf(r * 0.045, 0.9), true)
	if words != "" and r > 13.0:
		var f: Font = Ui.capitals(800)
		var px: int = int(r * 0.30)
		var text: String = words
		var total: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + text.length() * 0.6
		var ring: float = r * 0.71
		var ang: float = -PI / 2 - total / ring / 2.0
		for ch: String in text:
			var wide: float = f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 0.6
			ang += wide / ring / 2.0
			on.draw_set_transform(at + Vector2.from_angle(ang + turn) * ring, ang + turn + PI / 2, Vector2.ONE)
			on.draw_string(f, Vector2(-wide / 2.0, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
			ang += wide / ring / 2.0
	on.draw_set_transform(at, turn, Vector2.ONE)
	# A small swallow in the middle, the mark of the Quay.
	on.draw_texture_rect(Ui.icon("travel"), Rect2(-r * 0.36, -r * 0.36, r * 0.72, r * 0.72), false, ink)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
