class_name FoldKit
## Shapes that make up The Fold: paper fans, sails, kites and horns. Cloth corners carry their looseness in alpha.


static func cloth() -> ShaderMaterial:
	return Art.shader("fold_cloth")


static func loose(col: Color, amount: float) -> Color:
	return Color(col, 1.0 - amount)


static func canvas(id: String, faded: float = 0.22) -> Color:
	## Dyed sailcloth that has stood in the sun for years. For the solid material.
	return Color(Art.c(id).lerp(Art.c("fold_canvas"), faded), Art.CLOTH)


static func curtain(k: MeshKit, foot: Vector3, foot_in: Vector3, head_in: Vector3, head: Vector3, marks: Array, turned: bool, inward: Vector3) -> void:
	## One side of a tent wall, from the pole at its crest to the seam in the valley. The cloth sags between them.
	## The dye runs in strata; the side that faces away from the light has the deeper colour.
	var tones: Array = [["fold_plum_pale", "fold_plum"], ["fold_paper", "lilac"], ["fold_sky", "fold_sky_deep"], ["fold_cream", "fold_plum_pale"], ["fold_plum", "fold_plum_deep"]]
	var hang: Vector3 = inward.normalized() * minf(foot.distance_to(foot_in) * 0.05, 0.20)
	var rows: Array[PackedVector3Array] = []
	for m: float in marks:
		var row: PackedVector3Array = []
		for i: int in 4:
			var u: float = i / 3.0
			var p: Vector3 = foot.lerp(foot_in, u).lerp(head.lerp(head_in, u), m)
			p += hang * sin(u * PI) * (0.35 + 0.65 * sin(m * PI)) * k.rng.randf_range(0.7, 1.2)
			row.append(p + Vector3.DOWN * 0.16 * sin(u * PI) * m)
		rows.append(row)
	for m: int in marks.size() - 1:
		var dye: Color = canvas(tones[m][0 if turned else 1])
		for i: int in 3:
			if turned:
				k.quad(rows[m][i], rows[m][i + 1], rows[m + 1][i + 1], rows[m + 1][i], dye)
			else:
				k.quad(rows[m][i + 1], rows[m][i], rows[m + 1][i], rows[m + 1][i + 1], dye)


static func stay(k: MeshKit, foot: Vector3, head: Vector3, anchor: Vector3) -> void:
	## The pole that carries a crest, and the rope that holds its head back.
	var up: Vector3 = (head - foot).normalized()
	var out: Vector3 = Geo.flat(head - anchor).normalized() * 0.07
	k.tube(PackedVector3Array([foot + out, head + out + up * 0.75]), [0.13, 0.09], 5, [Art.mat("wood", Art.BARK)], true, false)
	k.tube(PackedVector3Array([head + out + up * 0.55, head.lerp(anchor, 0.55) + Vector3.UP * 0.22, anchor]), [0.035, 0.035, 0.035], 3, [Art.c("rope")], true, false)


static func tent(k: MeshKit, dye: String, sides: int = 10) -> void:
	## A round tent: a pole in the middle, a roof that sags between its ribs, walls laced to pegs.
	for i: int in sides:
		var a: float = TAU * i / sides
		var b: float = TAU * (i + 1) / sides
		var m: float = (a + b) / 2.0
		var wall: Color = canvas("fold_canvas", 0.0)
		var roof: Color = canvas(dye if i % 4 < 2 else "fold_cream", 0.3)
		k.quad(_spot(a, 2.5, 0), _spot(m, 2.24, 0), _spot(m, 2.10, 1.72), _spot(a, 2.32, 1.8), wall)
		k.quad(_spot(m, 2.24, 0), _spot(b, 2.5, 0), _spot(b, 2.32, 1.8), _spot(m, 2.10, 1.72), wall)
		var rows: Array = [[2.66, 1.66, 2.52, 1.50], [1.55, 2.36, 1.40, 2.17], [0.62, 3.14, 0.56, 3.05]]
		for j: int in 2:
			var p: Array = rows[j]
			var q: Array = rows[j + 1]
			k.quad(_spot(a, p[0], p[1]), _spot(m, p[2], p[3]), _spot(m, q[2], q[3]), _spot(a, q[0], q[1]), roof)
			k.quad(_spot(m, p[2], p[3]), _spot(b, p[0], p[1]), _spot(b, q[0], q[1]), _spot(m, q[2], q[3]), roof)
		k.tri(_spot(a, 0.62, 3.14), _spot(b, 0.62, 3.14), Vector3(0, 3.66, 0), roof)
		# The valance, and a guy rope from every second rib.
		k.quad(_spot(a, 2.62, 1.44), _spot(m, 2.50, 1.22), _spot(m, 2.53, 1.50), _spot(a, 2.67, 1.66), roof.darkened(0.12))
		k.quad(_spot(m, 2.50, 1.22), _spot(b, 2.62, 1.44), _spot(b, 2.67, 1.66), _spot(m, 2.53, 1.50), roof.darkened(0.12))
		if i % 2 == 0:
			k.tube(PackedVector3Array([_spot(a, 2.62, 1.68), _spot(a, 3.7, 0.02)]), [0.02, 0.02], 3, [Art.c("rope")], true, false)
			k.tube(PackedVector3Array([_spot(a, 3.72, -0.15), _spot(a, 3.80, 0.22)]), [0.045, 0.035], 4, [Art.mat("wood", Art.BARK)], true, false)
	k.cyl(Vector3(0, 3.4, 0), Vector3(0, 4.25, 0), 0.06, 0.04, Art.mat("wood", Art.BARK), 5)


static func _spot(a: float, r: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, -sin(a) * r)


static func bale(k: MeshKit, r: float, half: float, col: Color, cord: Color) -> void:
	## A roll of raw wool along Z, lying on the ground: soft shoulders, a coil at each end, two cords that bite in.
	var rows: Array[PackedVector3Array] = []
	for q: Array in [[-1.0, 0.0], [-0.95, 0.34], [-1.02, 0.60], [-0.90, 0.93], [-0.50, 1.02], [-0.42, 0.90], [-0.32, 1.03], [0.32, 1.05], [0.42, 0.90], [0.50, 1.02], [0.90, 0.93], [1.02, 0.60], [0.95, 0.34], [1.0, 0.0]]:
		var row: PackedVector3Array = []
		for j: int in 10:
			var a: float = TAU * j / 10.0
			var w: float = r * float(q[1]) * k.rng.randf_range(0.93, 1.05)
			row.append(Vector3(cos(a) * w * 1.05, maxf(r * 0.9 + sin(a) * w, 0.0), half * float(q[0])))
		rows.append(row)
	k.grid(rows, [col, col.darkened(0.35), col, col, cord, cord, col, col, cord, cord, col, col, col.darkened(0.35), col])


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
