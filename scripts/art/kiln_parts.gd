class_name KilnParts
## Small shapes used all over Kiln Sound.


static func hex(k: MeshKit, foot: Vector3, height: float, r: float, col: Color, turn: float = 0.0, top: Variant = null) -> void:
	## One basalt column with a pale worn top.
	var rows: Array[PackedVector3Array] = []
	col = Color(col, Art.ROCK)
	for step: Array in [[0.0, 1.06], [0.93, 1.0], [1.0, 0.86]]:
		var row: PackedVector3Array = []
		for j: int in 6:
			var a: float = TAU * j / 6.0 + turn
			row.append(foot + Vector3(cos(a) * r * step[1], height * step[0] - (0.10 * r * (1.0 + sin(a * 2.0 + turn * 3.0 + foot.x)) if step[0] > 0.0 else 0.0), -sin(a) * r * step[1]))
		rows.append(row)
	k.grid(rows, [col, col, col.lightened(0.1)], true, false)
	var cap: Color = Color(top, Art.ROCK) if top is Color else col.lightened(0.14)
	for j: int in range(1, 5):
		k.tri(rows[2][0], rows[2][j], rows[2][j + 1], cap, false)


static func gate(size: Vector3, plain: bool) -> MeshInstance3D:
	## A sliding shutter: iron bars round a disc of dark glass, or a plank door.
	var k: MeshKit = MeshKit.new(31)
	if plain:
		k.box(Vector3(0, size.y / 2.0, 0), size, Art.mat("wood", Art.PLANK))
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
	var hull: Color = Art.mat("wood", Art.PLANK)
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


static func bowl(k: MeshKit, col: Color, crack: String) -> void:
	## A breakfast bowl. "copy" has a stamped, regular crack. "real" wanders and runs out of gold near the rim.
	k.lathe([Vector2(0.01, 0.0), Vector2(0.13, 0.0), Vector2(0.14, 0.04), Vector2(0.27, 0.12), Vector2(0.34, 0.27), Vector2(0.31, 0.27), Vector2(0.24, 0.13), Vector2(0.01, 0.07)], 16, [col.darkened(0.12), col.darkened(0.12), col, col, col, col.lightened(0.08), col.darkened(0.08), col.darkened(0.14)])
	if crack == "none":
		return
	var gold: Color = Art.c("gold_seam")
	var n: int = 9
	var line: PackedVector3Array = []
	for i: int in n:
		var t: float = float(i) / (n - 1)
		var side: float = 0.16 * (1.0 if i % 2 else -1.0) if crack == "copy" else 0.5 * sin(t * 4.0) + 0.2 * sin(t * 13.0) - 0.2
		var r: float = lerpf(0.17, 0.352, pow(t, 0.62))
		var y: float = lerpf(0.05, 0.27, pow(t, 1.25))
		line.append(Vector3(sin(side) * r, y, cos(side) * r))
	if crack == "real":
		k.tube(line.slice(0, 7), [0.02, 0.026, 0.018, 0.03, 0.02, 0.012, 0.006], 4, [gold])
		k.tube(PackedVector3Array([line[6], line[7], line[8]]), [0.006, 0.007, 0.008], 4, [Art.c("basalt")])
		k.tube(PackedVector3Array([line[3], line[3] + Vector3(-0.07, 0.05, 0.03), line[3] + Vector3(-0.1, 0.11, 0.035)]), [0.016, 0.012, 0.006], 4, [gold])
	else:
		k.tube(line, [0.016], 4, [gold])


static func cart(k: MeshKit) -> void:
	## The cooling cart: a flat bed, a copper-banded water tank and two pump posts. It runs along -Z.
	var wood: Color = Art.c("wood")
	k.box(Vector3(0, 0.62, 0), Vector3(1.7, 0.18, 3.6), wood, Art.c("wood_light"))
	for z: float in [-1.15, 1.15]:
		k.cyl(Vector3(-0.8, 0.34, z), Vector3(0.8, 0.34, z), 0.07, 0.07, Art.c("steel"), 6)
		for x: float in [-0.72, 0.72]:
			k.cyl(Vector3(x - 0.07, 0.34, z), Vector3(x + 0.07, 0.34, z), 0.34, 0.34, Art.c("basalt_light"), 12)
	k.push(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.28, 0.55)))
	k.lathe([Vector2(0.01, -0.75), Vector2(0.42, -0.7), Vector2(0.56, -0.5), Vector2(0.56, 0.5), Vector2(0.42, 0.7), Vector2(0.01, 0.75)], 12, [Art.c("glass_blue")], false)
	for y: float in [-0.45, 0.0, 0.45]:
		k.ring(Vector3(0, y, 0), Vector3.UP, 0.57, 0.035, Art.c("brass_dark"), 14, 4)
	k.pop()
	k.tube(PackedVector3Array([Vector3(0, 1.8, 0.55), Vector3(0, 2.15, 0.3), Vector3(0, 2.1, -0.6), Vector3(0, 1.2, -1.7), Vector3(0, 0.5, -2.0)]), [0.06], 6, [Art.c("brass_dark")])
	for x: float in [-0.55, 0.55]:
		k.box(Vector3(x, 0.95, 1.5), Vector3(0.5, 0.5, 0.4), wood.darkened(0.15))


static func table(k: MeshKit) -> void:
	k.box(Vector3(0, 0.76, 0), Vector3(2.3, 0.09, 1.2), Art.c("wood_light"))
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.48, 0.48]:
			k.box(Vector3(x, 0.37, z), Vector3(0.1, 0.74, 0.1), Art.c("wood"))


static func paper_roll(k: MeshKit) -> void:
	## A dispatcher's printer. Its paper has run across the floor for years.
	k.box(Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 0.7), Art.c("cobalt"), Art.c("steel"))
	k.cyl(Vector3(-0.42, 1.08, 0), Vector3(0.42, 1.08, 0), 0.2, 0.2, Art.c("paper"), 12)
	var last: Vector3 = Vector3(0, 1.0, 0.3)
	for i: int in 26:
		var t: float = i / 25.0
		var next: Vector3 = Vector3(0.5 * sin(t * 9.0), maxf(0.95 - t * 5.0, 0.02 + 0.09 * absf(sin(t * 24.0))), 0.4 + t * 3.4)
		k.sheet(last + Vector3(-0.32, 0, 0), last + Vector3(0.32, 0, 0), next + Vector3(0.32, 0, 0), next + Vector3(-0.32, 0, 0), Art.c("paper"))
		if i % 2:
			var mid: Vector3 = (last + next) / 2.0 + Vector3.UP * 0.012
			k.sheet(mid + Vector3(-0.22, 0, -0.02), mid + Vector3(0.12, 0, -0.02), mid + Vector3(0.12, 0, 0.02), mid + Vector3(-0.22, 0, 0.02), Art.c("ink"))
		last = next


static func medicine_case(k: MeshKit) -> void:
	k.box(Vector3.ZERO, Vector3(0.62, 0.44, 0.42), Art.c("pearl"), Art.c("salt"))
	for x: float in [-0.24, 0.24]:
		k.box(Vector3(x, 0, 0), Vector3(0.05, 0.47, 0.45), Art.c("wood"))
	k.box(Vector3(0, 0.02, -0.215), Vector3(0.22, 0.07, 0.02), Art.c("teal"))
	k.box(Vector3(0, 0.02, -0.215), Vector3(0.07, 0.22, 0.02), Art.c("teal"))
	k.tube(PackedVector3Array([Vector3(0.1, 0.225, -0.2), Vector3(0.16, 0.05, -0.222), Vector3(0.11, -0.05, -0.222), Vector3(0.2, -0.2, -0.222)]), [0.008], 3, [Art.c("ink")])


static func newspaper(k: MeshKit, size: Vector2) -> void:
	## One flat page: a headline, a picture and four columns, a little curled at the corners.
	var paper: Color = Art.c("news")
	var ink: Color = Art.c("news_ink")
	var w: float = size.x / 2.0
	var h: float = size.y / 2.0
	k.sheet(Vector3(-w, 0.05, -h), Vector3(0, 0, -h), Vector3(0, 0, h), Vector3(-w, 0.01, h), paper)
	k.sheet(Vector3(0, 0, -h), Vector3(w, 0.02, -h), Vector3(w, 0.07, h), Vector3(0, 0, h), paper.darkened(0.05))
	var line: Callable = func(x0: float, x1: float, z0: float, z1: float, c: Color) -> void:
		var up: float = 0.055
		k.sheet(Vector3(x0 * w, up, z0 * h), Vector3(x1 * w, up, z0 * h), Vector3(x1 * w, up, z1 * h), Vector3(x0 * w, up, z1 * h), c)
	line.call(-0.86, 0.80, -0.86, -0.66, ink)
	line.call(0.08, 0.86, -0.52, 0.10, ink.lerp(paper, 0.45))
	for col: int in 4:
		for row: int in 9:
			var x: float = -0.88 + col * 0.45
			if (col >= 2 and row < 4):
				continue
			line.call(x, x + 0.36 - 0.1 * float(row % 4 == 3), -0.5 + row * 0.155, -0.44 + row * 0.155, ink.lerp(paper, 0.35))
