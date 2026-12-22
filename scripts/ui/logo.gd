class_name Logo
extends Control
## The name of the game, tied together with one wire.

var big: float = 64.0


static func make(width: float, letters: float) -> Logo:
	var l: Logo = Logo.new()
	l.big = letters
	l.custom_minimum_size = Vector2(minf(width, 300.0), roundf(letters * 1.62))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _draw() -> void:
	var f: Font = Ui.serif(800)
	var name_px: int = int(big)
	var base: float = big * 0.86
	var wide: float = f.get_string_size(Data.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x
	draw_string(f, Vector2(0, base + 3), Data.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, name_px, Color(0.02, 0.06, 0.09, 0.5))
	draw_string(f, Vector2(0, base), Data.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, name_px, Ui.ink())
	var y: float = base + big * 0.20
	var brass: Color = Color.WHITE if Ui.strong() else Ui.col("brass_light")
	ThreadRule.thread(self, Vector2(2, y), Vector2(wide, y), brass, 0.66, 1.8)
	var sub: Font = Ui.italic(600)
	var px: int = int(big * 0.36)
	draw_string(sub, Vector2(2, y + px * 1.12), Data.tuning["project"]["subtitle"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Ui.ink())
