class_name FestivalArt
## Bellwake's dock on the last evening: planks, lanterns, terraces with lit windows, lamps on the water, the boats of the crews.

const DECK_Y: float = 1.1


static func pier(k: MeshKit, fine: MeshKit, cloth: MeshKit) -> void:
	## Runs from the town at z = -20 to its end at z = 12. Boards across, with a wider head where the table stands.
	for part: Array in [[-20.0, 2.0, 2.8], [2.0, 12.0, 4.0]]:
		var n: int = roundi((part[1] - part[0]) / 0.5)
		for i: int in n:
			var z: float = part[0] + 0.25 + i * 0.5
			var worn: float = 0.10 * k.rng.randf()
			# New boards are pale. The dock was mended with whatever each house could spare.
			var fresh: bool = k.rng.randf() < 0.28
			var c: Color = Art.c("wood_light") if fresh else Art.c("wood")
			k.box(Vector3(k.rng.randf_range(-0.05, 0.05), DECK_Y - 0.06, z), Vector3(part[2] * 2.0, 0.12, 0.46), Color(c.darkened(worn), Art.PLANK))
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * part[2] * 0.82, DECK_Y - 0.26, part[0]), Vector3(s * part[2] * 0.82, DECK_Y - 0.26, part[1]), 0.2, 0.28, Art.c("wood_dark"))
			for z: float in range(int(part[0]) + 2, int(part[1]) + 1, 5):
				PropKit.pile(k, Vector3(s * (part[2] - 0.05), -2.2, z), Vector3(s * (part[2] - 0.05), DECK_Y + 0.62, z))
	for at: Vector3 in [Vector3(-2.45, DECK_Y, -14), Vector3(2.45, DECK_Y, -8), Vector3(-2.45, DECK_Y, -1.5), Vector3(3.6, DECK_Y, 3.4), Vector3(-3.6, DECK_Y, 10.6)]:
		PropKit.lamp_post(k, at, PI / 2.0 if at.x < 0.0 else -PI / 2.0, 3.3)
	var poles: Array[Vector3] = [Vector3(-3.7, DECK_Y, 3.0), Vector3(3.7, DECK_Y, 11.4), Vector3(-3.7, DECK_Y, 11.4), Vector3(2.5, DECK_Y, -4.0), Vector3(-2.5, DECK_Y, -10.0), Vector3(2.5, DECK_Y, -17.0)]
	for p: Vector3 in poles:
		k.cyl(p, p + Vector3.UP * 4.4, 0.07, 0.05, Art.c("wood_dark"), 6)
		k.ball(p + Vector3.UP * 4.45, Vector3.ONE * 0.1, Art.mat("brass", Art.BRASS), 6, 4)
	var cols: Array = ["teal_light", "cream", "lilac", "sky", "mint"]
	for q: Array in [[0, 1], [0, 3], [3, 4], [4, 5], [2, 1]]:
		string_of_lamps(fine, poles[q[0]] + Vector3.UP * 4.3, poles[q[1]] + Vector3.UP * 4.3, 0.5)
	PropKit.bunting(k, cloth, poles[2] + Vector3.UP * 4.0, poles[0] + Vector3.UP * 4.0, 0.35, cols)
	PropKit.heap(k, Vector3(2.0, DECK_Y, -12.0))
	PropKit.barrel(k, Vector3(-3.3, DECK_Y, 5.4), 0.95)
	PropKit.crate(k, Vector3(3.2, DECK_Y, 5.2), 0.8, 0.3)
	PropKit.rope_coil(k, Vector3(-3.0, DECK_Y, 8.2), 0.32)


static func string_of_lamps(k: MeshKit, a: Vector3, b: Vector3, sag: float) -> void:
	var n: int = maxi(4, int(a.distance_to(b) / 1.5))
	var last: Vector3 = a
	for i: int in n:
		var t: float = float(i + 1) / n
		var p: Vector3 = a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		k.beam(last, p, 0.025, 0.025, Art.c("trim"))
		if i < n - 1:
			var c: Color = Art.mat(["lamp_glow", "lilac", "lamp_glow", "mint"][i % 4], Art.GLOW)
			k.lathe_at(p + Vector3.DOWN * 0.42, [Vector2(0, 0), Vector2(0.12, 0.05), Vector2(0.17, 0.18), Vector2(0.12, 0.31), Vector2(0, 0.36)], 7, c)
		last = p


static func table(k: MeshKit) -> void:
	## The table at the end of the dock, with two stools and two mugs. Its middle is the origin.
	k.cyl(Vector3(0, 0.70, 0), Vector3(0, 0.76, 0), 0.62, 0.62, Art.mat("wood_light", Art.PLANK), 14)
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.7, 0), 0.10, 0.07, Art.c("wood_dark"), 8)
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.05, 0), 0.34, 0.3, Art.c("wood_dark"), 10)
	for s: float in [-1.0, 1.0]:
		var c: Vector3 = Vector3(s * 1.12, 0, 0.1)
		k.cyl(c + Vector3.UP * 0.38, c + Vector3.UP * 0.45, 0.24, 0.25, Art.c("wood_light"), 10)
		for j: int in 3:
			var a: float = TAU * j / 3.0
			k.cyl(c + Vector3(cos(a) * 0.23, 0, sin(a) * 0.23), c + Vector3(cos(a) * 0.12, 0.4, sin(a) * 0.12), 0.03, 0.03, Art.c("wood_dark"), 5)
		HallArt.mug(k, Vector3(s * 0.36, 0.76, -0.04), Art.c("teal_light" if s > 0.0 else "lilac"), s)
	PropKit.lantern(k, Vector3(0.0, 1.38, -0.26), 0.13)
	k.cyl(Vector3(0.0, 0.76, -0.34), Vector3(0.0, 1.4, -0.34), 0.02, 0.02, Art.c("trim"), 5)
	k.beam(Vector3(0, 1.39, -0.34), Vector3(0, 1.39, -0.22), 0.03, 0.03, Art.c("trim"))


static func ticket(k: MeshKit) -> void:
	## A festival ticket with a boat on it.
	k.box(Vector3(0, 0.006, 0), Vector3(0.24, 0.012, 0.13), Art.c("cream"))
	k.box(Vector3(-0.09, 0.014, 0), Vector3(0.012, 0.006, 0.12), Art.c("teal"))
	k.tri(Vector3(-0.04, 0.016, 0.03), Vector3(0.09, 0.016, 0.03), Vector3(0.025, 0.016, -0.045), Art.c("teal"))


static func town(k: MeshKit, fine: MeshKit) -> void:
	## Three terraces of houses above the quay wall and the bell tower over them. Seen from the water only.
	k.box(Vector3(0, -0.6, -29.0), Vector3(84, 5.2, 18), Art.mat("stone_dark", Art.BLOCK), Art.mat("stone", Art.PAVING))
	k.box(Vector3(-4, 2.6, -44.0), Vector3(70, 8.6, 20), Art.mat("stone_dark", Art.BLOCK), Art.c("stone"))
	k.box(Vector3(4, 6.4, -60.0), Vector3(54, 14.0, 18), Art.mat("stone_dark", Art.BLOCK), Art.c("stone"))
	var walls: Array[String] = ["plaster", "plaster_b", "lilac", "mist", "plaster"]
	var tiles: Array[String] = ["roof_b", "tile_teal", "roof", "slate_dark", "tile_teal"]
	var rows: Array = [[2.0, -27.0, [-35, -26, -18, -10, 10, 18, 27, 36]], [6.9, -43.0, [-32, -22, -12, -2, 9, 19, 28]], [13.4, -59.0, [-17, -7, 14, 24]]]
	var i: int = 0
	for row: Array in rows:
		for x: int in row[2]:
			var w: float = k.rng.randf_range(5.6, 7.4)
			var at: Vector3 = Vector3(x + k.rng.randf_range(-0.8, 0.8), row[0], row[1] + k.rng.randf_range(-1.5, 1.5))
			var turn: float = k.rng.randf_range(-0.14, 0.14)
			k.at(at, turn)
			fine.at(at, turn)
			TownKit.house(k, fine, w, 6.0, 1 + (i * 7 + 1) % 3, Art.c(walls[i % 5]), Art.mat(tiles[(i * 3) % 5], Art.TILE), Art.c(["teal", "cobalt", "plum", "leaf_deep"][i % 4]), i % 3 == 2)
			k.pop()
			fine.pop()
			i += 1
	k.at(Vector3(4, 13.0, -62), 0.0)
	TownKit.bell_tower(k)
	k.pop()
	for x: float in [-14.0, 0.0, 14.0]:
		string_of_lamps(fine, Vector3(x, 7.0, -21.5), Vector3(x + 14.0, 7.0, -21.5), 0.9)
	k.drop_backs(Vector3.BACK)
	fine.drop_backs(Vector3.BACK)


static func delivery_boat() -> MeshKit:
	## The small boat Iri becomes captain of: a cuddy for the mail, a lantern on the stem, crates and a pennant pole.
	var k: MeshKit = MeshKit.new(44)
	PropKit.hull(k, 5.4, 1.05, 0.72, 0.2, Art.c("teal"), Art.c("cream"))
	k.box(Vector3(0, 0.75, -0.9), Vector3(1.5, 0.9, 1.3), Art.mat("cream", Art.PLANK), Art.c("teal_light"))
	k.cone_roof(Vector3(0, 1.2, -0.9), Vector3(1.6, 0.28, 1.4), Art.c("tile_teal"), 0.14)
	for x: float in [-0.76, 0.76]:
		k.cyl(Vector3(x * 0.99, 0.8, -0.9), Vector3(x * 1.02, 0.8, -0.9), 0.22, 0.22, Art.mat("lamp_glow", Art.GLOW), 10)
		k.ring(Vector3(x * 1.02, 0.8, -0.9), Vector3.RIGHT, 0.23, 0.035, Art.mat("brass", Art.BRASS), 12, 5)
	k.cyl(Vector3(0, 0.7, -2.35), Vector3(0, 2.0, -2.45), 0.04, 0.03, Art.c("wood_dark"), 6)
	PropKit.lantern(k, Vector3(0, 2.0, -2.5), 0.17)
	k.box(Vector3(0, 0.5, 1.9), Vector3(1.3, 0.1, 0.4), Art.c("wood_light"))
	k.box(Vector3(0.45, 0.42, 0.35), Vector3(0.5, 0.42, 0.5), Art.c("wood_light"))
	k.box(Vector3(-0.42, 0.36, 0.2), Vector3(0.46, 0.3, 0.4), Art.c("paper"))
	k.beam(Vector3(0.28, 0.72, 1.75), Vector3(0.05, 0.86, 2.75), 0.05, 0.05, Art.c("wood_light"))
	k.box(Vector3(0, 0.05, 2.75), Vector3(0.06, 1.2, 0.36), Art.c("wood_dark"))
	return k


static func crew_boat(col: String, seed_value: int) -> MeshKit:
	## One of the four route boats. Its lamp is a separate node, so it can be lit.
	var k: MeshKit = MeshKit.new(seed_value)
	PropKit.hull(k, 4.8, 0.95, 0.64, 0.18, Art.c(col), Art.c("cream"))
	k.cyl(Vector3(0, 0.1, -0.5), Vector3(0, 3.1, -0.5), 0.06, 0.04, Art.c("wood_dark"), 6)
	k.beam(Vector3(0, 3.0, -0.5), Vector3(0, 3.0, 0.3), 0.05, 0.05, Art.c("wood_dark"))
	k.box(Vector3(0, 0.42, 1.0), Vector3(1.3, 0.08, 0.34), Art.c("wood_light"))
	k.box(Vector3(0.1, 0.38, -1.2), Vector3(0.7, 0.36, 0.5), Art.c("paper"))
	return k


static func mast_lamp() -> MeshKit:
	var k: MeshKit = MeshKit.new(8)
	k.lathe_at(Vector3(0, 2.2, 0.3), [Vector2(0, 0), Vector2(0.2, 0.08), Vector2(0.30, 0.36), Vector2(0.2, 0.64), Vector2(0, 0.72)], 9, Art.c("hall_warm"))
	return k


static func exchange(k: MeshKit, fine: MeshKit, cloth: MeshKit) -> void:
	## The floating exchange: a barge with a counter towards +X, pigeonholes and a striped roof. Deck at 1.1 m.
	k.box(Vector3(0, 0.35, 0), Vector3(5.6, 1.4, 8.4), Art.mat("teal", Art.PLANK), Art.mat("wood_light", Art.PLANK), 1.05)
	k.box(Vector3(0, 0.95, 0), Vector3(5.9, 0.16, 8.7), Art.c("cream"))
	for x: float in [-2.4, 2.4]:
		for z: float in [-3.6, 0.0, 3.6]:
			k.cyl(Vector3(x, 1.05, z), Vector3(x, 4.0, z), 0.08, 0.07, Art.c("wood_dark"), 7)
	k.beam(Vector3(2.4, 4.0, -3.8), Vector3(2.4, 4.0, 3.8), 0.12, 0.16, Art.c("wood_dark"))
	k.beam(Vector3(-2.4, 4.7, -3.8), Vector3(-2.4, 4.7, 3.8), 0.12, 0.16, Art.c("wood_dark"))
	PropKit.awning(cloth, Vector3(-2.5, 4.75, 0), 8.0, 5.6, Art.c("canvas_blue"), Art.c("cream"))
	k.box(Vector3(1.7, 1.55, 0.6), Vector3(0.7, 0.95, 5.0), Art.mat("wood", Art.PLANK), Art.mat("wood_light", Art.PLANK))
	k.box(Vector3(2.08, 1.55, 0.6), Vector3(0.04, 0.5, 4.4), Art.c("cream"))
	fine.push(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(2.12, 1.55, 0.6)))
	Etch.draw(fine, "sail", 0.3, Art.c("teal"))
	fine.pop()
	for row: int in 5:
		for col: int in 9:
			var at: Vector3 = Vector3(-2.3, 1.45 + row * 0.5, -3.2 + col * 0.8)
			fine.box(at, Vector3(0.5, 0.42, 0.7), Art.c("wood_dark"))
			if k.rng.randf() < 0.7:
				fine.box(at + Vector3(0.24, -0.06, k.rng.randf_range(-0.1, 0.1)), Vector3(0.08, 0.24, 0.4), Art.c(["paper", "cream", "lilac", "mist"][k.rng.randi() % 4]))
	string_of_lamps(fine, Vector3(2.4, 3.95, -3.8), Vector3(2.4, 3.95, 3.8), 0.25)


static func parcel(k: MeshKit) -> void:
	k.box(Vector3.ZERO, Vector3(0.36, 0.26, 0.28), Art.c("paper"))
	k.box(Vector3(0, 0.0, 0), Vector3(0.37, 0.27, 0.03), Art.c("teal"))
	k.box(Vector3(0, 0.0, 0), Vector3(0.03, 0.27, 0.29), Art.c("teal"))
	k.box(Vector3(0.1, 0.135, 0.07), Vector3(0.1, 0.01, 0.08), Art.c("lilac"))


static func boat_frame(k: MeshKit) -> void:
	## Ribs of a boat that Iri and Teo are building, on two trestles.
	k.beam(Vector3(0, 0.75, -1.9), Vector3(0, 0.75, 1.9), 0.12, 0.16, Art.c("wood_light"))
	k.beam(Vector3(0, 0.75, -1.9), Vector3(0, 1.75, -2.35), 0.12, 0.14, Art.c("wood_light"))
	for i: int in 7:
		var z: float = -1.5 + i * 0.5
		var w: float = 0.75 * pow(sin(PI * (0.14 + 0.62 * i / 6.0)), 0.7)
		for s: float in [-1.0, 1.0]:
			k.tube(PackedVector3Array([Vector3(0, 0.78, z), Vector3(s * w * 0.7, 0.9, z), Vector3(s * w, 1.25, z), Vector3(s * w * 1.05, 1.6, z)]), [0.045], 5, [Art.c("wood_light")])
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 0.35, 1.0, -1.7), Vector3(s * 0.6, 0.98, 1.6), 0.03, 0.2, Art.c("wood"))
	for z: float in [-1.1, 1.1]:
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(s * 0.55, 0, z), Vector3(s * 0.12, 0.7, z), 0.08, 0.08, Art.c("wood_dark"))
		k.beam(Vector3(-0.5, 0.68, z), Vector3(0.5, 0.68, z), 0.1, 0.1, Art.c("wood_dark"))


static func water_lamps(count: int, field: Vector2, seed_value: int = 21) -> MultiMeshInstance3D:
	var k: MeshKit = MeshKit.new(3)
	k.lathe([Vector2(0, 0.0), Vector2(0.34, 0.02), Vector2(0.42, 0.10), Vector2(0.24, 0.12)], 8, [Art.c("cream")], false)
	k.lathe([Vector2(0.20, 0.12), Vector2(0.24, 0.34), Vector2(0.17, 0.56)], 8, [Color(Color.WHITE, 0.2)], true)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = k.commit(Art.own("festival_lamps"))
	mm.instance_count = count
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in count:
		var x: float = rng.randf_range(-0.5, 0.5)
		x += signf(x) * 4.6 / field.x
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_color(i, Art.c(["hall_warm", "hall_warm", "lilac", "mint", "lamp_glow"][rng.randi() % 5]))
		mm.set_instance_custom_data(i, Color(x, rng.randf_range(-0.5, 0.5), rng.randf(), rng.randf()))
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-field.x, -1, -field.y), Vector3(field.x * 2.0, 3, field.y * 2.0))
	(mm.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("field", field)
	return n


static func clock_face() -> Node3D:
	## Twelve marks and two hands that turn the sorting face into a clock. Sits just in front of the mask.
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(4)
	for i: int in 12:
		var a: float = TAU * i / 12.0
		k.push(Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a) * 2.05, cos(a) * 2.05, 0)))
		k.box(Vector3.ZERO, Vector3(0.16 if i % 3 == 0 else 0.09, 0.42 if i % 3 == 0 else 0.26, 0.08), Art.c("ink"))
		k.pop()
	k.ring(Vector3(0, 0, -0.06), Vector3.BACK, 2.34, 0.10, Art.mat("brass", Art.BRASS), 32, 6)
	n.add_child(k.node(null, false))
	for hand: Array in [["Hour", 1.15, 0.17], ["Minute", 1.75, 0.11]]:
		var h: MeshKit = MeshKit.new(5)
		h.box(Vector3(0, hand[1] * 0.42, 0.1), Vector3(hand[2], hand[1], 0.05), Art.c("ink"))
		h.ball(Vector3(0, hand[1] * 0.92, 0.1), Vector3(hand[2] * 1.1, hand[2] * 1.4, 0.05), Art.c("ink"), 8, 5)
		var m: MeshInstance3D = h.node(null, false)
		m.name = hand[0]
		n.add_child(m)
	k = MeshKit.new(6)
	k.ball(Vector3(0, 0, 0.14), Vector3(0.18, 0.18, 0.08), Art.mat("brass", Art.BRASS), 10, 6)
	n.add_child(k.node(null, false))
	return n
