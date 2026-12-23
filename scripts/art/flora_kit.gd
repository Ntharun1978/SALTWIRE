class_name FloraKit
extends MeshKit
## Plants. Leaves are cards cut from the painted leaf sheet around dark cores, lit as if the whole crown were
## one soft ball. Wood and leaves share a mesh, so a tree is one draw call.

const ROUND: int = 0
const LONG: int = 1
const BLOOM: int = 2
const FROND: int = 3

## How far the wind moves what is added next.
var sway: float = 0.0
## Colours of the current plant, set from its recipe in data/dressing_*.json.
var low: Color = Color.WHITE
var high: Color = Color.WHITE
var bark: Color = Color.WHITE
var pale: Color = Color.WHITE
var _u: PackedVector2Array = []
var _core: Vector2 = Vector2.ZERO


func _vert(p: Vector3, n: Vector3, c: Color) -> void:
	super(p, n, Color(c.r, c.g, c.b, sway))
	# The heart of a crown wears the dense middle of its own spray.
	_u.append(Vector2(-1.0, 0.0) if _core == Vector2.ZERO else _core + Vector2(fposmod(p.x + p.z * 0.3, 1.0) - 0.5, fposmod(p.y + p.z * 0.2, 1.0) - 0.5) * 0.16)


func _leaf(p: Vector3, n: Vector3, c: Color, uv: Vector2) -> void:
	super._vert(p, n, Color(c.r, c.g, c.b, sway))
	_u.append(uv)


func build(recipe: Dictionary, lod: int) -> ArrayMesh:
	## A whole plant from its recipe. `lod` runs from 0, full, to 2, a silhouette.
	low = Art.c(recipe["low"])
	high = Art.c(recipe["high"])
	bark = Art.c(recipe.get("bark", "bark"))
	pale = Art.c(recipe.get("bark_b", recipe.get("bark", "bark")))
	match recipe["shape"]:
		"mangrove":
			mangrove(int(recipe["kind"]), lod)
		"broadleaf":
			broadleaf(lod, int(recipe["kind"]) == 1)
		"cypress":
			cypress(lod)
		"bamboo":
			bamboo([12, 9, 7][lod], lod)
		"reeds":
			reeds(18)
		"boulder":
			boulder(1.0)
	return commit(Art.shader("boulder") if recipe["shape"] == "boulder" else null)


func card(centre: Vector3, right: Vector3, up: Vector3, tile: int, low: Color, high: Color, normal: Vector3) -> void:
	## One spray of leaves. Its corners bulge, so the light rolls over it.
	var o: Vector2 = Vector2(tile % 2, floorf(tile / 2.0)) * 0.5
	var p: Array[Vector3] = [centre - right - up, centre + right - up, centre + right + up, centre - right + up]
	var t: Array[Vector2] = [o + Vector2(0.004, 0.496), o + Vector2(0.496, 0.496), o + Vector2(0.496, 0.004), o + Vector2(0.004, 0.004)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		_leaf(p[i], (normal * 2.2 + (p[i] - centre).normalized()).normalized(), low if i < 2 else high, t[i])


func puff(centre: Vector3, r: Vector3, cards: int, size: float, tile: int, top_tone: Color = high) -> void:
	## A heap of leaves: a dark core and sprays standing off it.
	var core: float = 0.66 if cards > 0 else 1.0
	var rows: Array[PackedVector3Array] = []
	var cols: Array[Color] = []
	var seg: int = 7 if cards > 12 else 5
	var last: int = 4 if cards > 12 else 3
	for i: int in last + 1:
		var v: float = -PI / 2.0 + PI * i / last
		var row: PackedVector3Array = []
		for j: int in seg:
			var a: float = TAU * j / seg
			var k: float = core * (1.0 + 0.14 * sin(a * 3.0 + i * 1.9 + centre.x))
			row.append(centre + Vector3(cos(a) * cos(v) * r.x * k, sin(v) * r.y * k, -sin(a) * cos(v) * r.z * k))
		rows.append(row)
		var tone: Color = low.lerp(top_tone, smoothstep(0.35, 1.0, float(i) / last) * (0.45 if cards > 0 else 0.95))
		cols.append(tone.darkened(0.42 if tile == BLOOM else 0.60) if cards > 0 else tone.darkened(0.10))
	_core = Vector2(tile % 2, floorf(tile / 2.0)) * 0.5 + Vector2(0.25, 0.25)
	grid(rows, cols, true, true)
	_core = Vector2.ZERO
	for i: int in cards:
		# Even spread over the ball, thinner underneath.
		var y: float = 1.0 - 1.72 * (i + 0.5) / cards
		var a: float = i * 2.39996 + centre.x
		var flat: float = sqrt(1.0 - y * y)
		var d: Vector3 = Vector3(cos(a) * flat, y, sin(a) * flat)
		var at: Vector3 = centre + d * r * rng.randf_range(0.80, 1.0)
		var n: Vector3 = (d / r).normalized()
		var side: Vector3 = Vector3.UP.cross(n).normalized() if absf(n.y) < 0.95 else Vector3.RIGHT
		var face: Vector3 = n.rotated(side, rng.randf_range(-0.55, 0.35)).rotated(n, rng.randf_range(-0.5, 0.5))
		side = Vector3.UP.cross(face).normalized() if absf(face.y) < 0.95 else Vector3.RIGHT
		var up: Vector3 = face.cross(side)
		var s: float = size * rng.randf_range(0.78, 1.2)
		var k: float = clampf(y * 0.55 + 0.45 + rng.randf_range(-0.14, 0.14), 0.0, 1.0)
		# Sprays underneath and the foot of each one sit in the shade of those above.
		var deep: float = (0.12 if tile == BLOOM else 0.42) * (1.0 - smoothstep(-0.6, 0.45, y))
		var lit: float = 0.0 if tile == BLOOM else 0.20 * smoothstep(0.15, 0.9, y)
		card(at, side * s, up * s, tile, low.lerp(top_tone, k * 0.66).darkened(deep + (0.0 if tile == BLOOM else 0.14)), low.lerp(top_tone, k).darkened(deep * 0.6).lightened(lit), (n + Vector3.UP * 0.35).normalized())


func limb(a: Vector3, b: Vector3, bow: Vector3, ra: float, rb: float, col: Color, seg: int = 6, steps: int = 5) -> void:
	## A bent branch or root.
	var pts: PackedVector3Array = []
	var rad: Array[float] = []
	for i: int in steps + 1:
		var t: float = float(i) / steps
		pts.append(a.lerp(b, t) + bow * 4.0 * t * (1.0 - t))
		rad.append(lerpf(ra, rb, t))
	tube(pts, rad, seg, [col], true, false)


func strand(top: Vector3, length: float, width: float, col: Color, turn: float) -> void:
	## A hanging root or vine: a thin two-sided strip that swings more towards its tip.
	var side: Vector3 = Vector3(cos(turn), 0, sin(turn)) * width
	var n: Vector3 = Vector3(-sin(turn), 0.2, cos(turn)).normalized()
	var keep: float = sway
	var mid: Vector3 = top + Vector3(side.z * 1.5, -length * 0.5, -side.x * 1.5)
	var tip: Vector3 = top + Vector3(0, -length, 0)
	for s: Array in [[top, 1.0, mid, 0.9, 0.05, 0.5], [mid, 0.9, tip, 0.25, 0.5, 1.4]]:
		var p: Array[Vector3] = [s[0] - side * s[1], s[0] + side * s[1], s[2] + side * s[3], s[2] - side * s[3]]
		for i: int in [0, 1, 2, 0, 2, 3]:
			sway = s[4] if i < 2 else s[5]
			_vert(p[i], n, col)
	sway = keep


func mangrove(kind: int, lod: int) -> void:
	## Stands on arching prop roots and carries a layered umbrella of leaves. About 17 m tall.
	var h: float = [8.6, 11.0, 7.4][kind]
	var lean: Vector3 = [Vector3(0.6, 0, 0.3), Vector3(-0.5, 0, 0.4), Vector3(1.9, 0, -0.9)][kind]
	var top: Vector3 = Vector3(0, h, 0) + lean
	var cards: int = [22, 8, 0][lod]
	var leaf: float = [1.6, 2.5, 0.0][lod]
	limb(Vector3(0, 2.2, 0), top, Vector3(-lean.z, 0, lean.x) * 0.5, 0.72, 0.42, bark, [8, 5, 3][lod], [4, 2, 1][lod])
	var roots: int = [8, 4, 0][lod]
	for i: int in roots:
		var a: float = TAU * i / roots + rng.randf_range(-0.2, 0.2)
		var out: Vector3 = Vector3(cos(a), 0, sin(a))
		var far: float = rng.randf_range(2.4, 4.6)
		limb(Vector3(0, rng.randf_range(2.4, 4.6), 0) + out * 0.35, out * far + Vector3.DOWN * 0.7, out * 0.8 + Vector3.UP * 1.0, 0.34, 0.15, pale if i % 3 == 0 else bark, 5 if lod == 0 else 3, 4 if lod == 0 else 2)
	var spread: int = [5, 4, 5][kind]
	for i: int in spread if lod < 2 else 3:
		var a: float = TAU * i / (spread if lod < 2 else 3) + kind
		var out: Vector3 = Vector3(cos(a), 0, sin(a))
		var reach: float = rng.randf_range(3.6, 5.6)
		var tip: Vector3 = top + out * reach + Vector3.UP * rng.randf_range(0.4, 2.6)
		if lod < 2:
			limb(top.lerp(Vector3(0, 2.2, 0), 0.22), tip, Vector3.UP * 0.4, 0.30, 0.12, bark, 5 if lod == 0 else 3, 3 if lod == 0 else 1)
		sway = 0.55
		puff(tip + Vector3.UP * 0.5, Vector3(3.3, 1.55, 3.3) * (rng.randf_range(0.85, 1.15) if lod < 2 else 1.25), cards, leaf, LONG if (i + kind) % 2 == 0 else ROUND)
		sway = 0.0
		if lod == 0:
			for q: int in 4:
				var b: float = rng.randf() * TAU
				strand(tip + Vector3(cos(b), -0.2, sin(b)) * Vector3(2.2, 1, 2.2), rng.randf_range(2.5, 6.0), 0.055, pale if q % 2 == 0 else low, b)
	sway = 0.6
	puff(top + Vector3.UP * 3.4, Vector3(4.0, 2.0, 4.0), cards + (8 if lod == 0 else 0), leaf * 1.05, ROUND, high.lightened(0.06))
	sway = 0.0


func broadleaf(lod: int, bloom: bool) -> void:
	## A town tree, about 8 m. In flower it is the warm note of the harbour.
	var cards: int = [20, 7, 0][lod]
	var leaf: float = [1.05, 1.7, 0.0][lod]
	limb(Vector3(0, -0.5, 0), Vector3(0.3, 3.4, 0.1), Vector3(0.25, 0, 0.1), 0.30, 0.18, bark, 6 if lod == 0 else 4, 4 if lod == 0 else 2)
	var heads: int = 5 if lod < 2 else 3
	for i: int in heads:
		var a: float = TAU * i / heads + 0.4
		var tip: Vector3 = Vector3(cos(a) * 1.8, 4.6 + sin(i * 2.4) * 0.7, sin(a) * 1.8)
		if lod == 0:
			limb(Vector3(0.3, 3.0, 0.1), tip, Vector3.UP * 0.2, 0.14, 0.06, bark, 4, 2)
		sway = 0.4
		puff(tip, Vector3(1.75, 1.35, 1.75), cards, leaf, BLOOM if bloom else ROUND)
		sway = 0.0
	sway = 0.45
	puff(Vector3(0.2, 6.3, 0), Vector3(2.0, 1.6, 2.0), cards, leaf, BLOOM if bloom else ROUND)
	sway = 0.0


func cypress(lod: int) -> void:
	limb(Vector3(0, -0.4, 0), Vector3(0, 1.4, 0), Vector3.ZERO, 0.22, 0.2, bark, 5, 1)
	for i: int in 4:
		sway = 0.12 + i * 0.12
		puff(Vector3(0, 2.2 + i * 1.9, 0), Vector3(1.25 - i * 0.2, 1.7, 1.25 - i * 0.2), [18, 6, 0][lod], [0.8, 1.3, 0.0][lod], LONG)
	sway = 0.0


func fern(fronds: int, length: float) -> void:
	for i: int in fronds:
		var a: float = TAU * i / fronds + rng.randf_range(-0.25, 0.25)
		var out: Vector3 = Vector3(cos(a), 0, sin(a))
		var side: Vector3 = Vector3(-out.z, 0, out.x) * length * 0.26
		var rise: float = rng.randf_range(0.5, 0.8) * length
		var p: Array[Vector3] = [Vector3.ZERO, out * length * 0.5 + Vector3.UP * rise, out * length * 1.05 + Vector3.UP * rise * 0.72]
		for s: int in 2:
			var v0: float = 0.996 - s * 0.248
			var c: Array[Vector3] = [p[s] - side, p[s] + side, p[s + 1] + side, p[s + 1] - side]
			var t: Array[Vector2] = [Vector2(0.504, v0), Vector2(0.996, v0), Vector2(0.996, v0 - 0.248), Vector2(0.504, v0 - 0.248)]
			for q: int in [0, 1, 2, 0, 2, 3]:
				sway = 0.2 + 0.5 * (s + (1 if q > 1 else 0))
				_leaf(c[q], (Vector3.UP + out * 0.5).normalized(), Color(0.78, 0.78, 0.78) if q < 2 else Color.WHITE, t[q])
	sway = 0.0


func broad_plant(count: int, length: float) -> void:
	## Taro-like leaves on stalks, folded along the middle.
	for i: int in count:
		var a: float = TAU * i / count + rng.randf_range(-0.3, 0.3)
		var out: Vector3 = Vector3(cos(a), 0, sin(a))
		var side: Vector3 = Vector3(-out.z, 0, out.x)
		var tall: float = length * rng.randf_range(0.7, 1.25)
		var neck: Vector3 = out * length * 0.38 + Vector3.UP * tall
		var long: float = length * rng.randf_range(0.8, 1.1)
		var tip: Vector3 = neck + out * long + Vector3.DOWN * long * 0.55
		var mid: Vector3 = neck.lerp(tip, 0.42) + Vector3.UP * long * 0.16
		sway = 0.35
		_blade(Vector3.ZERO, side * 0.03, neck, side * 0.02, Color(0.62, 0.62, 0.62))
		sway = 0.8
		for s: float in [-1.0, 1.0]:
			var wing: Vector3 = mid + side * s * long * 0.42 + Vector3.UP * long * 0.12
			var back: Vector3 = neck - out * long * 0.12 + side * s * long * 0.24 + Vector3.UP * 0.02
			var c: Color = Color(1, 1, 1) if s > 0 else Color(0.80, 0.80, 0.80)
			for f: Array in [[neck, back, wing], [neck, wing, mid], [mid, wing, tip]]:
				var n: Vector3 = (f[1] - f[0]).cross(f[2] - f[0]).normalized()
				n = n if n.y > 0.0 else -n
				for q: Vector3 in f:
					_vert(q, n, c)
	sway = 0.0


func _blade(a: Vector3, sa: Vector3, b: Vector3, sb: Vector3, c: Color) -> void:
	for q: Vector3 in [a - sa, a + sa, b + sb, a - sa, b + sb, b - sb]:
		_vert(q, Vector3.UP, c)


func flowers(count: int) -> void:
	for i: int in count:
		var a: float = i * 2.4
		var foot: Vector3 = Vector3(cos(a), 0, sin(a)) * 0.26 * sqrt(float(i) / count + 0.1)
		var head: Vector3 = foot * 1.5 + Vector3.UP * rng.randf_range(0.28, 0.5)
		sway = 0.4
		_blade(foot, Vector3(0.012, 0, 0), head, Vector3(0.01, 0, 0), Color(0.42, 0.62, 0.52))
		var turn: Basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, rng.randf_range(0.2, 0.7))
		card(head, turn.x * 0.115, turn.z * 0.115, BLOOM, Color.WHITE, Color.WHITE, Vector3.UP)
	sway = 0.0


func pebbles() -> void:
	## Rounded stones, half sunk.
	jitter = 0.12
	for i: int in 2:
		var a: float = i * 2.1
		var r: float = rng.randf_range(0.05, 0.13)
		at(Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.1, 0.42), a)
		ball(Vector3(0, r * 0.08, 0), Vector3(r, r * 0.55, r * 0.74), Color.WHITE, 6, 3, true)
		pop()


func boulder(r: float) -> void:
	## A worn block with a few flat sides. Its breaks and stains are in the picture, see boulder.gdshader.
	var cuts: Array[Vector4] = []
	for i: int in 5:
		var a: float = i * 2.4 + rng.randf()
		var d: Vector3 = Vector3(cos(a), rng.randf_range(-0.2, 0.9), sin(a)).normalized()
		cuts.append(Vector4(d.x, d.y, d.z, rng.randf_range(0.66, 0.88)))
	var rows: Array[PackedVector3Array] = []
	for i: int in 6:
		var v: float = -PI / 2.0 + PI * i / 5.0
		var row: PackedVector3Array = []
		for j: int in 7:
			var a: float = TAU * j / 7.0 + i * 0.35
			var d: Vector3 = Vector3(cos(a) * cos(v), sin(v), -sin(a) * cos(v))
			var k: float = 1.0
			for c: Vector4 in cuts:
				k = minf(k, c.w / maxf(d.dot(Vector3(c.x, c.y, c.z)), 0.05))
			row.append(d * k * r * rng.randf_range(0.94, 1.06) * Vector3(1.18, 0.90, 1.04) + Vector3.UP * r * 0.28)
		rows.append(row)
	jitter = 0.03
	grid(rows, [low.darkened(0.12), low, low, low.lerp(high, 0.25), high], true, true)


func bamboo(count: int, lod: int) -> void:
	for i: int in count:
		var a: float = i * 2.4
		var foot: Vector3 = Vector3(cos(a), 0, sin(a)) * 1.5 * sqrt(float(i) / count)
		var tall: float = rng.randf_range(6.0, 9.5)
		var tip: Vector3 = foot * 1.9 + Vector3.UP * tall
		var col: Color = bark.lerp(low, rng.randf() * 0.7)
		sway = 0.25
		limb(foot + Vector3.DOWN * 0.3, tip, Vector3(foot.x, 0, foot.z) * -0.12, 0.075, 0.03, col, 4, 4 if lod == 0 else 1)
		sway = 0.8
		for q: int in [7, 3, 2][lod]:
			var t: float = 0.45 + 0.55 * (q + rng.randf()) / [7.0, 3.0, 2.0][lod]
			var p: Vector3 = foot.lerp(tip, t)
			var b: float = rng.randf() * TAU
			var side: Vector3 = Vector3(cos(b), 0, sin(b))
			var s: float = [0.85, 1.4, 1.9][lod]
			card(p + side * s * 0.4, side * s, Vector3(side.z * 0.2, 1, -side.x * 0.2) * s * 0.8, LONG, low, high, (Vector3.UP + side).normalized())
	sway = 0.0


func reeds(count: int) -> void:
	for i: int in count:
		var a: float = i * 2.4
		var foot: Vector3 = Vector3(cos(a), 0, sin(a)) * 0.7 * sqrt(float(i) / count)
		var tall: float = rng.randf_range(0.9, 1.7)
		var head: Vector3 = foot * 1.5 + Vector3.UP * tall
		sway = 0.5
		_blade(foot, Vector3(cos(a), 0, -sin(a)) * 0.035, head, Vector3(cos(a), 0, -sin(a)) * 0.012, low.lerp(high, rng.randf()))
		if i % 3 == 0:
			cyl(head, head + Vector3.UP * 0.22, 0.035, 0.03, bark, 4)
	sway = 0.0


func commit(material: Material = null) -> ArrayMesh:
	var m: ArrayMesh = commit_bare()
	m.surface_set_material(0, material if material != null else Art.shader("foliage"))
	return m


func commit_bare() -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _u
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
