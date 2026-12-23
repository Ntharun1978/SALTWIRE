class_name IriWeapons
## The shapes of the three weapons and the flask. The grip is at the origin and the working end lies along +Y.


static func _wrap(k: SkinKit, from: float, to: float, r: float, col: Color, turns: int = 9) -> void:
	## A strip wound round a grip. Every turn lies half over the one before.
	k.gloss = 0.35
	var rows: Array = []
	var shades: Array = []
	var step: float = (to - from) / turns
	for i: int in turns:
		for q: Vector2 in [Vector2(0.0, 0.0), Vector2(0.10, 1.0), Vector2(0.75, 0.72)]:
			var row: PackedVector3Array = []
			for j: int in 14:
				var a: float = TAU * j / 14.0
				# The edge runs round the grip like a screw thread.
				var y: float = from + (i + q.x) * step + step * 0.5 * sin(a)
				row.append(Vector3(cos(a) * (r + 0.0022 * q.y), clampf(y, from, to), -sin(a) * (r * 0.9 + 0.0022 * q.y)))
			rows.append(row)
			shades.append(col.darkened(0.45) if q.y == 0.0 else col)
	k.loft(rows, shades, true, true, true)


static func _cap(k: SkinKit, at: Vector3, turn: Basis, r: float, high: float, col: Color, seg: int = 18) -> void:
	k.lathe(at, turn, PackedVector2Array([Vector2(r * 0.90, 0), Vector2(r, high * 0.12), Vector2(r, high * 0.40), Vector2(r * 0.93, high * 0.52), Vector2(r * 0.90, high * 0.75), Vector2(r * 0.70, high * 0.92), Vector2(0.0, high)]), seg, [col])


static func _spin(k: SkinKit, points: Array, seg: int, col: Color, flat: float = 1.0) -> void:
	## Ovals along +Y from (radius, height) pairs.
	var rows: Array = []
	for q: Vector2 in points:
		rows.append(SkinKit.oval(Vector3(0, q.y, 0), Vector3(q.x, 0, 0), Vector3(0, 0, -q.x * flat), seg))
	k.loft(rows, [col])


static func shuttle() -> SkinKit:
	var k: SkinKit = SkinKit.new()
	var brass: Color = Art.c("brass")
	var wood: Color = Art.c("wood")
	k.kind = SkinKit.LEATHER
	_wrap(k, -0.088, 0.078, 0.0160, Art.c("leather"))
	k.kind = SkinKit.METAL
	k.gloss = 0.85
	_cap(k, Vector3(0, -0.084, 0), Basis(Vector3.RIGHT, PI), 0.0215, 0.036, brass)
	_spin(k, [Vector2(0.016, 0.074), Vector2(0.024, 0.077), Vector2(0.030, 0.083), Vector2(0.034, 0.091), Vector2(0.032, 0.099), Vector2(0.026, 0.104)], 20, brass, 0.75)
	# The body of a weaver's shuttle: a wooden boat, blunt at both ends, shod with brass.
	k.kind = SkinKit.WOOD
	k.gloss = 0.55
	var rows: Array = []
	for i: int in 19:
		var t: float = i / 18.0
		var swell: float = pow(sin(PI * (0.10 + 0.80 * t)), 0.62)
		var row: PackedVector3Array = SkinKit.oval(Vector3(0, lerpf(0.100, 0.546, t), 0), Vector3(0.012 + 0.051 * swell, 0, 0), Vector3(0, 0, -0.012 - 0.0195 * swell), 24, 0.86)
		var open: float = smoothstep(0.14, 0.24, t) * smoothstep(0.80, 0.70, t)
		for j: int in row.size():
			# A long hollow on both faces holds the bobbin.
			var across: float = 1.0 - smoothstep(0.45, 0.62, absf(row[j].x) / (0.012 + 0.051 * swell))
			row[j].z *= 1.0 - 0.74 * open * across
		rows.append(row)
	k.loft(rows, [wood])
	k.kind = SkinKit.METAL
	k.gloss = 0.9
	_spin(k, [Vector2(0.032, 0.528), Vector2(0.0385, 0.530), Vector2(0.0385, 0.542), Vector2(0.0365, 0.545), Vector2(0.0365, 0.552), Vector2(0.0385, 0.555), Vector2(0.036, 0.575), Vector2(0.028, 0.597), Vector2(0.016, 0.613), Vector2(0.006, 0.621), Vector2(0.0004, 0.623)], 22, brass, 0.72)
	for s: float in [-1.0, 1.0]:
		k.kind = SkinKit.METAL
		k.gloss = 0.85
		# A brass lip around the hollow and the pin of the bobbin.
		var ring: PackedVector3Array = []
		for j: int in 25:
			var a: float = TAU * j / 24.0
			ring.append(Vector3(cos(a) * 0.0335, 0.322 + sin(a) * 0.132, s * (0.0285 - 0.004 * absf(sin(a)))))
		k.tube(ring, [0.0024], 6, [brass], false, false)
		k.tube(PackedVector3Array([Vector3(0, 0.196, s * 0.018), Vector3(0, 0.450, s * 0.018)]), [0.0035], 8, [Art.c("steel")])
		k.kind = SkinKit.TWILL
		k.gloss = 0.1
		var pts: PackedVector3Array = []
		var radii: Array = []
		for j: int in 15:
			pts.append(Vector3(0, 0.222 + j * 0.0143, s * 0.018))
			radii.append((0.0155 - 0.0065 * pow(absf(j - 7.0) / 7.0, 2.0)) * (1.0 if j % 2 == 0 else 0.90))
		k.tube(pts, radii, 12, [Art.c("teal_light").darkened(0.15)])
	return k


static func needle() -> SkinKit:
	var k: SkinKit = SkinKit.new()
	var steel: Color = Art.c("steel").lightened(0.18)
	k.kind = SkinKit.TWILL
	_wrap(k, -0.075, 0.078, 0.0128, Art.c("teal"), 11)
	k.kind = SkinKit.METAL
	k.gloss = 0.9
	k.lathe(Vector3.ZERO, Basis.IDENTITY, PackedVector2Array([Vector2(0.012, 0.074), Vector2(0.021, 0.078), Vector2(0.025, 0.083), Vector2(0.025, 0.090), Vector2(0.019, 0.094), Vector2(0.014, 0.098), Vector2(0.013, 0.106), Vector2(0.009, 0.110)]), 18, [Art.c("brass")])
	# A sailmaker's point: a round shank that turns three-sided and narrows to nothing.
	var rows: Array = []
	for q: Array in [[0.105, 0.0092, 0.0], [0.30, 0.0094, 0.0], [0.42, 0.0102, 0.2], [0.52, 0.0132, 0.8], [0.62, 0.0134, 1.0], [0.70, 0.0105, 1.0], [0.77, 0.0058, 1.0], [0.815, 0.0016, 1.0], [0.822, 0.0003, 1.0]]:
		var row: PackedVector3Array = []
		for j: int in 12:
			var a: float = TAU * j / 12.0
			var r: float = q[1] * (1.0 - float(q[2]) * 0.30 * (0.5 - 0.5 * cos(a * 3.0)))
			row.append(Vector3(cos(a) * r, q[0], -sin(a) * r))
		rows.append(row)
	k.loft(rows, [steel])
	# The eye, with a tail of cream thread.
	var ring: Array = []
	for i: int in 23:
		var a: float = TAU * i / 22.0
		var out: Vector3 = Vector3(sin(a) * 0.8, -cos(a) * 1.25, 0)
		ring.append(SkinKit.oval(Vector3(0, -0.106, 0) + out * 0.026, out.normalized() * 0.0052, Vector3(0, 0, 0.0052), 8))
	k.loft(ring, [steel])
	k.kind = SkinKit.WOOL
	k.gloss = 0.0
	for s: float in [-1.0, 1.0]:
		k.tube(PackedVector3Array([Vector3(0, -0.130, 0.008 * s), Vector3(0.004 * s, -0.146, 0.001), Vector3(-0.004, -0.172, -0.010 * s), Vector3(0.006 * s, -0.200, -0.012), Vector3(0.010 * s, -0.236, -0.004)]), [0.0030, 0.0034, 0.0030, 0.0028, 0.0010], 6, [Art.c("cream").darkened(0.10)])
	return k


static func great_spool() -> SkinKit:
	var k: SkinKit = SkinKit.new()
	var wood: Color = Art.c("wood_light")
	var dark: Color = Art.c("wood")
	var brass: Color = Art.c("brass")
	k.kind = SkinKit.WOOD
	k.gloss = 0.45
	_spin(k, [Vector2(0.021, -0.47), Vector2(0.0185, -0.42), Vector2(0.0175, -0.17), Vector2(0.0178, 0.12), Vector2(0.0190, 0.50), Vector2(0.0205, 0.90)], 16, dark)
	k.kind = SkinKit.LEATHER
	_wrap(k, -0.40, -0.18, 0.0190, Art.c("leather"), 11)
	_wrap(k, -0.09, 0.10, 0.0190, Art.c("leather"), 10)
	k.kind = SkinKit.METAL
	k.gloss = 0.85
	_cap(k, Vector3(0, -0.455, 0), Basis(Vector3.RIGHT, PI), 0.027, 0.062, brass)
	k.lathe(Vector3(0, 0.505, 0), Basis.IDENTITY, PackedVector2Array([Vector2(0.020, 0), Vector2(0.028, 0.004), Vector2(0.032, 0.012), Vector2(0.029, 0.018), Vector2(0.029, 0.034), Vector2(0.032, 0.040), Vector2(0.028, 0.050), Vector2(0.021, 0.056)]), 18, [brass])
	# The reel is the hammer head. It lies across the pole, along the swing.
	var at: Vector3 = Vector3(0, 0.715, 0)
	var turn: Basis = Basis(Vector3.BACK, -PI / 2.0)
	var thread: PackedVector2Array = []
	var shades: Array = []
	for i: int in 25:
		var h: float = lerpf(-0.146, 0.146, i / 24.0)
		thread.append(Vector2(0.131 + 0.006 * cos(h * 88.0) + (0.0022 if i % 2 == 0 else -0.0022), h))
		var shade: Color = Art.c("teal_light").darkened(0.12) if absf(h) < 0.050 else Art.c("cream").darkened(0.14)
		shades.append(shade if i % 2 == 0 else shade.darkened(0.22))
	k.kind = SkinKit.TWILL
	k.gloss = 0.1
	k.lathe(at, turn, thread, 32, shades)
	for s: float in [-1.0, 1.0]:
		var t: Basis = turn if s > 0.0 else Basis(Vector3.BACK, PI / 2.0)
		k.kind = SkinKit.WOOD
		k.gloss = 0.4
		k.lathe(at, t, PackedVector2Array([Vector2(0.115, 0.135), Vector2(0.170, 0.142), Vector2(0.183, 0.148), Vector2(0.186, 0.156), Vector2(0.186, 0.182)]), 32, [wood.darkened(0.2), wood, wood, wood, wood])
		k.lathe(at, t, PackedVector2Array([Vector2(0.158, 0.207), Vector2(0.150, 0.204), Vector2(0.066, 0.202), Vector2(0.058, 0.206)]), 28, [dark, wood, wood.darkened(0.12), dark])
		k.kind = SkinKit.METAL
		k.gloss = 0.85
		k.lathe(at, t, PackedVector2Array([Vector2(0.183, 0.176), Vector2(0.190, 0.178), Vector2(0.193, 0.183), Vector2(0.193, 0.204), Vector2(0.189, 0.210), Vector2(0.178, 0.213), Vector2(0.158, 0.212), Vector2(0.155, 0.204)]), 36, [brass])
		k.lathe(at, t, PackedVector2Array([Vector2(0.060, 0.202), Vector2(0.061, 0.212), Vector2(0.057, 0.218), Vector2(0.044, 0.221), Vector2(0.040, 0.230), Vector2(0.030, 0.236), Vector2(0.0, 0.238)]), 22, [brass])
		for i: int in 8:
			var a: float = TAU * i / 8.0
			k.lathe(at + t * Vector3(cos(a) * 0.168, 0.212, sin(a) * 0.168), t, PackedVector2Array([Vector2(0.006, 0), Vector2(0.0048, 0.0028), Vector2(0.0, 0.0042)]), 7, [brass])
	return k


static func flask() -> SkinKit:
	var k: SkinKit = SkinKit.new()
	var brass: Color = Art.c("brass")
	k.kind = SkinKit.METAL
	k.gloss = 0.85
	k.lathe(Vector3.ZERO, Basis.IDENTITY, PackedVector2Array([Vector2(0.0, -0.055), Vector2(0.030, -0.055), Vector2(0.036, -0.051), Vector2(0.040, -0.040), Vector2(0.041, -0.030)]), 22, [brass])
	k.lathe(Vector3.ZERO, Basis.IDENTITY, PackedVector2Array([Vector2(0.039, 0.020), Vector2(0.036, 0.034), Vector2(0.025, 0.046), Vector2(0.0145, 0.055), Vector2(0.0135, 0.072), Vector2(0.018, 0.074), Vector2(0.0188, 0.077), Vector2(0.0188, 0.088), Vector2(0.016, 0.092), Vector2(0.0, 0.093)]), 22, [brass])
	k.kind = SkinKit.LEATHER
	k.gloss = 0.4
	k.lathe(Vector3.ZERO, Basis.IDENTITY, PackedVector2Array([Vector2(0.040, -0.033), Vector2(0.0432, -0.031), Vector2(0.0438, -0.010), Vector2(0.0428, 0.012), Vector2(0.0405, 0.024), Vector2(0.038, 0.025)]), 22, [Art.c("teal")])
	return k
