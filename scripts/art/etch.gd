class_name Etch
## The cut-out symbols used on rings, drawers, drains and baskets. Shape carries the meaning, not colour.


static func draw(k: MeshKit, symbol: String, r: float, col: Color) -> void:
	## Drawn in the XY plane, facing +Z and -Z.
	match symbol:
		"fish":
			_flat(k, [Vector2(-0.95, 0), Vector2(-0.3, -0.5), Vector2(0.45, 0), Vector2(-0.3, 0.5)], r, col)
			_flat(k, [Vector2(0.35, 0), Vector2(1.0, -0.5), Vector2(1.0, 0.5)], r, col)
		"drum":
			_flat(k, [Vector2(-0.75, -0.6), Vector2(0.75, -0.6), Vector2(0.75, -0.35), Vector2(-0.75, -0.35)], r, col)
			_flat(k, [Vector2(-0.75, 0.35), Vector2(0.75, 0.35), Vector2(0.75, 0.6), Vector2(-0.75, 0.6)], r, col)
			_flat(k, [Vector2(-0.7, -0.4), Vector2(-0.5, -0.4), Vector2(0.7, 0.4), Vector2(0.5, 0.4)], r, col)
			_flat(k, [Vector2(0.5, -0.4), Vector2(0.7, -0.4), Vector2(-0.5, 0.4), Vector2(-0.7, 0.4)], r, col)
		"bird":
			_flat(k, [Vector2(0, -0.35), Vector2(0.25, 0.0), Vector2(0, 0.55), Vector2(-0.25, 0.0)], r, col)
			_flat(k, [Vector2(0.1, -0.1), Vector2(1.0, 0.45), Vector2(0.15, 0.3)], r, col)
			_flat(k, [Vector2(-0.1, -0.1), Vector2(-0.15, 0.3), Vector2(-1.0, 0.45)], r, col)
		"bell":
			_flat(k, [Vector2(-0.8, -0.5), Vector2(0.8, -0.5), Vector2(0.45, 0.1), Vector2(0.3, 0.6), Vector2(-0.3, 0.6), Vector2(-0.45, 0.1)], r, col)
			_flat(k, [Vector2(-0.18, -0.85), Vector2(0.18, -0.85), Vector2(0.18, -0.55), Vector2(-0.18, -0.55)], r, col)
		"bowl":
			_flat(k, [Vector2(-0.95, 0.3), Vector2(-0.7, -0.35), Vector2(-0.3, -0.65), Vector2(0.3, -0.65), Vector2(0.7, -0.35), Vector2(0.95, 0.3)], r, col)
			_flat(k, [Vector2(-0.45, -0.95), Vector2(0.45, -0.95), Vector2(0.3, -0.72), Vector2(-0.3, -0.72)], r, col)
			_flat(k, [Vector2(-0.12, 0.45), Vector2(0.06, 0.45), Vector2(0.2, 0.95), Vector2(0.02, 0.95)], r, col)
		"sail":
			_flat(k, [Vector2(-0.08, -0.5), Vector2(0.85, -0.5), Vector2(-0.08, 1.0)], r, col)
			_flat(k, [Vector2(-0.2, -0.5), Vector2(-0.2, 0.7), Vector2(-0.75, -0.5)], r, col)
			_flat(k, [Vector2(-0.95, -0.62), Vector2(-0.65, -0.95), Vector2(0.65, -0.95), Vector2(0.95, -0.62)], r, col)
		"leaf":
			_flat(k, [Vector2(0, -0.9), Vector2(0.55, -0.1), Vector2(0, 0.9), Vector2(-0.55, -0.1)], r, col)
		"wheel":
			for i: int in 3:
				var a: float = PI * i / 3.0
				var d: Vector2 = Vector2(cos(a), sin(a))
				var s: Vector2 = d.orthogonal() * 0.13
				_flat(k, [-d * 0.9 - s, d * 0.9 - s, d * 0.9 + s, -d * 0.9 + s], r, col)
		_:
			for i: int in 4:
				var a: float = TAU * i / 4.0 + 0.4
				var d: Vector2 = Vector2(cos(a), sin(a))
				_flat(k, [d * 0.35, d.rotated(0.9) * 0.9, d.rotated(1.2) * 0.75], r, col)


static func _flat(k: MeshKit, pts: Array, r: float, col: Color) -> void:
	var area: float = 0.0
	for i: int in pts.size():
		area += pts[i].cross(pts[(i + 1) % pts.size()])
	if area < 0.0:
		pts = pts.duplicate()
		pts.reverse()
	for i: int in range(1, pts.size() - 1):
		var a: Vector3 = Vector3(pts[0].x, pts[0].y, 0) * r
		var b: Vector3 = Vector3(pts[i].x, pts[i].y, 0) * r
		var c: Vector3 = Vector3(pts[i + 1].x, pts[i + 1].y, 0) * r
		var o: Vector3 = Vector3(0, 0, 0.03)
		k.tri(a + o, b + o, c + o, col, false)
		k.tri(c - o, b - o, a - o, col, false)
