class_name BasketArt
## The hanging fruit baskets. Five faces with cut-outs, one clue plaque below.


static func build(root: Node3D, basket: Node3D, clue: String, faces: Array[String]) -> void:
	var k: MeshKit = MeshKit.new(3)
	for a: float in [-1.35, 1.35]:
		k.tube(PackedVector3Array([Vector3(a, 0, 0), Vector3(a * 1.06, 1.8, 0), Vector3(a * 0.7, 3.4, 0), Vector3(0, 3.8, 0)]), [0.12, 0.1, 0.09, 0.07], 7, [Art.c("bark_light")])
	k.cyl(Vector3(0, 3.8, 0), Vector3(0, 2.6, 0), 0.03, 0.03, Art.c("cream"), 5)
	k.box(Vector3(0, 0.45, 0.75), Vector3(0.75, 0.62, 0.12), Art.c("stone_warm"), null, 0.92)
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 0.83)))
	Etch.draw(k, clue, 0.21, Art.c("ink"))
	k.pop()
	root.add_child(k.node())
	var b: MeshKit = MeshKit.new(4)
	b.lathe([Vector2(0.0, -0.62), Vector2(0.55, -0.55), Vector2(0.72, -0.1), Vector2(0.74, 0.42)], 15, [Art.c("wood_light"), Art.c("wood"), Art.c("wood_light")], false)
	b.ring(Vector3(0, 0.42, 0), Vector3.UP, 0.75, 0.06, Art.c("wood_dark"), 20, 5)
	for i: int in 9:
		var a: float = i * 2.4
		b.ball(Vector3(cos(a) * 0.4, 0.5 + 0.08 * (i % 3), sin(a) * 0.4), Vector3.ONE * 0.2, [Art.c("plum"), Art.c("leaf_light"), Art.c("cream")][i % 3], 8, 5)
	for i: int in 5:
		b.push(Transform3D(Basis(Vector3.UP, TAU * i / 5.0), Vector3.ZERO))
		b.box(Vector3(0, -0.08, 0.74), Vector3(0.6, 0.6, 0.05), Art.c("cream"))
		b.push(Transform3D(Basis.IDENTITY, Vector3(0, -0.08, 0.79)))
		Etch.draw(b, faces[i], 0.21, Art.c("ink"))
		b.pop()
		b.pop()
	basket.add_child(b.node())
