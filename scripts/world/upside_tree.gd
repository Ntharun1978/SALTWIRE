class_name UpsideTree
extends Node3D
## The landmark of Rainroot. Its crown is pressed into the ground, its trunk climbs out of it as a cable of
## twisted strands, and its roots spread across the sky with rain running up them.

const TOP: float = 58.0


static func make(foot: Vector3) -> UpsideTree:
	var t: UpsideTree = UpsideTree.new()
	t.position = foot
	t._trunk()
	t._crown()
	return t


func _radius(y: float) -> float:
	## Wide where it leaves the leaves, slim at the waist, flaring under the roots.
	var u: float = y / TOP
	return 3.0 + 4.6 * pow(1.0 - u, 3.0) + 3.4 * pow(u, 5.0)


func _trunk() -> void:
	var k: MeshKit = MeshKit.new(41)
	var bark: Color = Art.mat("bark_light", Art.BARK)
	var dark: Color = Art.mat("bark", Art.BARK)
	var strands: int = 7
	for i: int in strands:
		var pts: PackedVector3Array = []
		var rad: Array[float] = []
		for s: int in 17:
			var u: float = s / 16.0
			var y: float = -5.0 + (TOP + 5.0) * u
			var a: float = TAU * i / strands + u * 3.4 + 0.25 * sin(u * 9.0 + i)
			var r: float = _radius(maxf(y, 0.0)) * (0.74 + 0.08 * sin(i * 2.0 + u * 6.0))
			pts.append(Vector3(cos(a) * r, y, sin(a) * r))
			rad.append(_radius(maxf(y, 0.0)) * (0.36 if i % 2 == 0 else 0.29))
		k.tube(pts, rad, 7, [bark if i % 3 != 1 else dark], true, false)
	k.cyl(Vector3(0, -5, 0), Vector3(0, TOP, 0), 4.4, 3.0, dark, 8)
	# Roots against the sky. Each forks twice and trails threads.
	var glow: MeshKit = MeshKit.new(42)
	for i: int in 13:
		var a: float = TAU * i / 13.0 + k.rng.randf_range(-0.16, 0.16)
		var out: Vector3 = Vector3(cos(a), 0, sin(a))
		var reach: float = k.rng.randf_range(20.0, 34.0) if i % 2 == 0 else k.rng.randf_range(12.0, 20.0)
		var rise: float = k.rng.randf_range(4.0, 10.0) if i % 2 == 0 else k.rng.randf_range(12.0, 24.0)
		_root(k, glow, Vector3(0, TOP - 4.0, 0) + out * 3.6, out, reach, rise, 1.7 if i % 2 == 0 else 1.25, 0, bark if i % 3 != 0 else dark)
	_climbing_light(glow)
	var body: MeshInstance3D = k.node()
	add_child(body)
	add_child(glow.node(null, false))


func _root(k: MeshKit, glow: MeshKit, from: Vector3, out: Vector3, reach: float, rise: float, r: float, depth: int, col: Color) -> void:
	var side: Vector3 = Vector3(-out.z, 0, out.x)
	var tip: Vector3 = from + out * reach + Vector3.UP * rise
	var bow: Vector3 = Vector3.UP * reach * 0.20 + side * reach * k.rng.randf_range(-0.16, 0.16)
	var pts: PackedVector3Array = []
	var rad: Array[float] = []
	var steps: int = 7 - depth * 2
	for s: int in steps + 1:
		var u: float = float(s) / steps
		var wave: Vector3 = side * sin(u * 7.0 + reach) * reach * 0.03
		pts.append(from.lerp(tip, u) + bow * 4.0 * u * (1.0 - u) + wave + Vector3.DOWN * pow(u, 4.0) * reach * 0.12)
		rad.append(lerpf(r, r * 0.16, pow(u, 0.75)))
	k.tube(pts, rad, 6 - depth, [col], true, false)
	if depth < 2:
		for q: float in [-1.0, 1.0]:
			var u: float = 0.42 if q < 0.0 else 0.66
			var at: Vector3 = pts[int(u * steps)]
			var turn: Vector3 = out.rotated(Vector3.UP, q * k.rng.randf_range(0.45, 0.95))
			_root(k, glow, at, turn, reach * 0.46, rise * k.rng.randf_range(-0.1, 0.8), r * 0.42, depth + 1, col)
	if depth < 2:
		for i: int in 2:
			var at: Vector3 = pts[steps - i]
			var long: float = k.rng.randf_range(5.0, 15.0)
			k.beam(at, at + Vector3.DOWN * long, 0.10, 0.10, Art.c("vine"))
			glow.ball(at + Vector3.DOWN * long, Vector3(0.26, 0.42, 0.26), Art.mat("glow", Art.GLOW), 5, 4)


func _climbing_light(k: MeshKit) -> void:
	## Lit channels in the bark where the rain runs up.
	for i: int in 4:
		var last: Vector3 = Vector3.ZERO
		for s: int in 21:
			var u: float = s / 20.0
			var y: float = 6.0 + (TOP - 4.0) * u
			var a: float = TAU * i / 4.0 + u * 3.4 + 0.45
			var r: float = _radius(minf(y, TOP)) * 1.03
			var p: Vector3 = Vector3(cos(a) * r, y, sin(a) * r)
			if s > 0:
				k.beam(last, p, 0.26, 0.26, Art.mat("glow", Art.GLOW))
			last = p


func _crown() -> void:
	## The leaves it should have worn on top, heaped around its foot.
	var f: FloraKit = FloraKit.new(43)
	f.low = Art.c("leaf_deep")
	f.high = Art.c("turf_sun")
	for ring: Array in [[9, 11.5, 2.0, 6.0], [7, 7.5, 6.5, 5.0], [5, 5.5, 10.5, 3.6]]:
		for i: int in ring[0]:
			var a: float = TAU * i / float(ring[0]) + float(ring[1])
			f.sway = 0.4
			f.puff(Vector3(cos(a) * ring[1], ring[2] + sin(i * 2.4), sin(a) * ring[1]), Vector3(ring[3], float(ring[3]) * 0.62, ring[3]), 16, float(ring[3]) * 0.46, FloraKit.LONG if i % 2 == 0 else FloraKit.ROUND)
	var n: MeshInstance3D = f.node()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
