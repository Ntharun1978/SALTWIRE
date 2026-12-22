class_name PersonHair
extends RefCounted
## Hair, beards and hats for townspeople. Everything follows the head bone.

var body: PersonBody
var kit: SkinKit
var head: HumanHead
var look: Dictionary
var col: Color
var middle: Vector3
var size: Vector3


func _init(b: PersonBody, h: HumanHead) -> void:
	body = b
	kit = b.kit
	head = h
	look = b.look
	col = b.tint("hair_colour", "hair")
	middle = h.base + Vector3(0, 0.146, 0.008)
	size = Vector3(0.1045 * lerpf(1.0, b.girth, 0.35), 0.126, 0.1175)


func build() -> void:
	var style: String = look.get("hair", "short")
	kit.gloss = 0.35
	kit.bone = HumanRig.HEAD
	var hat: String = look.get("hat", "")
	if style == "bald":
		if hat == "":
			_dome()
	else:
		_cap(style, 0.0 if hat != "" else 1.0)
	if style != "bald" and not (hat != "" and style in ["short", "topknot"]) and not (hat == "headscarf" and style in ["bun", "curls"]):
		_extra(style, hat != "")
	if look.get("beard", "") != "":
		_beard(look["beard"])
	kit.gloss = 0.03
	if hat != "":
		_hat(hat, body.tint("hat_colour", "sand"))
	kit.bone = HumanRig.HEAD


func _on(dir: Vector3, lift: float = 0.0) -> Vector3:
	var d: Vector3 = dir.normalized()
	return middle + d * (1.0 / sqrt(pow(d.x / size.x, 2.0) + pow(d.y / size.y, 2.0) + pow(d.z / size.z, 2.0)) + lift)


func _edge(a: float, low: float) -> Vector3:
	var turn: float = absf(wrapf(a, -PI, PI))
	var line: Array = [[0.0, 0.45], [0.55, 0.44], [0.90, 0.30], [1.15, -0.05], [1.32, -0.28], [1.52, -0.05], [1.80, -0.15], [2.3, low * 0.75], [3.15, low]]
	var up: float = low
	for i: int in line.size() - 1:
		if turn >= line[i][0]:
			up = lerpf(line[i][1], line[i + 1][1], smoothstep(line[i][0], line[i + 1][0], turn))
	return Vector3(sin(a), tan(up), -cos(a)).normalized()


func _dome() -> void:
	## A smooth crown over the coarse top of the head.
	kit.gloss = 0.12
	var skin: Color = body.skin
	var rows: Array = []
	for i: int in 5:
		var row: PackedVector3Array = []
		for j: int in 16:
			var a: float = PI - TAU * j / 16.0
			row.append(_on(Vector3(sin(a), 0.55, -cos(a)).normalized().slerp(Vector3.UP, i / 4.6), -0.004 if i == 0 else -0.0005))
		rows.append(row)
	rows.append(PackedVector3Array([_on(Vector3.UP, 0.0)]))
	kit.loft(rows, [skin])
	kit.gloss = 0.35


func _cap(style: String, puff: float) -> void:
	var seg: int = 20
	var full: float = {"curls": 0.026, "long": 0.012, "short": 0.012, "braid": 0.006, "tails": 0.007}.get(style, 0.005) * puff
	var low: float = {"long": -0.75, "short": -0.55}.get(style, -0.64)
	var knot: Vector3 = {"bun": Vector3(0, 0.55, 0.83), "topknot": Vector3(0, 1, 0.12), "short": Vector3(-0.25, 0.95, -0.1), "curls": Vector3(0, 1, 0)}.get(style, Vector3(0, 0.95, 0.30)).normalized()
	var rows: Array = []
	var cols: Array = []
	for i: int in 5:
		var t: float = i / 4.0
		var row: PackedVector3Array = []
		var shade: PackedColorArray = []
		for j: int in seg:
			var a: float = PI - TAU * j / seg
			var dir: Vector3 = _edge(a, low).slerp(knot, t * 0.97)
			var ridge: float = sin(a * 5.0 + t * 2.0 + i * (2.1 if style == "curls" else 0.0))
			var lift: float = -0.010 if i == 0 else full * sin(PI * (0.25 + 0.65 * t)) + ridge * (0.006 if style == "curls" else 0.0025) * puff
			row.append(_on(dir, lift))
			shade.append(col.lightened(0.05 + 0.05 * ridge) if i > 0 else col.darkened(0.15))
		rows.append(row)
		cols.append(shade)
	rows.append(PackedVector3Array([_on(knot, full * 0.6)]))
	cols.append(col.lightened(0.05))
	kit.loft(rows, cols)


func _extra(style: String, hatted: bool) -> void:
	var back: Vector3 = Vector3(0, -0.15, 1)
	match style:
		"bun": kit.ball(_on(Vector3(0, 0.42, 0.9), 0.024), Vector3(0.048, 0.046, 0.042), col.lightened(0.06), 9, 6)
		"topknot": kit.ball(_on(Vector3(0, 1, 0.12), 0.028), Vector3(0.036, 0.042, 0.036), col.lightened(0.06), 8, 5)
		"braid":
			var pts: PackedVector3Array = []
			var radii: Array = []
			var from: Vector3 = _on(back, 0.0)
			kit.weigh = _hang
			for i: int in 11:
				var t: float = i / 10.0
				pts.append(from + Vector3(0.03 * t, -0.26 * t, 0.030 * sin(PI * minf(t * 1.6, 1.0)) + 0.012))
				radii.append(lerpf(0.026, 0.015, t) * (1.0 if i % 2 == 0 else 0.78))
			kit.tube(pts, radii, 6, [col.lightened(0.08), col.darkened(0.08)] + [col.lightened(0.05)], true, true)
			kit.weigh = Callable()
		"long":
			kit.weigh = _hang
			var rows: Array = []
			for i: int in 5:
				var t: float = i / 4.0
				var row: PackedVector3Array = []
				for j: int in 9:
					var a: float = lerpf(2.05, TAU - 2.05, j / 8.0)
					var p: Vector3 = _on(Vector3(sin(a), -0.15, -cos(a)), 0.004)
					row.append(p + Vector3(sin(a) * 0.012 * t, -0.215 * t, -cos(a) * -0.006 + 0.010 * t + 0.006 * sin(j * 1.9 + t * 3.0) * t))
				rows.append(row)
			rows.reverse()
			kit.loft(rows, [col.lightened(0.10), col.lightened(0.05), col, col, col], false)
			var inner: Array = []
			for i: int in [4, 0]:
				var row: PackedVector3Array = []
				for p: Vector3 in rows[i]:
					row.append(p + Vector3(0, 0, -0.006))
				inner.append(row)
			kit.loft(inner, [col.darkened(0.3)], false)
			kit.weigh = Callable()
		"tails":
			for s: float in [-1.0, 1.0]:
				var from: Vector3 = _on(Vector3(s * 0.85, 0.10, 0.50), 0.004)
				kit.ball(from, Vector3(0.016, 0.016, 0.016), Art.c("mint"), 6, 4)
				kit.tube(PackedVector3Array([from, from + Vector3(s * 0.030, 0.0, 0.012), from + Vector3(s * 0.045, -0.045, 0.014), from + Vector3(s * 0.034, -0.095, 0.004)]), [0.014, 0.026, 0.024, 0.008], 7, [col, col.lightened(0.08)])
		"curls":
			for i: int in 16:
				var a: float = i * 2.39996
				var h: float = 0.95 - i * 0.085
				var r: float = sqrt(maxf(1.0 - h * h, 0.0))
				var d: Vector3 = Vector3(cos(a) * r, h, sin(a) * r)
				if hatted and (d.y > 0.10 or d.z < 0.15):
					continue
				if d.z < -0.55 and d.y < 0.55:
					d.y = 0.62
				kit.ball(_on(d, 0.014), Vector3(0.036, 0.034, 0.036), col.lightened(0.02 + 0.05 * (i % 3)), 6, 4)
		"short":
			for q: Array in [[-0.35, 0.10], [0.12, 0.13], [0.52, 0.10]]:
				var from: Vector3 = _on(Vector3(q[0], 0.74, -0.62), 0.004)
				kit.tube(PackedVector3Array([from + Vector3(-0.02, 0.010, 0.02), from, from + Vector3(0.026, -0.010, -0.012), from + Vector3(0.050, -0.032, -0.008)]), [0.012, 0.019, 0.016, 0.005], 5, [col.lightened(0.07)], true, true, 0.6)


func _hang(p: Vector3) -> PackedFloat32Array:
	var a: float = smoothstep(1.40, 1.24, p.y) * 0.7
	return PackedFloat32Array([HumanRig.HEAD, 1.0 - a, HumanRig.CHEST, a])


func _beard(kind: String) -> void:
	kit.gloss = 0.1
	var c: Color = body.tint("beard_colour", look.get("hair_colour", "hair")).lightened(0.04)
	if kind != "moustache":
		var deep: float = 0.020 if kind == "full" else 0.006
		var rows: Array = []
		for q: Array in [[-0.012 if kind == "full" else 0.0, 0.35], [0.010, 0.85], [0.036, 1.18], [0.062, 1.42], [0.085, 1.52], [0.102, 1.56]]:
			var row: PackedVector3Array = []
			for j: int in 13:
				var y: float = q[0]
				var u: float = 1.0 - j / 6.0
				var yaw: float = u * float(q[1])
				# The upper edge runs down from the ears to the corners of the mouth.
				y = lerpf(y, minf(y, 0.050 + y * 0.12), 1.0 - smoothstep(0.35, 0.95, absf(u)))
				var at: Vector3 = head.surface(yaw, maxf(y, 0.004) / HumanHead.TALL)
				at.y = y
				# Leaves the mouth free.
				var gap: float = exp(-pow(at.x / 0.024, 2.0)) * smoothstep(0.030, 0.044, y)
				at += Vector3(at.x, 0, at.z).normalized() * (deep * (1.0 - smoothstep(0.05, 0.10, y)) + 0.003 - gap * 0.045)
				row.append(head.base + at)
			rows.append(row)
		kit.loft(rows, [c.darkened(0.12), c, c, c, c], false)
	if kind != "short":
		for s: float in [-1.0, 1.0]:
			kit.tube(PackedVector3Array([head.on_face(s * 0.002, 0.066, 0.004), head.on_face(s * 0.014, 0.0655, 0.006), head.on_face(s * 0.026, 0.059, 0.005), head.on_face(s * 0.034, 0.050, 0.004)]), [0.0055, 0.0085, 0.0070, 0.0020], 6, [c.lightened(0.06)])


func _hat(kind: String, c: Color) -> void:
	var band: Color = body.tint("hat_band", "leather")
	var at: Vector3 = middle + Vector3(0, 0.045, 0.004)
	var lean: Basis = Basis.from_euler(Vector3(0.10, 0, 0))
	var r: float = maxf(size.x, size.z) + 0.012
	match kind:
		"straw", "wide":
			var wide: float = 0.215 if kind == "straw" else 0.185
			var droop: float = -0.012 if kind == "straw" else -0.045
			kit.lathe(at, lean, PackedVector2Array([Vector2(r, 0.004), Vector2(wide, droop - 0.004), Vector2(wide + 0.004, droop + 0.003), Vector2(r + 0.004, 0.012), Vector2(r + 0.002, 0.040), Vector2(r - 0.008, 0.075), Vector2(r * 0.62, 0.105), Vector2(0.0, 0.112)]), 18, [c.darkened(0.3), c.darkened(0.2), c, c, band if kind == "straw" else c, c, c.lightened(0.05), c.lightened(0.05)])
		"cap":
			kit.lathe(at, lean, PackedVector2Array([Vector2(r - 0.002, -0.004), Vector2(r + 0.004, 0.022), Vector2(r + 0.006, 0.028), Vector2(r + 0.026, 0.052), Vector2(r + 0.010, 0.074), Vector2(0.0, 0.080)]), 16, [band, band, c.darkened(0.15), c, c.lightened(0.04), c])
			_peak(at, lean, r, c.darkened(0.25), 0.055)
		"visor":
			kit.lathe(at, lean, PackedVector2Array([Vector2(r - 0.004, -0.004), Vector2(r + 0.002, 0.000), Vector2(r + 0.002, 0.022), Vector2(r - 0.004, 0.026)]), 18, [c.darkened(0.35)])
			kit.gloss = 0.5
			kit.glow = 0.15
			_peak(at + Vector3(0, 0.004, 0), lean, r, c, 0.085)
			kit.glow = 0.0
		"beanie":
			kit.lathe(at, lean, PackedVector2Array([Vector2(r - 0.004, -0.026), Vector2(r + 0.006, -0.020), Vector2(r + 0.007, 0.012), Vector2(r, 0.016), Vector2(r - 0.008, 0.050), Vector2(r * 0.66, 0.088), Vector2(0.0, 0.100)]), 14, [c.lightened(0.10), c.lightened(0.10), c.lightened(0.10), c, c, c, c])
		"headscarf":
			var rows: Array = []
			for i: int in 5:
				var row: PackedVector3Array = []
				for j: int in 16:
					var a: float = PI - TAU * j / 16.0
					var turn: float = absf(wrapf(a, -PI, PI))
					var from: Vector3 = Vector3(sin(a), lerpf(0.74, -0.55, smoothstep(0.7, 2.6, turn)), -cos(a)).normalized()
					row.append(_on(from.slerp(Vector3(0, 0.96, 0.28).normalized(), i / 4.2), 0.013 + 0.006 * sin(PI * i / 4.0)))
				rows.append(row)
			rows.append(PackedVector3Array([_on(Vector3(0, 0.96, 0.28), 0.015)]))
			kit.loft(rows, [c.darkened(0.18), c, c, c, c.lightened(0.04)])
			var k: Vector3 = _on(Vector3(0, -0.45, 0.85), 0.018)
			kit.ball(k, Vector3(0.020, 0.016, 0.014), c.darkened(0.08), 7, 4)
			for s: float in [-1.0, 1.0]:
				kit.tube(PackedVector3Array([k, k + Vector3(s * 0.028, -0.020, 0.012), k + Vector3(s * 0.040, -0.062, 0.010)]), [0.008, 0.016, 0.012], 5, [c], true, true, 0.3, Vector3(1, 0, 0))


func _peak(at: Vector3, lean: Basis, r: float, c: Color, reach: float) -> void:
	## A curved brim in front only, drawn from both sides.
	var rows: Array = []
	for q: Array in [[r - 0.004, 0.004, 1.0], [r + reach * 0.6, -0.010, 0.86], [r + reach, -0.028, 0.66]]:
		var row: PackedVector3Array = []
		for j: int in 9:
			var a: float = lerpf(-1.15, 1.15, j / 8.0) * q[2]
			var grow: float = r + (float(q[0]) - r) * cos(a * 1.15)
			row.append(at + lean * Vector3(sin(a) * grow, float(q[1]) - 0.010 * absf(sin(a)), -cos(a) * grow))
		rows.append(row)
	kit.loft(rows, [c, c, c.lightened(0.12)], false)
	var under: Array = []
	for row: PackedVector3Array in rows:
		var low: PackedVector3Array = []
		for p: Vector3 in row:
			low.append(p - Vector3(0, 0.003, 0))
		under.append(low)
	under.reverse()
	kit.loft(under, [c.darkened(0.3)], false)
