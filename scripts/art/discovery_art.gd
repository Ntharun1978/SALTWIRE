class_name DiscoveryArt
## Small hand-made props for the hidden finds.


static func build(on: Node3D, id: String) -> void:
	var k: MeshKit = MeshKit.new(21)
	match id:
		"DISC_CROWN_NEST":
			for i: int in 40:
				var a: float = i * 0.62
				var r: float = 1.0 + 0.12 * sin(i * 3.0)
				k.tube(PackedVector3Array([Vector3(cos(a) * r, 0.1 + 0.014 * i, sin(a) * r), Vector3(cos(a + 0.5) * r * 1.06, 0.16 + 0.014 * i, sin(a + 0.5) * r * 1.06), Vector3(cos(a + 1.0) * r, 0.1 + 0.014 * i, sin(a + 1.0) * r)]), [0.05, 0.05, 0.02], 4, [Art.c("bark_light") if i % 2 else Art.c("bark")])
				if i % 4 == 0:
					k.push(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * r, 0.35 + 0.01 * i, sin(a) * r)))
					k.box(Vector3.ZERO, Vector3(0.05, 0.16, 0.3), Art.c("paper"))
					k.pop()
			for i: int in 3:
				k.ball(Vector3(cos(i * 2.1) * 0.3, 0.3, sin(i * 2.1) * 0.3), Vector3(0.18, 0.24, 0.18), Art.c("pearl"))
		"DISC_FERRY_PUNCH":
			k.box(Vector3(0, 0.35, 0), Vector3(0.9, 0.7, 0.7), Art.c("wood"))
			k.box(Vector3(0, 0.76, 0), Vector3(0.6, 0.08, 0.2), Art.c("brass"))
			k.beam(Vector3(-0.28, 0.82, 0), Vector3(0.34, 1.05, 0), 0.12, 0.06, Art.c("brass_dark"))
			k.push(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0.1, 0.5, 0.38)))
			Etch.draw(k, "fish", 0.18, Art.c("paper"))
			k.pop()
		"DISC_GOURD_RAIN":
			k.lathe([Vector2(0.0, 0.0), Vector2(0.4, 0.1), Vector2(0.52, 0.42), Vector2(0.3, 0.8), Vector2(0.24, 1.0), Vector2(0.3, 1.2), Vector2(0.1, 1.4), Vector2(0.05, 1.6)], 12, [Art.c("olive"), Art.c("moss"), Art.c("olive")])
			k.ring(Vector3(0, 0.42, 0.5), Vector3.BACK, 0.12, 0.03, Art.c("wood_dark"), 10, 4)
	on.add_child(k.node())
