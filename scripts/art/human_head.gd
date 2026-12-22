class_name HumanHead
extends RefCounted
## A sculpted head and a drawn face. The face shapes lie on the sculpted surface, so they never float or sink.
## Look keys: skin, lip, iris, hair (colours), width, jaw, nose, eye, brow, lash, blush, age, segments.

## Height of the head from under the chin to the crown.
const TALL: float = 0.262
## height share, half width, front depth, back depth
const SHAPE: Array = [
	[0.00, 0.012, 0.052, 0.000], [0.035, 0.030, 0.074, 0.012], [0.09, 0.044, 0.083, 0.030], [0.17, 0.063, 0.084, 0.047],
	[0.26, 0.077, 0.085, 0.066], [0.36, 0.086, 0.086, 0.083], [0.46, 0.0910, 0.086, 0.096], [0.56, 0.0935, 0.090, 0.104],
	[0.66, 0.0945, 0.091, 0.107], [0.76, 0.090, 0.085, 0.102], [0.86, 0.076, 0.070, 0.086], [0.94, 0.051, 0.046, 0.057], [1.0, 0.0, 0.0, 0.0]]

var look: Dictionary
var base: Vector3
var kit: SkinKit
var _eye: Transform3D
var _sag: float = 0.0


func _init(k: SkinKit, at: Vector3, l: Dictionary) -> void:
	kit = k
	base = at
	look = l


func _shape(h: float) -> Vector3:
	var i: int = 0
	while i < SHAPE.size() - 2 and h > SHAPE[i + 1][0]:
		i += 1
	var t: float = clampf((h - SHAPE[i][0]) / (SHAPE[i + 1][0] - SHAPE[i][0]), 0.0, 1.0)
	var out: Vector3 = Vector3.ZERO
	for c: int in 3:
		var a: float = SHAPE[maxi(i - 1, 0)][c + 1]
		var d: float = SHAPE[mini(i + 2, SHAPE.size() - 1)][c + 1]
		out[c] = maxf(cubic_interpolate(SHAPE[i][c + 1], SHAPE[i + 1][c + 1], a, d, t), 0.0)
	var jaw: float = look.get("jaw", 1.0)
	out.x *= lerpf(jaw, look.get("width", 1.0), smoothstep(0.05, 0.42, h))
	return out


static func _bump(x: float, y: float, cx: float, cy: float, sx: float, sy: float) -> float:
	return exp(-pow((x - cx) / sx, 2.0) - pow((y - cy) / sy, 2.0))


func surface(yaw: float, h: float) -> Vector3:
	## A point on the skin. yaw 0 is straight ahead and grows towards the right ear.
	var s: Vector3 = _shape(h)
	var front: float = cos(yaw)
	var x: float = signf(sin(yaw)) * pow(absf(sin(yaw)), 0.92) * s.x
	var z: float = -front * s.y if front > 0.0 else -front * s.z
	var p: Vector3 = Vector3(x, h * TALL, z)
	if front > 0.2:
		var ax: float = absf(x)
		var y: float = p.y
		var nose: float = look.get("nose", 1.0)
		# Sockets, cheekbones, brow, nose, lips and chin.
		p.z += 0.0065 * _bump(ax, y, 0.031, 0.121, 0.017, 0.013)
		p.z += 0.0030 * _bump(ax, y, 0.011, 0.122, 0.007, 0.012)
		p.z -= 0.0045 * _bump(ax, y, 0.047, 0.094, 0.017, 0.016) * look.get("cheek", 1.0)
		p.z -= 0.0030 * _bump(ax, y, 0.022, 0.150, 0.026, 0.009)
		p.z -= 0.0080 * _bump(ax, y, 0.0, 0.112, 0.0075, 0.022) * nose
		p.z -= 0.0150 * _bump(ax, y, 0.0, 0.0855, 0.0085, 0.0085) * nose
		p.z -= 0.0060 * _bump(ax, y, 0.0100, 0.0810, 0.0050, 0.0050) * nose
		p.z += 0.0035 * _bump(ax, y, 0.0, 0.0715, 0.018, 0.0045)
		p.z -= 0.0052 * _bump(ax, y, 0.0, 0.0560, 0.016, 0.0055)
		p.z -= 0.0058 * _bump(ax, y, 0.0, 0.0440, 0.013, 0.0055)
		p.z += 0.0030 * _bump(ax, y, 0.0, 0.0330, 0.016, 0.0050)
		p.z -= 0.0040 * _bump(ax, y, 0.0, 0.0170, 0.013, 0.0090)
	return p


func on_face(x: float, y: float, lift: float = 0.0) -> Vector3:
	## The skin straight in front of (x, y), measured from the chin. Returned in body space.
	var h: float = y / TALL
	var lo: float = 0.0
	var hi: float = PI / 2.0
	for i: int in 14:
		var mid: float = (lo + hi) / 2.0
		if surface(mid, h).x < absf(x):
			lo = mid
		else:
			hi = mid
	var p: Vector3 = surface(lo, h)
	var out: Vector3 = Vector3(p.x * 0.9, 0, p.z).normalized()
	p += out * lift
	return base + Vector3(p.x * (1.0 if x >= 0.0 else -1.0), p.y, p.z)


func build() -> void:
	var seg: int = look.get("segments", 26)
	var heights: Array = [0.0, 0.03, 0.07, 0.115, 0.155, 0.19, 0.225, 0.265, 0.295, 0.32, 0.345, 0.39, 0.44, 0.49, 0.55, 0.62, 0.74, 0.88, 1.0]
	if seg < 24:
		heights = [0.0, 0.035, 0.10, 0.16, 0.205, 0.255, 0.30, 0.335, 0.39, 0.46, 0.53, 0.62, 0.76, 1.0]
	var skin: Color = look["skin"]
	var lip: Color = look["lip"]
	var rose: Color = skin.lerp(lip, 0.45)
	var rows: Array = []
	var cols: Array = []
	for h: float in heights:
		var row: PackedVector3Array = []
		var shade: PackedColorArray = []
		if h == 0.0 or h == 1.0:
			rows.append(PackedVector3Array([base + surface(0.0 if h == 0.0 else PI, h)]))
			cols.append(skin)
			continue
		for j: int in seg:
			# Counter-clockwise from above, with more points across the face.
			var yaw: float = _spread(float(j) / seg)
			var p: Vector3 = surface(yaw, h)
			row.append(base + p)
			var c: Color = skin
			if cos(yaw) > 0.0:
				var ax: float = absf(p.x)
				c = c.lerp(rose, 0.42 * _bump(ax, p.y, 0.047, 0.090, 0.017, 0.013) * look.get("blush", 1.0))
				c = c.lerp(rose, 0.30 * _bump(ax, p.y, 0.0, 0.0855, 0.010, 0.008))
				c = c.lerp(skin.darkened(0.25), 0.5 * _bump(ax, p.y, 0.030, 0.128, 0.016, 0.009))
			shade.append(c)
		rows.append(row)
		cols.append(shade)
	kit.gloss = 0.10
	kit.loft(rows, cols)
	kit.gloss = 0.0


static func _spread(t: float) -> float:
	## Even steps in, face-heavy angles out. Runs counter-clockwise from above, starting at the back.
	var u: float = t * 2.0 - 1.0
	return -PI * signf(u) * (0.52 * absf(u) + 0.48 * pow(absf(u), 2.4))


func ears(size: float = 1.0) -> void:
	var skin: Color = look["skin"]
	for s: float in [-1.0, 1.0]:
		var at: Vector3 = base + Vector3(s * 0.089 * look.get("width", 1.0), 0.108, 0.012)
		var tilt: Basis = Basis.from_euler(Vector3(-0.18, s * 0.45, s * -0.10))
		kit.ball(at, Vector3(0.0085, 0.029, 0.0175) * size, skin, 8, 5, tilt)
		kit.ball(at + tilt * Vector3(s * 0.005, 0.003, -0.002) * size, Vector3(0.006, 0.018, 0.0095) * size, skin.darkened(0.28), 6, 4, tilt)


func _aim_eye(s: float, cx: float, cy: float, half: float) -> void:
	## Each eye is drawn on its own shallow dome that clears the skin, so its layers always stack in order.
	var inner: Vector3 = on_face(s * (cx - half), cy)
	var outer: Vector3 = on_face(s * (cx + half), cy)
	var across: Vector3 = (outer - inner).normalized()
	var out: Vector3 = across.cross(Vector3.UP).normalized() * -s
	var mid: Vector3 = (inner + outer) / 2.0
	var sag: float = maxf((on_face(s * cx, cy) - mid).dot(out), 0.0008)
	for y: float in [-0.012, 0.012]:
		sag = maxf(sag, (on_face(s * cx, cy + y) - mid).dot(out) + 0.0006)
	_eye = Transform3D(Basis(across, Vector3.UP, out), mid + out * (sag + 0.0014))
	_sag = sag / (half * half)


func _on_eye(x: float, y: float, lift: float) -> Vector3:
	return _eye * Vector3(x, y, lift - x * x * _sag * 0.9 - y * y * 2.5)


func _lid(t: float, top: bool, wide: float, tall: float) -> Vector2:
	## The eye opening from the inner corner (t 0) to the outer corner (t 1).
	var x: float = (t - 0.5) * wide
	var arch: float = pow(sin(PI * pow(t, 0.92 if top else 1.15)), 0.62 if top else 0.8)
	var tilt: float = (t - 0.5) * tall * 0.24
	return Vector2(x, arch * tall * (0.56 if top else -0.44) + tilt)


func eyes(eye_bone: int, gaze_bone: int, brow_bone: int) -> void:
	var size: float = look.get("eye", 1.0)
	var wide: float = 0.0345 * size
	var tall: float = 0.0225 * size * look.get("eye_open", 1.0)
	var cx: float = 0.0335
	var cy: float = 0.121
	var simple: bool = look.get("simple", false)
	var n: int = 7 if simple else 9
	var ink: Color = look.get("lash_colour", Art.c("hair"))
	for s: float in [-1.0, 1.0]:
		_aim_eye(s, cx, cy, wide / 2.0)
		var rim: PackedVector3Array = []
		for i: int in n:
			var q: Vector2 = _lid(float(i) / (n - 1), false, wide, tall)
			rim.append(_on_eye(q.x, q.y, 0.0))
		for i: int in range(n - 2, 0, -1):
			var q: Vector2 = _lid(float(i) / (n - 1), true, wide, tall)
			rim.append(_on_eye(q.x, q.y, 0.0))
		if s > 0.0:
			rim.reverse()
		kit.bone = eye_bone
		kit.glow = 0.30
		kit.gloss = 0.0
		kit.fan(rim, Art.c("pearl").darkened(0.02), Art.c("pearl").darkened(0.16))
		# Iris, pupil and highlights, cut to the shape of the lids.
		kit.bone = gaze_bone
		var iris: Color = look["iris"]
		var round_seg: int = 10 if simple else 12
		if not simple:
			_disc(s, 0.0, 0.0, 0.0122 * size, wide, tall, 0.0006, iris.darkened(0.55), iris.darkened(0.68), round_seg)
		_disc(s, 0.0, -0.0004, (0.0114 if simple else 0.0098) * size, wide, tall, 0.0010, iris.darkened(0.10), iris.darkened(0.55 if simple else 0.38), round_seg)
		_disc(s, 0.0, 0.0004, 0.0058 * size, wide, tall, 0.0014, Art.c("hair").darkened(0.4), Art.c("hair").darkened(0.4), 7 if simple else 9)
		kit.glow = 1.0
		_disc(s, -s * 0.0040, 0.0044, 0.0029 * size, wide, tall, 0.0019, Art.c("pearl"), Art.c("pearl"), 5 if simple else 7)
		if not simple:
			_disc(s, s * 0.0040, -0.0045, 0.0014 * size, wide, tall, 0.0019, Art.c("pearl"), Art.c("pearl"), 5)
		kit.glow = 0.0
		kit.bone = eye_bone
		# Upper lashes thicken towards the outer corner and end in a small wing.
		var lash: float = look.get("lash", 1.0)
		var rows: Array = []
		for i: int in n + 1:
			var t: float = float(i) / (n - 1)
			var q: Vector2 = _lid(minf(t, 1.0), true, wide, tall)
			var thick: float = lerpf(0.0016, 0.0044, sin(PI * clampf(t * 0.8, 0.0, 1.0))) * lash
			if i == n:
				q += Vector2(0.0052, 0.0034) * lash
				thick = 0.0002
			var lo: Vector3 = _on_eye(q.x, q.y - 0.0022 * sin(PI * minf(t, 1.0)), 0.0022)
			var hi: Vector3 = _on_eye(q.x * 1.02, q.y + thick, 0.0016)
			rows.append(PackedVector3Array([lo, hi] if s > 0.0 else [hi, lo]))
		kit.loft(rows, [ink], false)
		# The fold above and the soft lower edge.
		if simple:
			_brow(s, brow_bone, cx, cy + 0.0265)
			continue
		_line(s, 0.0050 * size, true, wide * 1.04, tall, 0.0009, (look["skin"] as Color).darkened(0.42), 0.0010)
		_line(s, -0.0006, false, wide * 0.94, tall, 0.0008, (look["skin"] as Color).darkened(0.48), 0.0012)
		_brow(s, brow_bone, cx, cy + 0.0265)
	kit.glow = 0.0


func _disc(s: float, x: float, y: float, r: float, wide: float, tall: float, lift: float, mid: Color, rim: Color, seg: int) -> void:
	var out: PackedVector3Array = []
	for i: int in seg:
		var a: float = TAU * i / seg
		var q: Vector2 = Vector2(x + cos(a) * r, y + sin(a) * r)
		var t: float = clampf(q.x / wide + 0.5, 0.02, 0.98)
		q.y = clampf(q.y, _lid(t, false, wide, tall).y, _lid(t, true, wide, tall).y)
		out.append(_on_eye(q.x, q.y, lift))
	if s > 0.0:
		out.reverse()
	kit.fan(out, mid, rim)


func _line(s: float, dy: float, top: bool, wide: float, tall: float, thick: float, col: Color, lift: float) -> void:
	var rows: Array = []
	for i: int in 7:
		var t: float = 0.08 + 0.86 * i / 6.0
		var q: Vector2 = _lid(t, top, wide, tall)
		var w: float = thick * sin(PI * clampf(t, 0.05, 0.95))
		var lo: Vector3 = _on_eye(q.x, dy + q.y - w, lift)
		var hi: Vector3 = _on_eye(q.x, dy + q.y + w, lift)
		rows.append(PackedVector3Array([lo, hi] if s > 0.0 else [hi, lo]))
	kit.loft(rows, [col], false)


func _brow(s: float, bone: int, cx: float, cy: float) -> void:
	kit.bone = bone
	var thick: float = 0.0037 * look.get("brow", 1.0)
	var rows: Array = []
	var n: int = 5 if look.get("simple", false) else 7
	for i: int in n:
		var t: float = float(i) / (n - 1)
		var x: float = cx + (t - 0.46) * 0.040
		var y: float = cy + 0.0058 * sin(PI * pow(t, 0.85) * 0.80) - 0.0022 + look.get("brow_tilt", 0.0) * (t - 0.4) * 0.01
		var w: float = thick * lerpf(0.85, 0.12, pow(t, 1.6)) * (0.6 if i == 0 else 1.0)
		var lo: Vector3 = on_face(s * x, y - w, 0.0014)
		var mid: Vector3 = on_face(s * x, y, 0.0032)
		var hi: Vector3 = on_face(s * x, y + w, 0.0014)
		rows.append(PackedVector3Array([lo, mid, hi] if s > 0.0 else [hi, mid, lo]))
	kit.loft(rows, [look.get("brow_colour", look["hair"])], false)


func mouth(bone: int) -> void:
	kit.bone = bone
	var lip: Color = look["lip"]
	var wide: float = 0.0185 * look.get("mouth", 1.0)
	var smile: float = look.get("smile", 1.0)
	var y0: float = 0.0502
	var full_lips: float = look.get("lips", 1.0)
	var n: int = 7 if look.get("simple", false) else 9
	# Upper lip, dark line, lower lip.
	for part: Array in [[1.0, lip, 0.0062 * full_lips, 0.0010], [-1.0, lip.lightened(0.08), 0.0074 * full_lips, 0.0010]]:
		var rows: Array = []
		for i: int in n:
			var u: float = 2.0 * i / (n - 1) - 1.0
			var y: float = y0 + smile * 0.0030 * u * u - 0.0006
			var full: float = float(part[2]) * pow(maxf(1.0 - u * u, 0.0), 0.7)
			if part[0] > 0.0:
				full *= 1.0 - 0.28 * exp(-pow(u / 0.16, 2.0))
			var a: Vector3 = on_face(u * wide, y, part[3])
			var b: Vector3 = on_face(u * wide * 0.96, y + part[0] * full, 0.0006)
			rows.append(PackedVector3Array([a, b] if part[0] > 0.0 else [b, a]))
		kit.gloss = 0.35
		kit.loft(rows, [part[1]], false)
	kit.gloss = 0.0
	var seam: Array = []
	for i: int in n:
		var u: float = 2.0 * i / (n - 1) - 1.0
		var y: float = y0 + smile * 0.0030 * u * u - 0.0006
		var w: float = 0.0011 * (1.0 - 0.55 * u * u)
		seam.append(PackedVector3Array([on_face(u * wide * 1.06, y - w, 0.0020), on_face(u * wide * 1.06, y + w, 0.0020)]))
	kit.loft(seam, [lip.darkened(0.62)], false)
