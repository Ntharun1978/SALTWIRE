class_name HallArt
## Small props of the sorting hall, and the lights and boats that fill it.


static func glow() -> ShaderMaterial:
	return Art.shader("hall_glow")


static func boat(k: MeshKit, col: Color, both: bool = true) -> void:
	## A folded paper boat, 1.6 m long, bow towards +Z.
	var bow: Vector3 = Vector3(0, 0.42, 0.8)
	var stern: Vector3 = Vector3(0, 0.42, -0.8)
	var keel: Array[Vector3] = [Vector3(0, 0, 0.34), Vector3(0, 0, -0.34)]
	var peak: Vector3 = Vector3(0, 0.78, 0)
	for s: float in [-1.0, 1.0]:
		var rim: Vector3 = Vector3(0.36 * s, 0.34, 0)
		var faces: Array = [[bow, rim, keel[0]], [keel[0], rim, keel[1]], [keel[1], rim, stern], [Vector3(0, 0.1, 0.42), Vector3(0.1 * s, 0.12, 0), peak], [peak, Vector3(0.1 * s, 0.12, 0), Vector3(0, 0.1, -0.42)]]
		for f: Array in faces:
			var tone: Color = col if s > 0.0 else col.darkened(0.1)
			k.tri(f[0], f[1], f[2], tone)
			if both:
				k.tri(f[2], f[1], f[0], tone.darkened(0.06))


static func boats(count: int, seed_value: int = 11) -> MultiMeshInstance3D:
	## The flight around the desk. Low and slow near the lamp, wide and high further out.
	var k: MeshKit = MeshKit.new(seed_value)
	k.jitter = 0.03
	boat(k, Color.WHITE, false)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = k.commit(Art.own("hall_boats"))
	mm.instance_count = count
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in count:
		var near: bool = i % 6 == 0
		var t: float = rng.randf()
		var r: float = rng.randf_range(1.9, 3.0) if near else lerpf(5.4, 13.5, sqrt(t))
		var h: float = rng.randf_range(1.0, 2.6) if near else rng.randf_range(4.6, 13.0) - r * 0.05
		var size: float = rng.randf_range(0.16, 0.24) if near else rng.randf_range(0.34, 0.62)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3.ZERO))
		mm.set_instance_color(i, [Art.c("paper"), Art.c("cream"), Art.c("lilac"), Art.c("mist")][rng.randi() % 4])
		mm.set_instance_custom_data(i, Color(r / size, h / size, rng.randf() * TAU, rng.randf_range(0.10, 0.2) * (1.6 if near else 1.0)))
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-16, -1, -16), Vector3(32, 18, 32))
	return n


static func halo(col: Color, size: float) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE * size
	m.mesh = q
	var mat: ShaderMaterial = Art.own("hall_halo")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arrays: Array = q.get_mesh_arrays()
	var cols: PackedColorArray = []
	for i: int in arrays[Mesh.ARRAY_VERTEX].size():
		cols.append(col)
	arrays[Mesh.ARRAY_COLOR] = cols
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.mesh = am
	m.extra_cull_margin = size
	return m


static func halos(points: PackedVector3Array, col: Color, size: float) -> MultiMeshInstance3D:
	## Many lamps in one draw call.
	var one: MeshInstance3D = halo(Color.WHITE, 1.0)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = one.mesh
	mm.instance_count = points.size()
	for i: int in points.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), points[i]))
		mm.set_instance_color(i, col)
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = one.material_override
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.free()
	return n


static func beam(top: float, bottom: float, height: float, tint: Color, strength: float) -> MeshInstance3D:
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 28
	c.rings = 1
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = c
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: ShaderMaterial = Art.own("hall_beam")
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("strength", strength)
	m.material_override = mat
	return m


static func desk(k: MeshKit) -> void:
	## Sela's kind of desk: a slope, a drawer, a lamp and two mugs. Front towards +Z.
	var wood: Color = Art.c("wood_light")
	k.box(Vector3(0, 0.88, 0), Vector3(1.7, 0.08, 0.95), wood)
	for x: float in [-0.74, 0.74]:
		for z: float in [-0.36, 0.36]:
			k.box(Vector3(x, 0.43, z), Vector3(0.1, 0.86, 0.1), Art.c("wood"), null, 1.3)
	k.box(Vector3(0, 0.74, 0.02), Vector3(1.45, 0.2, 0.82), Art.c("wood"))
	for x: float in [-0.36, 0.36]:
		k.box(Vector3(x, 0.74, 0.44), Vector3(0.62, 0.15, 0.02), wood)
		k.ball(Vector3(x, 0.74, 0.47), Vector3.ONE * 0.035, Art.mat("brass", Art.BRASS), 6, 4)
	k.box(Vector3(0, 1.02, -0.4), Vector3(1.66, 0.22, 0.12), Art.c("wood"))
	for i: int in 6:
		k.box(Vector3(-0.62 + i * 0.25, 1.08, -0.4), Vector3(0.17, 0.2, 0.08), [Art.c("paper"), Art.c("cream"), Art.c("lilac")][i % 3])
	k.push(Transform3D(Basis(Vector3.UP, 0.15), Vector3(-0.05, 0.935, 0.1)))
	k.box(Vector3.ZERO, Vector3(0.52, 0.015, 0.36), Art.c("paper"))
	for i: int in 5:
		k.box(Vector3(-0.02, 0.01, -0.12 + i * 0.055), Vector3(0.38 - 0.05 * (i % 2), 0.006, 0.012), Art.c("ink"))
	k.pop()
	for m: Array in [[Vector3(0.44, 0.92, 0.14), Art.c("teal"), 0.6], [Vector3(0.64, 0.92, -0.04), Art.c("cream"), -0.8]]:
		mug(k, m[0], m[1], m[2])
	k.cyl(Vector3(-0.6, 0.92, -0.1), Vector3(-0.6, 0.95, -0.1), 0.13, 0.11, Art.mat("brass_dark", Art.BRASS), 10)
	k.tube(PackedVector3Array([Vector3(-0.6, 0.95, -0.1), Vector3(-0.66, 1.25, -0.12), Vector3(-0.5, 1.46, 0.0)]), [0.02], 5, [Art.mat("brass", Art.BRASS)])


static func mug(k: MeshKit, at: Vector3, col: Color, turn: float) -> void:
	k.at(at, turn)
	k.lathe([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.075, 0.02), Vector2(0.078, 0.16), Vector2(0.066, 0.16), Vector2(0.062, 0.12), Vector2(0.0, 0.12)], 12, [col, col, col, col, col.darkened(0.2), Art.c("bark")])
	k.tube(PackedVector3Array([Vector3(0.075, 0.13, 0), Vector3(0.13, 0.12, 0), Vector3(0.13, 0.05, 0), Vector3(0.075, 0.035, 0)]), [0.014], 5, [col])
	k.pop()


static func desk_lamp(k: MeshKit) -> void:
	k.jitter = 0.0
	k.ball(Vector3(-0.47, 1.47, 0.03), Vector3(0.11, 0.09, 0.11), Art.c("hall_warm"), 10, 6)


static func letter_pier(k: MeshKit, seed_value: int) -> void:
	## A standing envelope as tall as a house door, tied with cord, flap folded over at the top. Faces +Z.
	k.rng.seed = seed_value
	var w: float = 2.7
	var h: float = 4.4
	var d: float = 0.95
	var body: Color = Art.c("cream")
	k.box(Vector3(0, 0.18, 0), Vector3(w + 0.5, 0.36, d + 0.5), Art.c("stone_dark"), Art.c("stone"))
	k.box(Vector3(0, 0.36 + h / 2.0, 0), Vector3(w, h, d), body, Art.c("paper"))
	for s: float in [1.0, -1.0]:
		var z: float = (d / 2.0 + 0.03) * s
		var tl: Vector3 = Vector3(-w / 2.0 * s, h + 0.36, z)
		var tr: Vector3 = Vector3(w / 2.0 * s, h + 0.36, z)
		var tip: Vector3 = Vector3(0, h * 0.5 + 0.2, z + 0.1 * s)
		k.tri(tl, tip, tr, Art.c("paper"))
		for e: Array in [[tl, tip], [tip, tr]]:
			k.beam(e[0], e[1], 0.05, 0.05, Art.c("wood_light"))
		for c: float in [-1.0, 1.0]:
			k.beam(Vector3(c * w / 2.0, 0.4, z), Vector3(c * 0.2, h * 0.45, z), 0.04, 0.04, Art.c("stone_warm"))
		k.push(Transform3D(Basis.IDENTITY, tip + Vector3(0, 0.1, 0.05 * s)))
		k.cyl(Vector3(0, 0, -0.06), Vector3(0, 0, 0.06), 0.4, 0.36, Art.c("plum"), 14)
		Etch.draw(k, "bell", 0.24, Art.c("lilac"))
		k.pop()
	k.box(Vector3(0, 0.36 + h * 0.3, 0), Vector3(w + 0.08, 0.1, d + 0.08), Art.mat("brass_dark", Art.BRASS))


static func tray(k: MeshKit, symbol: String, sign_at: Vector3) -> void:
	## A brass sorting tray on a floor plate, beside a tall sign with its emblem. The sign faces +Z.
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.05, 0), 3.05, 3.05, Art.c("wood_dark"), 30, false)
	k.ring(Vector3(0, 0.05, 0), Vector3.UP, 3.0, 0.06, Art.mat("brass", Art.BRASS), 34, 5)
	k.ring(Vector3(0, 0.05, 0), Vector3.UP, 1.45, 0.04, Art.mat("brass", Art.BRASS), 24, 4)
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.055, 0)))
	Etch.draw(k, symbol, 1.15, Art.c("cream"))
	k.pop()
	k.push(Transform3D(Basis.IDENTITY, sign_at))
	k.box(Vector3(0, 0.12, 0), Vector3(1.0, 0.24, 0.7), Art.c("stone_dark"))
	k.cyl(Vector3(0, 0.2, 0), Vector3(0, 2.5, 0), 0.11, 0.08, Art.mat("brass", Art.BRASS), 8)
	k.push(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 3.35, 0)))
	k.cyl(Vector3(0, 0, -0.09), Vector3(0, 0, 0.05), 1.06, 1.06, Art.mat("brass", Art.BRASS), 24)
	k.cyl(Vector3(0, 0, 0.0), Vector3(0, 0, 0.1), 0.94, 0.94, Art.c("cream"), 24)
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.12)))
	Etch.draw(k, symbol, 0.72, Art.c("ink"))
	k.pop()
	k.pop()
	k.pop()


static func wave_mesh(sheets: int, layers: int, seed_value: int = 5) -> ArrayMesh:
	## Loose sheets in stacked rings. hall_paper.gdshader puts them in a circle and moves them.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var col: PackedColorArray = []
	for l: int in layers:
		for i: int in sheets:
			var a: float = (i + rng.randf_range(-0.3, 0.3) + 0.5 * (l % 2)) / sheets
			var r: float = rng.randf()
			var tone: Color = [Art.c("paper"), Art.c("cream"), Art.c("lilac"), Art.c("mist"), Art.c("paper")][rng.randi() % 5]
			var w: float = rng.randf_range(0.34, 0.6)
			var h: float = rng.randf_range(0.9, 1.5) / layers
			var tilt: float = rng.randf_range(-0.25, 0.25)
			for q: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
				v.append(Vector3(q.x * w + tilt * q.y, q.y * h, 0.0))
				uv.append(Vector2(a, q.y))
				uv2.append(Vector2(r, float(l) / layers))
				col.append(tone)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	var n: PackedVector3Array = []
	n.resize(v.size())
	n.fill(Vector3.BACK)
	arr[Mesh.ARRAY_NORMAL] = n
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
