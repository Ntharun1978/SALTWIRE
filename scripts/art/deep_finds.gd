class_name DeepFinds
## The three hidden finds of Lantern Deep. The first child of each may be moved by the side story script.


static func build(on: Node3D, id: String) -> void:
	var k: MeshKit = MeshKit.new(27)
	match id:
		"DISC_REEF_SHELF":
			# Breakfast for two, one cup turned to the sea.
			k.lathe([Vector2(0.3, 0.0), Vector2(0.22, 0.3), Vector2(0.28, 0.55), Vector2(0.95, 0.62), Vector2(0.95, 0.7), Vector2(0.0, 0.7)], 11, [Art.c("reef_light"), Art.c("nacre")], false)
			for s: float in [-1.0, 1.0]:
				k.cyl(Vector3(0.35 * s, 0.7, 0.2), Vector3(0.35 * s, 0.73, 0.2), 0.22, 0.22, Art.c("cream"), 11)
				k.cyl(Vector3(0.36 * s, 0.71, -0.24), Vector3(0.36 * s, 0.86, -0.24), 0.07, 0.09, Art.c("cobalt"), 9)
				k.ring(Vector3(0.36 * s, 0.79, -0.35), Vector3.RIGHT, 0.05, 0.014, Art.c("cobalt"), 9, 4)
				k.cyl(Vector3(1.3 * s, 0, 0.1), Vector3(1.3 * s, 0.4, 0.1), 0.3, 0.34, Art.c("reef"), 6, false)
			k.ball(Vector3(-0.35, 0.77, 0.2), Vector3(0.1, 0.06, 0.08), Art.c("apricot"), 8, 5)
			k.ball(Vector3(0, 0.84, -0.05), Vector3(0.15, 0.14, 0.15), Art.c("brass"), 9, 6)
			k.cyl(Vector3(0.1, 0.84, -0.05), Vector3(0.27, 0.93, -0.05), 0.03, 0.02, Art.c("brass"), 5)
			k.box(Vector3(0, 1.0, -0.05), Vector3(0.05, 0.06, 0.05), Art.c("wood_dark"))
		"DISC_BRASS_EYELID":
			# Half of a giant iris, sunk in the shingle.
			var rows: Array[PackedVector3Array] = []
			for i: int in 9:
				var a: float = PI * i / 8.0
				var row: PackedVector3Array = []
				for j: int in 6:
					var b: float = PI * 0.5 * j / 5.0
					row.append(Vector3(cos(a) * 1.7 * cos(b * 0.9), sin(a) * 1.5 * cos(b * 0.9) - 0.1, sin(b) * 1.0))
				rows.append(row)
			k.grid(rows, [Art.c("brass"), Art.c("brass").lightened(0.12), Art.c("brass_dark")], false, false)
			var back: Array[PackedVector3Array] = []
			for r: PackedVector3Array in rows:
				var rev: PackedVector3Array = r.duplicate()
				rev.reverse()
				back.append(rev)
			k.grid(back, [Art.c("brass_dark")], false, false)
			k.ring(Vector3(0, -0.1, 0), Vector3.BACK, 1.72, 0.11, Art.c("brass_dark"), 26, 6)
			for i: int in 9:
				var a: float = 0.25 + (PI - 0.5) * i / 8.0
				var d: Vector3 = Vector3(cos(a) * 1.75, sin(a) * 1.55, 0.0)
				k.cyl(d, d * 1.32 + Vector3(0, 0, -0.35), 0.05, 0.012, Art.c("ink"), 5)
		"DISC_BREATHING_CAVE":
			# A mouth in the rock with a soft lip, and reeds that lean with every breath.
			k.ring(Vector3(0, 1.0, -1.6), Vector3.BACK, 1.05, 0.34, Art.c("coral"), 20, 8)
			k.ball(Vector3(0, 1.0, -1.95), Vector3(1.05, 1.05, 0.3), Art.c("ink"), 14, 7)
			for i: int in 14:
				var a: float = TAU * i / 14.0
				var d: Vector3 = Vector3(cos(a), sin(a), 0)
				k.tube(PackedVector3Array([Vector3(0, 1.0, -1.45) + d * 1.25, Vector3(0, 1.0, -1.0) + d * 1.5, Vector3(0, 1.0, -0.5) + d * 1.45]), [0.07, 0.05, 0.015], 5, [Art.c("nacre"), Art.c("lilac")])
	on.add_child(k.node())
