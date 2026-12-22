class_name KilnParts
## Small shapes used all over Kiln Sound.


static func hex(k: MeshKit, foot: Vector3, height: float, r: float, col: Color, turn: float = 0.0, top: Variant = null) -> void:
	## One basalt column with a pale worn top.
	var rows: Array[PackedVector3Array] = []
	for step: Array in [[0.0, 1.06], [0.93, 1.0], [1.0, 0.88]]:
		var row: PackedVector3Array = []
		for j: int in 6:
			var a: float = TAU * j / 6.0 + turn
			row.append(foot + Vector3(cos(a) * r * step[1], height * step[0], -sin(a) * r * step[1]))
		rows.append(row)
	k.grid(rows, [col, col, col.lightened(0.1)], true, false)
	var cap: Color = top if top is Color else col.lightened(0.14)
	for j: int in range(1, 5):
		k.tri(rows[2][0], rows[2][j], rows[2][j + 1], cap, false)


static func gate(size: Vector3, plain: bool) -> MeshInstance3D:
	## A sliding shutter: iron bars round a disc of dark glass, or a plank door.
	var k: MeshKit = MeshKit.new(31)
	if plain:
		k.box(Vector3(0, size.y / 2.0, 0), size, Art.c("wood"))
		for y: float in [0.4, size.y - 0.4]:
			k.box(Vector3(0, y, 0), Vector3(size.x + 0.08, 0.16, size.z), Art.c("steel"))
		return k.node()
	var iron: Color = Art.c("basalt_light")
	for y: float in [0.12, size.y * 0.5, size.y]:
		k.box(Vector3(0, y, 0), Vector3(0.26, 0.22, size.z), iron)
	var n: int = int(size.z / 0.62)
	for i: int in n + 1:
		var z: float = -size.z / 2.0 + size.z * i / n
		k.box(Vector3(0, size.y / 2.0, z), Vector3(0.12, size.y, 0.12), iron.darkened(0.15))
		k.box(Vector3(0, size.y + 0.2, z), Vector3(0.16, 0.34, 0.16), iron, null, 0.1)
	k.ring(Vector3(0, size.y * 0.5, 0), Vector3.RIGHT, 0.95, 0.12, Art.c("brass_dark"), 18, 5)
	k.cyl(Vector3(-0.08, size.y * 0.5, 0), Vector3(0.08, size.y * 0.5, 0), 0.9, 0.9, Art.c("glass_deep"), 18)
	return k.node()


static func barge(k: MeshKit, length: float, beam: float) -> void:
	## A flat salt barge with a swept bow and stern. Its keel lies on y = 0 along Z.
	var rows: Array[PackedVector3Array] = []
	var hull: Color = Art.c("wood")
	for i: int in 9:
		var t: float = i / 8.0 * 2.0 - 1.0
		var rise: float = pow(absf(t), 3.0) * 1.1
		var w: float = beam / 2.0 * (1.0 - 0.42 * pow(absf(t), 2.6))
		var z: float = t * length / 2.0
		var row: PackedVector3Array = [Vector3(-w * 0.78, rise, z), Vector3(w * 0.78, rise, z), Vector3(w, rise * 0.7 + 1.35, z * 1.04), Vector3(w * 1.05, rise * 0.7 + 1.6, z * 1.04), Vector3(-w * 1.05, rise * 0.7 + 1.6, z * 1.04), Vector3(-w, rise * 0.7 + 1.35, z * 1.04)]
		rows.append(row)
	k.grid(rows, [hull, hull.darkened(0.12)], true, false)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * beam * 0.49, 1.62, 0), Vector3(0.22, 0.2, length * 0.8), Art.c("wood_light"))
	# Salt heaped along the deck.
	for i: int in 4:
		var z: float = (i - 1.5) * length * 0.2
		heap(k, Vector3(0.2 * (i % 2), 1.55, z), beam * 0.4, 1.05 + 0.2 * (i % 2))


static func heap(k: MeshKit, at: Vector3, r: float, h: float) -> void:
	k.push(Transform3D(Basis.IDENTITY, at))
	k.lathe([Vector2(r, 0), Vector2(r * 0.6, h * 0.6), Vector2(r * 0.12, h * 0.97), Vector2(0.01, h)], 9, [Art.c("salt_shade"), Art.c("salt")])
	k.pop()
