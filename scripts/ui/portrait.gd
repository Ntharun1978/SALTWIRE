class_name Portrait
extends Control
## A cut-paper silhouette in an oval, one for everybody who speaks. Shapes come from a few points each.

const TONES: Dictionary = {"Sela": "ink_H", "Iri": "ink_SEA", "Teo": "ink_E", "Fish seller": "ink_B", "Lio": "ink_A", "Daughter": "stripe",
	"Clerk": "brass_dark", "Jaya": "ink_C", "Gardener": "ink_A", "Una": "ink_D", "Dev": "ink_B", "Nim": "ink_C", "Omi": "ink_D", "Registrar": "brass_dark"}
## Head shape by person: hair or hat first, then what they wear on the shoulders.
const LOOKS: Dictionary = {
	"Sela": ["bun", "collar"], "Iri": ["puff", "cape"], "Teo": ["curls", "straps"], "Fish seller": ["scarf", "apron"], "Lio": ["cap", "collar"],
	"Daughter": ["plaits", "plain"], "Clerk": ["branches", "bark"], "Jaya": ["tail", "straps"], "Gardener": ["straw", "apron"], "Una": ["crop", "cape"],
	"Dev": ["bald", "apron"], "Nim": ["beanie", "cape"], "Omi": ["hood", "straps"], "Registrar": ["halo", "bark"], "Rumi": ["knot", "apron"],
	"Venn": ["short", "collar"], "Hat owner": ["curls", "cape"], "Nurse": ["scarf", "straps"], "Baker": ["beanie", "apron"], "Sailor": ["beanie", "collar"],
	"Net mender": ["cap", "plain"], "Winder": ["scarf", "apron"]}

var who: String = ""


static func make(name_id: String, tall: float = 64.0) -> Portrait:
	var p: Portrait = Portrait.new()
	p.who = name_id
	p.custom_minimum_size = Vector2(roundf(tall * 0.82), tall)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


func _oval(at: Vector2, r: Vector2, n: int = 40) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in n:
		out.append(at + Vector2(cos(i * TAU / n), sin(i * TAU / n)) * r)
	return out


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var k: float = size.y / 100.0
	var r: Vector2 = Vector2(40, 49) * k
	var ink: Color = Color.BLACK if Ui.strong() else Ui.col(TONES.get(who, "ink_SEA"))
	draw_colored_polygon(_oval(c + Vector2(0, 1.6), r), Color(0.02, 0.05, 0.07, 0.35))
	draw_colored_polygon(_oval(c, r), Ui.col("brass_dark"))
	draw_colored_polygon(_oval(c, r - Vector2.ONE * 1.4), Ui.col("brass_light"))
	var inside: PackedVector2Array = _oval(c, r - Vector2.ONE * maxf(2.8, 4.0 * k))
	draw_colored_polygon(inside, Color.WHITE if Ui.strong() else Ui.col("card"))
	var put: Transform2D = Transform2D(0.0, Vector2(k, k), 0.0, c)
	for part: PackedVector2Array in _figure():
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(put * part, inside):
			draw_colored_polygon(piece, ink)
			piece.append(piece[0])
			draw_polyline(piece, ink, 0.8, true)
	draw_polyline(_oval(c, r - Vector2.ONE * 0.6), Ui.col("brass_dark"), 1.0, true)


func _figure() -> Array[PackedVector2Array]:
	## Units: the oval is 80 wide and 98 tall, centred on zero. Faces look to the right.
	var look: Array = LOOKS.get(who, ["short", "plain"])
	var out: Array[PackedVector2Array] = []
	out.append(PaperCut.curve([Vector2(-7, 6), Vector2(-9, 24), Vector2(10, 24), Vector2(7, 10)], 4))
	out.append(PaperCut.curve([Vector2(-12, -20), Vector2(0, -28), Vector2(11, -20), Vector2(13, -10), Vector2(17, -3), Vector2(13.5, -1), Vector2(14, 4), Vector2(11, 10), Vector2(3, 13), Vector2(-7, 9), Vector2(-14, -4), Vector2(-12, -20)], 6))
	out.append(PaperCut.curve([Vector2(-44, 60), Vector2(-34, 30), Vector2(-8, 19), Vector2(9, 19), Vector2(33, 30), Vector2(44, 60)], 6))
	match look[0]:
		"bun":
			out.append(PaperCut.curve([Vector2(10, -20), Vector2(0, -32), Vector2(-14, -26), Vector2(-17, -8), Vector2(-8, 0), Vector2(-2, -14), Vector2(10, -20)], 6))
			out.append(_oval(Vector2(-14, -30), Vector2(8.5, 8), 20))
		"puff": out.append_array([_sleek(), PaperCut.curve([Vector2(-14, -28), Vector2(-20, -37), Vector2(-11, -46), Vector2(2, -46), Vector2(7, -37), Vector2(1, -29)], 5)])
		"knot": out.append_array([_sleek(), _oval(Vector2(-5, -36), Vector2(6.5, 6), 18)])
		"beanie": out.append(PaperCut.curve([Vector2(15, -17), Vector2(13, -31), Vector2(-2, -38), Vector2(-17, -29), Vector2(-18, -13), Vector2(15, -17)], 6))
		"bald": pass
		"crop": out.append(PaperCut.curve([Vector2(13, -14), Vector2(12, -28), Vector2(-2, -35), Vector2(-17, -27), Vector2(-20, -8), Vector2(-13, 6), Vector2(-7, 2), Vector2(-3, -13), Vector2(13, -14)], 6))
		"curls":
			for p: Vector2 in [Vector2(-14, -12), Vector2(-14, -23), Vector2(-5, -31), Vector2(6, -30), Vector2(13, -22)]:
				out.append(_oval(p, Vector2(8, 8), 16))
		"scarf": out.append(PaperCut.curve([Vector2(14, -16), Vector2(2, -33), Vector2(-15, -25), Vector2(-19, -4), Vector2(-30, 8), Vector2(-16, 9), Vector2(-7, 14), Vector2(-4, -8), Vector2(14, -16)], 6))
		"cap": out.append_array([PaperCut.curve([Vector2(13, -18), Vector2(11, -32), Vector2(-8, -35), Vector2(-17, -24), Vector2(-15, -16), Vector2(13, -18)], 5), PackedVector2Array([Vector2(9, -22), Vector2(29, -17), Vector2(27, -14), Vector2(9, -16)])])
		"plaits":
			out.append(PaperCut.curve([Vector2(12, -18), Vector2(0, -32), Vector2(-15, -24), Vector2(-15, -6), Vector2(-4, -14), Vector2(12, -18)], 6))
			for i: int in 4:
				out.append(_oval(Vector2(-17 - i, 0 + i * 8), Vector2(5.4 - i * 0.6, 5), 14))
		"tail": out.append(PaperCut.curve([Vector2(12, -18), Vector2(0, -32), Vector2(-14, -27), Vector2(-30, -22), Vector2(-33, 4), Vector2(-25, 12), Vector2(-22, -8), Vector2(-14, -12), Vector2(-4, -15), Vector2(12, -18)], 6))
		"straw": out.append_array([PackedVector2Array([Vector2(-34, -17), Vector2(-10, -23), Vector2(14, -23), Vector2(34, -15), Vector2(12, -17), Vector2(-14, -16)]), PaperCut.curve([Vector2(-14, -20), Vector2(-9, -36), Vector2(8, -36), Vector2(13, -20)], 5)])
		"hood": out.append(PaperCut.curve([Vector2(12, -23), Vector2(2, -37), Vector2(-17, -31), Vector2(-24, -8), Vector2(-26, 22), Vector2(-6, 20), Vector2(-6, -8), Vector2(0, -18), Vector2(12, -23)], 6))
		"goggles": out.append_array([PaperCut.curve([Vector2(12, -19), Vector2(0, -34), Vector2(-16, -26), Vector2(-16, -8), Vector2(-4, -15), Vector2(12, -19)], 6), PackedVector2Array([Vector2(-18, -24), Vector2(18, -28), Vector2(20, -19), Vector2(-16, -16)])])
		"branches":
			for a: float in [-1.15, -0.72, -0.3, 0.14, 0.55]:
				var tip: Vector2 = Vector2(sin(a) * 40, -22 - cos(a) * 26)
				out.append(PackedVector2Array([Vector2(sin(a) * 9 - 3, -22), tip, Vector2(sin(a) * 9 + 3, -21)]))
		"halo":
			for i: int in 9:
				var a: float = -PI + i * PI / 8.0
				out.append(PackedVector2Array([Vector2(0, -12) + Vector2.from_angle(a - 0.12) * 22, Vector2(0, -12) + Vector2.from_angle(a) * 34, Vector2(0, -12) + Vector2.from_angle(a + 0.12) * 22]))
		_: out.append(PaperCut.curve([Vector2(12, -17), Vector2(3, -32), Vector2(-13, -27), Vector2(-15, -8), Vector2(-8, -12), Vector2(12, -17)], 6))
	match look[1]:
		"collar": out.append_array([PackedVector2Array([Vector2(-16, 24), Vector2(-9, 9), Vector2(2, 26)]), PackedVector2Array([Vector2(16, 25), Vector2(9, 11), Vector2(0, 26)])])
		"cape": out.append(PaperCut.curve([Vector2(-20, 34), Vector2(-15, 13), Vector2(0, 19), Vector2(15, 14), Vector2(22, 34)], 5))
		"bark": out.append(PackedVector2Array([Vector2(-34, 40), Vector2(-30, 14), Vector2(-20, 26), Vector2(-12, 8), Vector2(0, 24), Vector2(13, 9), Vector2(20, 26), Vector2(31, 15), Vector2(35, 40)]))
	return out


static func _sleek() -> PackedVector2Array:
	## Hair combed back tightly.
	return PaperCut.curve([Vector2(11, -19), Vector2(0, -31), Vector2(-14, -25), Vector2(-16, -7), Vector2(-9, 1), Vector2(-4, -14), Vector2(11, -19)], 6)
