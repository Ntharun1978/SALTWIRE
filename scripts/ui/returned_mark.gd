class_name ReturnedMark
extends Control
## The RETURNED stamp on Iri's letter. It is the only place in the interface that may use vermilion.

const VERMILION: Color = Color("#E23B24")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_set_transform(size / 2.0, -0.13, Vector2.ONE)
	var r: Rect2 = Rect2(-size.x / 2.0 + 5, -size.y / 2.0 + 9, size.x - 10, size.y - 18)
	var tone: Color = Color(VERMILION, 0.9)
	draw_rect(r, tone, false, 2.4)
	draw_rect(r.grow(-3.6), tone, false, 1.0)
	var f: Font = Ui.serif(900)
	var px: int = int(r.size.y * 0.78)
	var word: String = Data.text("returned")
	while px > 8 and f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x - 12:
		px -= 1
	draw_string(f, Vector2(r.position.x, px * 0.34), word, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px, tone)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
