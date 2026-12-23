class_name ArchKit
## Stone arches and aqueduct spans, built from cut blocks.


static func arch(k: MeshKit, span: float, height: float, depth: float, col: Variant = null) -> void:
	## Centred on X, standing on y = 0.
	var stone: Color = Color(col if col is Color else Art.c("stone_warm"), Art.ROCK)
	var r: float = span / 2.0 - 0.55
	var spring: float = height - r - 1.0
	for s: float in [-1.0, 1.0]:
		var rows: int = int(spring / 0.75) + 1
		for i: int in rows:
			var h: float = spring / rows
			k.box(Vector3(s * span / 2.0, h * (i + 0.5), 0), Vector3(1.5 + 0.12 * (i % 2), h - 0.04, depth + 0.1 * ((i + 1) % 2)), stone)
		k.box(Vector3(s * span / 2.0, spring + 0.12, 0), Vector3(1.9, 0.24, depth + 0.35), stone.lightened(0.06))
	var n: int = 11
	for i: int in n:
		var a0: float = PI * i / n
		var a1: float = PI * (i + 1) / n
		var top: float = height - 0.35
		var p: Array[Vector3] = []
		for z: float in [depth / 2.0, -depth / 2.0]:
			p.append(Vector3(cos(a0) * r, spring + 0.2 + sin(a0) * r, z))
			p.append(Vector3(cos(a1) * r, spring + 0.2 + sin(a1) * r, z))
			p.append(Vector3(cos(a1) * (r + 1.0), minf(spring + 0.2 + sin(a1) * (r + 0.95), top), z))
			p.append(Vector3(cos(a0) * (r + 1.0), minf(spring + 0.2 + sin(a0) * (r + 0.95), top), z))
		var c: Color = stone.lightened(0.05 * (i % 2))
		k.quad(p[3], p[2], p[1], p[0], c)
		k.quad(p[4], p[5], p[6], p[7], c)
		k.quad(p[0], p[1], p[5], p[4], stone.darkened(0.2))
		k.quad(p[2], p[3], p[7], p[6], stone.lightened(0.08))
	k.box(Vector3(0, height - 0.18, 0), Vector3(span + 2.0, 0.36, depth + 0.2), stone.lightened(0.08))
