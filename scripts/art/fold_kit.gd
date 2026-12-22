class_name FoldKit
## Shapes that make up The Fold: paper fans, sails, kites and horns. Cloth corners carry their looseness in alpha.


static func cloth() -> ShaderMaterial:
	return Art.shader("fold_cloth")


static func loose(col: Color, amount: float) -> Color:
	return Color(col, 1.0 - amount)


static func fan(k: MeshKit, radius: float, spread: float, pleats: int, bands: Array, depth: float = 0.07) -> void:
	## A pleated half-disc in the XY plane with its hub at the origin. `bands` holds [share of radius, colour].
	var n: int = pleats * 2
	for i: int in n:
		var a0: float = PI / 2.0 + spread / 2.0 - spread * i / n
		var a1: float = PI / 2.0 + spread / 2.0 - spread * (i + 1) / n
		var z0: float = 1.0 if i % 2 == 0 else -1.0
		var from: float = 0.06
		for b: int in bands.size():
			var to: float = bands[b][0]
			var last: bool = b == bands.size() - 1
			var col: Color = bands[b][1]
			if i % 2 == 1:
				col = col.darkened(0.16)
			var e0: float = to * (1.0 if not last or i % 2 == 1 else 0.94)
			var e1: float = to * (1.0 if not last or i % 2 == 0 else 0.94)
			k.sheet(_ray(a0, from, z0 * depth, radius), _ray(a1, from, -z0 * depth, radius), _ray(a1, e1, -z0 * depth, radius), _ray(a0, e0, z0 * depth, radius), col)
			from = to


static func _ray(a: float, share: float, z: float, radius: float) -> Vector3:
	return Vector3(cos(a) * share, sin(a) * share, z * share) * radius


static func sail(k: MeshKit, width: float, height: float, col: Color, trim: Color, billow: float = 0.18) -> void:
	## Hangs from its top edge at the origin and bellies out along +Z. The hem has a painted band.
	var rows: int = 5
	var cols: int = 4
	var jit: float = k.jitter
	k.jitter = 0.0
	for j: int in rows:
		var v0: float = float(j) / rows
		var v1: float = float(j + 1) / rows
		var c: Color = trim if j == rows - 1 else col
		for i: int in cols:
			var u0: float = float(i) / cols
			var u1: float = float(i + 1) / cols
			var p: Array[Vector3] = []
			for q: Vector2 in [Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0), Vector2(u0, v0)]:
				var w: float = width * lerpf(0.86, 1.0, q.y) * (1.0 - 0.07 * sin(q.y * PI))
				p.append(Vector3((q.x - 0.5) * w, -height * q.y + 0.05 * height * sin(q.x * PI) * q.y, billow * height * sin(q.x * PI) * sin(q.y * PI * 0.75)))
			var n: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
			var l0: Color = loose(c, 0.22 * v0)
			var l1: Color = loose(c, 0.22 * v1)
			for t: Array in [[p[0], l1], [p[2], l0], [p[1], l1], [p[0], l1], [p[3], l0], [p[2], l0]]:
				k._vert(t[0], n, t[1])
	k.jitter = jit


static func kite(k: MeshKit, size: float, a: Color, b: Color, shape: int = 0) -> void:
	## A fishing kite facing +Z, nose up. Shapes: 0 diamond, 1 fish, 2 swallow.
	var out: Array[Vector2] = []
	match shape:
		1: out = [Vector2(0, 1.0), Vector2(-0.42, 0.45), Vector2(-0.3, -0.35), Vector2(-0.55, -1.0), Vector2(0, -0.7), Vector2(0.55, -1.0), Vector2(0.3, -0.35), Vector2(0.42, 0.45)]
		2: out = [Vector2(0, 0.7), Vector2(-1.1, 0.35), Vector2(-0.35, -0.1), Vector2(-0.4, -0.9), Vector2(0, -0.35), Vector2(0.4, -0.9), Vector2(0.35, -0.1), Vector2(1.1, 0.35)]
		_: out = [Vector2(0, 1.0), Vector2(-0.7, 0.2), Vector2(0, -1.1), Vector2(0.7, 0.2)]
	var mid: Vector3 = Vector3(0, 0.1, 0.16) * size
	for i: int in out.size():
		var p: Vector3 = Vector3(out[i].x, out[i].y, 0) * size
		var j: int = (i + 1) % out.size()
		var q: Vector3 = Vector3(out[j].x, out[j].y, 0) * size
		var c: Color = a if i % 2 == 0 else b
		k.tri(mid, p, q, c)
		k.tri(mid - Vector3(0, 0, 0.02), q, p, c.darkened(0.1))
	k.cyl(Vector3(0, -0.9, -0.02) * size, Vector3(0, 0.95, -0.02) * size, 0.022 * size, 0.022 * size, Art.c("wood_dark"), 4)


static func horn(k: MeshKit, length: float, mouth: float, col: Color, inside: Color, curl: float = 0.0, seg: int = 12) -> void:
	## A flared horn from the origin along -Z. `curl` lifts its mouth.
	var pts: PackedVector3Array = []
	var radii: Array = []
	for i: int in 8:
		var t: float = i / 7.0
		pts.append(Vector3(0, curl * length * t * t, -length * t))
		radii.append(lerpf(mouth * 0.12, mouth * 0.4, t) + mouth * 0.6 * pow(t, 5.0))
	k.tube(pts, radii, seg, [col], true, false)
	var back: PackedVector3Array = pts.duplicate()
	back.reverse()
	var small: Array = radii.map(func(r: float) -> float: return r * 0.94)
	small.reverse()
	k.tube(back, small, seg, [inside], true, false)
	k.ring(pts[-1], pts[-1] - pts[-2], mouth, mouth * 0.05, col.lightened(0.2), seg + 4, 5)


static func sock(k: MeshKit, length: float, a: Color, b: Color) -> void:
	## A striped windsock along -Z, open at the origin.
	for i: int in 5:
		var z0: float = -length * i / 5.0
		var z1: float = -length * (i + 1) / 5.0
		k.tube(PackedVector3Array([Vector3(0, 0, z0), Vector3(0, 0, z1)]), [0.3 - 0.035 * i, 0.3 - 0.035 * (i + 1)], 8, [a if i % 2 == 0 else b], true, false)


static func bars(k: MeshKit, pattern: Array, col: Color, gap: Color) -> void:
	## The scarf as raised bars: a short bar per note, an open frame for the space.
	for i: int in pattern.size():
		var x: float = (i - (pattern.size() - 1) / 2.0) * 0.72
		if pattern[i]:
			k.box(Vector3(x, 0.45, 0), Vector3(0.42, 0.9, 0.22), col)
		else:
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(x + s * 0.18, 0.45, 0), Vector3(0.06, 0.9, 0.22), gap)
			k.box(Vector3(x, 0.03, 0), Vector3(0.42, 0.06, 0.22), gap)
			k.box(Vector3(x, 0.87, 0), Vector3(0.42, 0.06, 0.22), gap)
