class_name BandBox
extends StyleBox
## A dark band that fades out to both sides, behind large words over the world.


static func make() -> BandBox:
	var b: BandBox = BandBox.new()
	b.content_margin_left = 40.0
	b.content_margin_right = 40.0
	b.content_margin_top = 8.0
	b.content_margin_bottom = 6.0
	return b


static func wash(to: RID, mid: Vector2, wide: float, tall: float, a: float) -> void:
	## A plain soft shade behind words on the sky.
	var tone: Color = Color(Ui.col("night"), a)
	for side: float in [-1.0, 1.0]:
		var near: float = mid.x + side * wide * 0.30
		var far: float = mid.x + side * wide * 0.62
		InkBox.quad(to, Vector2(mid.x, mid.y - tall / 2), Vector2(mid.x, mid.y + tall / 2), Vector2(near, mid.y + tall / 2), Vector2(near, mid.y - tall / 2), tone, tone)
		InkBox.quad(to, Vector2(near, mid.y - tall / 2), Vector2(near, mid.y + tall / 2), Vector2(far, mid.y + tall / 2), Vector2(far, mid.y - tall / 2), tone, Color(tone, 0.0))


func _draw(to: RID, r: Rect2) -> void:
	var tone: Color = Color(Ui.col("night"), 0.95 if Ui.strong() else 0.66)
	var none: Color = Color(tone, 0.0)
	var line: Color = Color(Color.WHITE if Ui.strong() else Ui.col("brass_light"), 0.7)
	var a: float = r.position.x + r.size.x * 0.24
	var b: float = r.end.x - r.size.x * 0.24
	RenderingServer.canvas_item_add_rect(to, Rect2(a, r.position.y, b - a, r.size.y), tone)
	InkBox.quad(to, Vector2(a, r.position.y), Vector2(a, r.end.y), Vector2(r.position.x - 30, r.end.y), Vector2(r.position.x - 30, r.position.y), tone, none)
	InkBox.quad(to, Vector2(b, r.position.y), Vector2(b, r.end.y), Vector2(r.end.x + 30, r.end.y), Vector2(r.end.x + 30, r.position.y), tone, none)
	var mid: float = r.get_center().x
	for y: float in [r.position.y, r.end.y]:
		for x: float in [r.position.x, r.end.x]:
			InkBox.quad(to, Vector2(mid, y), Vector2(mid, y + 1.0), Vector2(x, y + 1.0), Vector2(x, y), line, Color(line, 0.0))


func _get_draw_rect(r: Rect2) -> Rect2:
	return r.grow_individual(30, 2, 30, 2)
