class_name PersonProps
extends RefCounted
## What people carry. A thing in the hand is built around the palm and follows the hand bone.

var body: PersonBody
var kit: SkinKit


func _init(b: PersonBody) -> void:
	body = b
	kit = b.kit


func _palm(s: int) -> Transform3D:
	## x along the fingers, y out past the thumb.
	var f: Vector3 = Vector3(sin(HumanRig.ARM_SLOPE) * HumanParts.side(s), -cos(HumanRig.ARM_SLOPE), 0)
	var inward: Vector3 = Vector3(-cos(HumanRig.ARM_SLOPE) * HumanParts.side(s), -sin(HumanRig.ARM_SLOPE), 0)
	var thumb: Vector3 = Vector3(0, 0, -1)
	return Transform3D(Basis(f, thumb, f.cross(thumb)), body.rig.rest[HumanRig.HAND_L if s == 0 else HumanRig.HAND_R] + f * 0.078 + inward * 0.030)


func _of(made_of: int, gloss: float = 0.2) -> void:
	kit.kind = made_of
	kit.gloss = gloss


func add(id: String) -> void:
	match id:
		"oar": _oar()
		"ledger": _ledger()
		"fish": _fish()
		"punch", "mallet", "baton": _tool(id)
		"lantern": _lantern()
		"flag": _flag()
		"can": _can()
		"basket":
			kit.bone = HumanRig.SIDE
			_basket(Vector3(-0.255, 0.86, 0.03))
		"tray": _tray()
		"sack": _sack()
	kit.xf = Transform3D.IDENTITY
	kit.kind = -1
	kit.gloss = 0.0
	kit.glow = 0.0
	kit.bone = 0
	kit.reach = 2


func _oar() -> void:
	# Teo's folding oar, strapped across his back.
	var pale: Color = Art.c("wood_light")
	kit.bone = HumanRig.CHEST
	var a: Vector3 = Vector3(0.30, 0.78, 0.172)
	var b: Vector3 = Vector3(-0.24, 1.52, 0.172)
	_of(SkinKit.WOOD, 0.35)
	kit.tube(PackedVector3Array([a, a.lerp(b, 0.3), a.lerp(b, 0.62), b]), [0.016, 0.0155, 0.015, 0.017], 10, [pale])
	var d: Vector3 = (b - a).normalized()
	var side: Vector3 = Vector3(d.y, -d.x, 0)
	# The blade is thin at its edges and thick along the middle.
	var rows: Array = []
	for q: Array in [[0.00, 0.020, 0.010], [0.02, 0.046, 0.010], [0.10, 0.060, 0.011], [0.24, 0.058, 0.012], [0.36, 0.036, 0.013], [0.43, 0.017, 0.014]]:
		rows.append(SkinKit.oval(a + d * (float(q[0]) - 0.02), side * q[1], side.cross(d) * q[2], 12, 0.8))
	kit.loft(rows, [Art.c("wood").lightened(0.1)], true, true, true)
	_of(SkinKit.METAL, 0.7)
	kit.tube(PackedVector3Array([a.lerp(b, 0.49), a.lerp(b, 0.495), a.lerp(b, 0.55), a.lerp(b, 0.555)]), [0.0185, 0.021, 0.021, 0.0185], 10, [Art.c("brass")], false, false)
	_of(SkinKit.LEATHER, 0.4)
	for t: float in [0.40, 0.66]:
		kit.tube(PackedVector3Array([a.lerp(b, t), a.lerp(b, t + 0.03)]), [0.0205], 10, [Art.c("leather")], true, true)


func _ledger() -> void:
	kit.bone = HumanRig.HAND_L
	kit.xf = _palm(0)
	_of(SkinKit.LEATHER, 0.4)
	var teal: Color = Art.c("teal")
	kit.slab(Vector3(-0.02, 0.03, 0.036), Basis.IDENTITY, Vector3(0.235, 0.170, 0.004), teal, 0.4)
	kit.slab(Vector3(-0.02, 0.03, 0.008), Basis.IDENTITY, Vector3(0.235, 0.170, 0.004), teal, 0.4)
	kit.slab(Vector3(-0.02, -0.053, 0.022), Basis.IDENTITY, Vector3(0.235, 0.008, 0.032), teal.darkened(0.1), 0.45)
	_of(SkinKit.WOOD, 0.0)
	kit.slab(Vector3(-0.02, 0.028, 0.022), Basis.IDENTITY, Vector3(0.226, 0.158, 0.026), Art.c("paper"), 0.1)
	_of(SkinKit.METAL, 0.7)
	for x: float in [-0.13, 0.09]:
		for y: float in [0.108]:
			kit.slab(Vector3(x, y, 0.022), Basis.IDENTITY, Vector3(0.018, 0.016, 0.035), Art.c("brass"), 0.3)


func _fish() -> void:
	kit.bone = HumanRig.HAND_L
	kit.xf = _palm(0)
	_of(SkinKit.LEATHER, 0.95)
	var back: Color = Art.c("slate")
	var pale: Color = Art.c("steel").lightened(0.15)
	var rows: Array = []
	var cols: Array = []
	for q: Array in [[0.045, 0.004, 0.003], [0.036, 0.014, 0.009], [0.015, 0.025, 0.015], [-0.02, 0.034, 0.019], [-0.07, 0.039, 0.021], [-0.12, 0.034, 0.018], [-0.17, 0.023, 0.012], [-0.215, 0.012, 0.006], [-0.235, 0.010, 0.004]]:
		rows.append(SkinKit.oval(Vector3(0, q[0], 0), Vector3(q[1], 0, 0), Vector3(0, 0, -float(q[2])), 12))
		var line: PackedColorArray = []
		for j: int in 12:
			line.append(back.lerp(pale, smoothstep(0.35, -0.35, cos(TAU * j / 12.0))))
		cols.append(line)
	rows.reverse()
	cols.reverse()
	kit.loft(rows, cols, true, true, true)
	for s: float in [-1.0, 1.0]:
		kit.fan(_turned([Vector3(0.0, -0.225, 0.001 * s), Vector3(0.036, -0.285, 0.001 * s), Vector3(0.004, -0.262, 0.001 * s), Vector3(-0.034, -0.288, 0.001 * s)], s), back)
		kit.fan(_turned([Vector3(0.032, -0.02, 0.001 * s), Vector3(0.036, -0.09, 0.001 * s), Vector3(0.060, -0.085, 0.001 * s), Vector3(0.052, -0.045, 0.001 * s)], -s), back)
		_of(SkinKit.METAL, 0.9)
		kit.ball(Vector3(0.006, 0.018, 0.0135 * s), Vector3(0.0045, 0.0045, 0.0025), Color(0.02, 0.02, 0.02), 7, 4)
		_of(SkinKit.LEATHER, 0.95)


func _turned(p: Array, s: float) -> PackedVector3Array:
	if s > 0.0:
		p.reverse()
	return PackedVector3Array(p)


func _tool(id: String) -> void:
	var pale: Color = Art.c("wood_light")
	kit.bone = HumanRig.HAND_R
	kit.xf = _palm(1)
	if id == "mallet":
		_of(SkinKit.WOOD, 0.35)
		kit.tube(PackedVector3Array([Vector3(0, -0.09, 0), Vector3(0, -0.05, 0), Vector3(0, 0.05, 0), Vector3(0, 0.20, 0)]), [0.0150, 0.0135, 0.0125, 0.0115], 10, [pale])
		kit.lathe(Vector3(0, 0.235, 0), Basis(Vector3.BACK, PI / 2.0), PackedVector2Array([Vector2(0, -0.070), Vector2(0.034, -0.070), Vector2(0.040, -0.062), Vector2(0.041, 0.0), Vector2(0.040, 0.062), Vector2(0.034, 0.070), Vector2(0, 0.070)]), 14, [Art.c("wood")])
		_of(SkinKit.METAL, 0.5)
		for x: float in [-0.045, 0.045]:
			kit.lathe(Vector3(x, 0.235, 0), Basis(Vector3.BACK, PI / 2.0), PackedVector2Array([Vector2(0.040, -0.006), Vector2(0.0425, -0.005), Vector2(0.0425, 0.005), Vector2(0.040, 0.006)]), 14, [Art.c("steel")])
	elif id == "baton":
		_of(SkinKit.LEATHER, 0.4)
		kit.tube(PackedVector3Array([Vector3(0, -0.06, 0), Vector3(0, -0.045, 0), Vector3(0, -0.01, 0), Vector3(0, 0.0, 0)]), [0.010, 0.0135, 0.0105, 0.006], 10, [Art.c("leather")])
		_of(SkinKit.WOOD, 0.6)
		kit.tube(PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, 0.30, 0)]), [0.0050, 0.0028], 7, [Art.c("cream")])
	else:
		_of(SkinKit.METAL, 0.75)
		var brass: Color = Art.c("brass")
		kit.tube(PackedVector3Array([Vector3(0.012, -0.045, 0), Vector3(0.016, 0.0, 0), Vector3(0.010, 0.055, 0), Vector3(0.004, 0.085, 0)]), [0.007, 0.008, 0.008, 0.010], 8, [brass])
		kit.tube(PackedVector3Array([Vector3(-0.032, -0.045, 0), Vector3(-0.024, 0.0, 0), Vector3(-0.010, 0.055, 0), Vector3(0.0, 0.085, 0)]), [0.007, 0.008, 0.008, 0.010], 8, [brass])
		kit.lathe(Vector3(0.002, 0.080, 0), Basis(Vector3.RIGHT, PI / 2.0), PackedVector2Array([Vector2(0, -0.011), Vector2(0.011, -0.011), Vector2(0.011, 0.011), Vector2(0, 0.011)]), 10, [brass.darkened(0.2)])
		kit.slab(Vector3(0.004, 0.112, 0), Basis.IDENTITY, Vector3(0.020, 0.050, 0.016), brass, 0.35)


func _lantern() -> void:
	var brass: Color = Art.c("brass")
	kit.bone = HumanRig.HAND_L
	kit.xf = _palm(0) * Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2.0 - 0.1)), Vector3.ZERO)
	var at: Vector3 = Vector3(0, -0.29, 0)
	_of(SkinKit.METAL, 0.6)
	kit.lathe(at, Basis.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.054, 0.0), Vector2(0.058, 0.004), Vector2(0.057, 0.018), Vector2(0.048, 0.024), Vector2(0.040, 0.026)]), 16, [brass])
	kit.lathe(at, Basis.IDENTITY, PackedVector2Array([Vector2(0.046, 0.140), Vector2(0.060, 0.144), Vector2(0.058, 0.150), Vector2(0.040, 0.170), Vector2(0.024, 0.190), Vector2(0.026, 0.198), Vector2(0.012, 0.206), Vector2(0.0, 0.207)]), 16, [brass])
	for i: int in 4:
		var a: float = TAU * (i + 0.5) / 4.0
		var d: Vector3 = Vector3(cos(a), 0, sin(a)) * 0.051
		kit.tube(PackedVector3Array([at + d + Vector3(0, 0.02, 0), at + d + Vector3(0, 0.145, 0)]), [0.0026], 5, [brass], false, false)
	kit.tube(PackedVector3Array([at + Vector3(0.050, 0.150, 0), at + Vector3(0.050, 0.220, 0), at + Vector3(0.030, 0.270, 0), at + Vector3(0, 0.290, 0), at + Vector3(-0.030, 0.270, 0), at + Vector3(-0.050, 0.220, 0), at + Vector3(-0.050, 0.150, 0)]), [0.0028], 5, [brass])
	kit.kind = SkinKit.GLOW
	kit.glow = 1.0
	kit.lathe(at, Basis.IDENTITY, PackedVector2Array([Vector2(0.034, 0.024), Vector2(0.043, 0.050), Vector2(0.044, 0.110), Vector2(0.036, 0.142)]), 14, [Art.c("glow")])
	kit.glow = 0.0


func _flag() -> void:
	kit.bone = HumanRig.HAND_R
	kit.xf = _palm(1)
	_of(SkinKit.WOOD, 0.3)
	kit.tube(PackedVector3Array([Vector3(0, -0.10, 0), Vector3(0, 0.42, 0)]), [0.009, 0.008], 9, [Art.c("wood_light")])
	_of(SkinKit.CLOTH, 0.0)
	for s: float in [-1.0, 1.0]:
		var rows: Array = []
		for j: int in 4:
			var row: PackedVector3Array = []
			for i: int in 8:
				var u: float = i / 7.0
				row.append(Vector3(0.006 + 0.19 * u, 0.215 + 0.065 * j - 0.02 * u * u, 0.016 * sin(u * 6.5 + j * 0.5) * u + 0.0012 * s))
			if s < 0.0:
				row.reverse()
			rows.append(row)
		kit.loft(rows, [Art.c("lilac")], false)


func _can() -> void:
	kit.bone = HumanRig.HAND_R
	kit.xf = _palm(1) * Transform3D(Basis.from_euler(Vector3(0, 0, -PI / 2.0 - 0.1)), Vector3.ZERO)
	var tin: Color = Art.c("steel")
	var at: Vector3 = Vector3(0, -0.26, 0)
	_of(SkinKit.METAL, 0.35)
	kit.lathe(at, Basis.IDENTITY, PackedVector2Array([Vector2(0.0, 0.002), Vector2(0.066, 0.0), Vector2(0.069, 0.006), Vector2(0.067, 0.012), Vector2(0.063, 0.070), Vector2(0.065, 0.074), Vector2(0.061, 0.130), Vector2(0.063, 0.134), Vector2(0.057, 0.134), Vector2(0.056, 0.110), Vector2(0.0, 0.108)]), 18, [tin, tin, tin, tin, tin, tin, tin, tin, tin, tin.darkened(0.5), tin.darkened(0.6)])
	kit.tube(PackedVector3Array([at + Vector3(0, 0.030, 0.058), at + Vector3(0, 0.080, 0.110), at + Vector3(0, 0.140, 0.160), at + Vector3(0, 0.165, 0.188)]), [0.014, 0.011, 0.009, 0.009], 9, [tin])
	kit.lathe(at + Vector3(0, 0.168, 0.192), Basis(Vector3.RIGHT, 0.75), PackedVector2Array([Vector2(0.009, 0.0), Vector2(0.026, 0.020), Vector2(0.024, 0.024), Vector2(0.0, 0.026)]), 12, [tin])
	kit.tube(PackedVector3Array([at + Vector3(0, 0.132, 0.048), at + Vector3(0, 0.205, 0.052), at + Vector3(0, 0.250, 0.026), at + Vector3(0, 0.260, -0.004), at + Vector3(0, 0.235, -0.040), at + Vector3(0, 0.132, -0.056)]), [0.0055], 7, [tin])


func _tray() -> void:
	kit.bone = HumanRig.HAND_L
	kit.xf = _palm(0) * Transform3D(Basis.from_euler(Vector3(0, 0, -PI / 2.0)), Vector3(0.0, 0.02, -0.03))
	_of(SkinKit.WOOD, 0.3)
	kit.slab(Vector3.ZERO, Basis.IDENTITY, Vector3(0.26, 0.018, 0.34), Art.c("wood_light"), 0.3)
	_of(SkinKit.LEATHER, 0.3)
	for i: int in 5:
		kit.ball(Vector3(-0.06 + 0.12 * (i % 2), 0.030, -0.11 + 0.055 * i), Vector3(0.040, 0.028, 0.034), Art.c("sand").darkened(0.12), 10, 6)


func _sack() -> void:
	kit.bone = HumanRig.CHEST
	_of(SkinKit.CLOTH)
	var c: Color = Art.c("linen").darkened(0.08)
	var rows: Array = []
	var path: Array = [[Vector3(0.10, 0.99, 0.215), 0.050], [Vector3(0.10, 1.00, 0.215), 0.098], [Vector3(0.085, 1.05, 0.225), 0.124], [Vector3(0.07, 1.11, 0.23), 0.132], [Vector3(0.05, 1.19, 0.215), 0.122], [Vector3(0.045, 1.26, 0.185), 0.088], [Vector3(0.05, 1.31, 0.15), 0.050], [Vector3(0.055, 1.335, 0.125), 0.028], [Vector3(0.06, 1.35, 0.105), 0.032], [Vector3(0.07, 1.375, 0.085), 0.048]]
	for i: int in path.size():
		var row: PackedVector3Array = SkinKit.oval(path[i][0], Vector3(path[i][1], 0, 0), Vector3(0, -0.25, -0.85) * float(path[i][1]), 16)
		for j: int in 16:
			var crease: float = 1.0 + 0.05 * sin(j * 2.3 + i * 0.9) + 0.10 * sin(j * PI) * clampf(i - 5.0, 0.0, 1.0)
			row[j] = (path[i][0] as Vector3) + (row[j] - (path[i][0] as Vector3)) * crease
		rows.append(row)
	kit.loft(rows, [c], true, true, false)
	kit.tube(PackedVector3Array([Vector3(0.028, 1.335, 0.118), Vector3(0.055, 1.350, 0.092), Vector3(0.086, 1.338, 0.122), Vector3(0.056, 1.318, 0.158), Vector3(0.028, 1.335, 0.118)]), [0.0065], 6, [Art.c("wood")], false, false)


func _basket(at: Vector3) -> void:
	## Woven rods: the rows bulge in and out in turn, and a rope-like rim closes the top.
	var c: Color = Art.c("wood_light")
	_of(SkinKit.CLOTH, 0.1)
	var rows: Array = []
	var cols: Array = []
	rows.append(PackedVector3Array([at + Vector3(0, -0.078, 0)]))
	cols.append(c.darkened(0.3))
	for i: int in 5:
		var t: float = i / 4.0
		var r: float = lerpf(0.074, 0.098, sin(t * 1.4))
		var row: PackedVector3Array = []
		for j: int in 14:
			var a: float = -TAU * j / 14.0
			var bulge: float = 0.004 * (1.0 if (i + j) % 2 == 0 else -1.0)
			row.append(at + Vector3(cos(a) * (r + bulge), lerpf(-0.076, 0.045, t), sin(a) * (r + bulge)))
		rows.append(row)
		cols.append(c.darkened(0.12 if i % 2 == 0 else 0.0))
	for q: Array in [[0.104, 0.050], [0.100, 0.061], [0.088, 0.055]]:
		rows.append(SkinKit.oval(at + Vector3(0, q[1], 0), Vector3(q[0], 0, 0), Vector3(0, 0, -float(q[0])), 14))
		cols.append(c.lightened(0.05) if float(q[0]) > 0.09 else c.darkened(0.5))
	rows.append(PackedVector3Array([at + Vector3(0, 0.015, 0)]))
	cols.append(c.darkened(0.6))
	kit.loft(rows, cols)
	kit.reach = 1
	kit.tube(PackedVector3Array([at + Vector3(0, 0.045, -0.098), at + Vector3(0.02, 0.110, -0.075), at + Vector3(0.03, 0.145, -0.03), at + Vector3(0.03, 0.145, 0.03), at + Vector3(0.02, 0.110, 0.075), at + Vector3(0, 0.045, 0.098)]), [0.0075], 5, [c.darkened(0.1)])
	_of(SkinKit.LEATHER, 0.6)
	for i: int in 5:
		var a: float = i * 1.57
		var r: float = 0.050 if i < 4 else 0.0
		kit.ball(at + Vector3(cos(a) * r, 0.052 + (0.016 if i == 4 else 0.0), sin(a) * r), Vector3(0.037, 0.034, 0.037), [Art.c("leaf_light"), Art.c("plum"), Art.c("moss")][i % 3], 7, 3)
