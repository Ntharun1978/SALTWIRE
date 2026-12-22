class_name HudInk
## Shapes and icons of the play interface. All of them live on one picture, so the phone draws a run of them in one go.
## Draw shapes first and words after them: each change between the two costs another draw call.

static var _sheet: Texture2D = null
static var _places: Dictionary = {}


static func put(to: RID, id: String, r: Rect2, tone: Color, part: Rect2 = Rect2(0, 0, 1, 1)) -> void:
	## `part` takes a share of the picture, for halves and levels.
	if tone.a <= 0.004 or r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	if _sheet == null:
		_sheet = load("res://assets/ui/hud_atlas.png")
		for key: String in Data.file("hud_atlas"):
			var p: Array = Data.file("hud_atlas")[key]
			_places[key] = Rect2(p[0], p[1], p[2], p[3])
	if not _places.has(id):
		var alone: Texture2D = Ui.icon(id)
		if alone != null:
			RenderingServer.canvas_item_add_texture_rect(to, r, alone.get_rid(), false, tone)
		return
	var from: Rect2 = _places[id]
	RenderingServer.canvas_item_add_texture_rect_region(to, r, _sheet.get_rid(), Rect2(from.position + part.position * from.size, part.size * from.size), tone)


static func disc(to: RID, at: Vector2, r: float, tone: Color) -> void:
	put(to, "disc", _around(at, r), tone)


static func ring(to: RID, at: Vector2, r: float, tone: Color, id: String = "ring") -> void:
	put(to, id, _around(at, r), tone)


static func icon(to: RID, id: String, at: Vector2, edge: float, tone: Color, shade: float = 0.0) -> void:
	if shade > 0.0:
		put(to, id, Rect2(at - Vector2.ONE * edge / 2.0 + Vector2(0, 1.4), Vector2.ONE * edge), Color(0.01, 0.04, 0.06, shade))
	put(to, id, Rect2(at - Vector2.ONE * edge / 2.0, Vector2.ONE * edge), tone)


static func block(to: RID, r: Rect2, tone: Color) -> void:
	put(to, "dot", r, tone)


static func pill(to: RID, r: Rect2, tone: Color, id: String = "disc") -> void:
	## A bar with round ends. "rim" as the picture gives only its outline.
	var h: float = minf(r.size.y / 2.0, r.size.x / 2.0)
	put(to, id, Rect2(r.position, Vector2(h, r.size.y)), tone, Rect2(0, 0, 0.5, 1))
	put(to, id, Rect2(r.end.x - h, r.position.y, h, r.size.y), tone, Rect2(0.5, 0, 0.5, 1))
	var mid: Rect2 = Rect2(r.position.x + h, r.position.y, r.size.x - h * 2.0, r.size.y)
	if id == "disc":
		put(to, "dot", mid, tone)
		return
	put(to, "dot", Rect2(mid.position, Vector2(mid.size.x, 1.0)), tone)
	put(to, "dot", Rect2(mid.position.x, r.end.y - 1.0, mid.size.x, 1.0), tone)


static func band(to: RID, mid: Vector2, wide: float, tall: float, tone: Color, solid: float = 0.4) -> void:
	## Full in the middle and gone at both ends. `solid` is the share that stays full.
	var core: float = wide * solid / 2.0
	var r: Rect2 = Rect2(mid.x - core, mid.y - tall / 2.0, core * 2.0, tall)
	put(to, "dot", r, tone)
	put(to, "fade_right", Rect2(r.end.x, r.position.y, wide / 2.0 - core, tall), tone)
	put(to, "fade_left", Rect2(mid.x - wide / 2.0, r.position.y, wide / 2.0 - core, tall), tone)


static func diamond(to: RID, at: Vector2, half: Vector2, tone: Color, level: float = 1.0) -> void:
	## With a level below one it fills from the bottom.
	var r: Rect2 = Rect2(at - half * 1.066, half * 2.132)
	put(to, "diamond", Rect2(r.position.x, r.position.y + r.size.y * (1.0 - level), r.size.x, r.size.y * level), tone, Rect2(0, 1.0 - level, 1, level))


static func _around(at: Vector2, r: float) -> Rect2:
	# The round shapes stop two pixels short of their cell.
	var out: float = r * 128.0 / 126.0
	return Rect2(at - Vector2.ONE * out, Vector2.ONE * out * 2.0)
