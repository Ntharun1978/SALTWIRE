class_name DeepProps
## Small and large set pieces of Lantern Deep, built at their own origin.


static func tower_stem(k: MeshKit) -> void:
	## The reef's old lighthouse, up to the hinge of its neck, 34 m above the rock.
	var pale: Color = Art.c("tower")
	var band: Color = Art.c("indigo")
	k.jitter = 0.03
	k.lathe([Vector2(6.6, -4.0), Vector2(6.0, 0.0), Vector2(5.2, 1.6), Vector2(4.6, 3.0)], 14, [Art.c("reef_dark"), Art.c("reef"), Art.c("reef_light")], false)
	var cols: Array = []
	var line: Array = []
	for i: int in 13:
		var y: float = 3.0 + i * 2.6
		line.append(Vector2(4.4 - 0.135 * i, y))
		cols.append(band if i % 4 > 1 else pale)
	k.lathe(line, 14, cols, false)
	for i: int in 6:
		var a: float = i * 1.35
		var y: float = 6.0 + i * 4.6
		var r: float = 4.4 - 0.052 * (y - 3.0)
		k.push(Transform3D(Basis(Vector3.UP, a), Vector3(0, y, 0)))
		k.box(Vector3(0, 0, r), Vector3(1.0, 1.7, 0.5), Art.c("reef_dark"))
		k.box(Vector3(0, 0, r + 0.12), Vector3(0.66, 1.3, 0.4), Art.c("lampwarm"))
		k.pop()
	k.lathe([Vector2(2.7, 34.0), Vector2(4.0, 34.4), Vector2(4.0, 34.9), Vector2(2.6, 35.0)], 16, [Art.c("brass_dark")], false)
	k.ring(Vector3(0, 35.9, 0), Vector3.UP, 3.9, 0.08, Art.c("brass"), 22, 5)
	for i: int in 11:
		var a: float = TAU * i / 11.0
		k.cyl(Vector3(cos(a) * 3.9, 34.8, sin(a) * 3.9), Vector3(cos(a) * 3.9, 35.9, sin(a) * 3.9), 0.06, 0.06, Art.c("brass"), 5)


static func tower_neck(k: MeshKit, reach: float) -> void:
	## Curves up from the hinge and over, ending `reach` metres out along -Z.
	var pts: PackedVector3Array = []
	var radii: Array = []
	var cols: Array = []
	for i: int in 17:
		var t: float = i / 16.0
		var a: float = t * PI * 0.92
		pts.append(Vector3(0, sin(a) * 15.0, -(1.0 - cos(a)) * reach / 1.96))
		radii.append(lerpf(2.5, 1.5, t))
		cols.append(Art.c("indigo") if int(i / 2.0) % 2 else Art.c("tower"))
	k.tube(pts, radii, 12, cols, false)


static func tower_head(k: MeshKit) -> void:
	## The lamp room. It shines along -Y.
	k.lathe([Vector2(0.0, 3.4), Vector2(0.7, 3.2), Vector2(1.6, 2.4), Vector2(3.4, 1.5), Vector2(3.6, 1.1), Vector2(2.9, 1.0)], 12, [Art.c("coral").darkened(0.1), Art.c("plum").darkened(0.2)], false)
	k.lathe([Vector2(2.9, 1.0), Vector2(2.9, 0.8), Vector2(3.3, 0.6), Vector2(3.3, 0.3)], 12, [Art.c("brass")], false)
	for i: int in 8:
		var a: float = TAU * i / 8.0
		k.cyl(Vector3(cos(a) * 2.7, 1.0, sin(a) * 2.7), Vector3(cos(a) * 3.0, -2.4, sin(a) * 3.0), 0.12, 0.12, Art.c("brass_dark"), 5)
	k.ring(Vector3(0, -2.4, 0), Vector3.UP, 3.1, 0.24, Art.c("brass"), 20, 6)


static func kitchen(k: MeshKit, i: int) -> void:
	## A room seen through its own ceiling. The floor is at y = 0 and the walls reach 2.2.
	var floor_col: Color = Art.c("wood_light")
	var wall: Color = [Art.c("plaster"), Art.c("mist"), Art.c("lilac")][i]
	for a: int in 5:
		k.box(Vector3(-1.44 + a * 0.72, 0.02, 0), Vector3(0.7, 0.06, 3.6), floor_col.darkened(0.06 * (a % 2)))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(1.85 * s, 1.0, 0), Vector3(0.12, 2.0, 3.7), wall)
		k.box(Vector3(0, 1.0, 1.85 * s), Vector3(3.7, 2.0, 0.12), wall.darkened(0.05))
	# Table laid for supper.
	k.cyl(Vector3(0.35, 0.72, 0.3), Vector3(0.35, 0.8, 0.3), 0.72, 0.72, Art.c("wood"), 14)
	k.cyl(Vector3(0.35, 0.0, 0.3), Vector3(0.35, 0.72, 0.3), 0.08, 0.08, Art.c("wood_dark"), 6)
	for j: int in i + 1:
		var a: float = j * TAU / (i + 1.0) + 0.6
		var at: Vector3 = Vector3(0.35 + cos(a) * 0.42, 0.82, 0.3 + sin(a) * 0.42)
		k.cyl(at, at + Vector3.UP * 0.07, 0.1, 0.17, Art.c("cobalt"), 9)
		k.cyl(at + Vector3.UP * 0.055, at + Vector3.UP * 0.075, 0.14, 0.14, Art.c("apricot"), 9)
		var seat: Vector3 = Vector3(0.35 + cos(a) * 1.05, 0, 0.3 + sin(a) * 1.05)
		k.cyl(seat + Vector3.UP * 0.42, seat + Vector3.UP * 0.48, 0.24, 0.24, Art.c("plum"), 9)
		k.cyl(seat, seat + Vector3.UP * 0.42, 0.05, 0.05, Art.c("wood_dark"), 5)
	# Stove, kettle and a hanging row of pans.
	k.box(Vector3(-1.3, 0.45, -1.3), Vector3(0.9, 0.9, 0.8), Art.c("reef_dark"))
	k.ring(Vector3(-1.3, 0.92, -1.3), Vector3.UP, 0.2, 0.03, Art.c("coral"), 12, 4)
	k.ball(Vector3(-1.3, 1.06, -1.3), Vector3(0.2, 0.16, 0.2), Art.c("brass"), 9, 5)
	k.ring(Vector3(-1.3, 1.2, -1.3), Vector3.BACK, 0.12, 0.02, Art.c("brass_dark"), 10, 4)
	k.box(Vector3(0.5, 0.45, -1.45), Vector3(2.0, 0.9, 0.55), Art.c("shutter"))
	k.box(Vector3(0.5, 0.92, -1.45), Vector3(2.1, 0.06, 0.62), Art.c("cream"))
	for j: int in 4:
		k.cyl(Vector3(-0.2 + j * 0.42, 0.95, -1.5), Vector3(-0.2 + j * 0.42, 1.15 + 0.05 * (j % 2), -1.5), 0.08, 0.07, [Art.c("coral"), Art.c("leaf"), Art.c("apricot"), Art.c("mist")][j], 8)
	k.box(Vector3(-1.2, 0.05, 1.1), Vector3(1.0, 0.03, 1.2), Art.c("plum").lightened(0.1))
	if i == 1:
		k.box(Vector3(-1.35, 0.3, 1.2), Vector3(0.7, 0.4, 1.1), Art.c("cobalt"))
		k.ball(Vector3(-1.3, 0.58, 1.1), Vector3(0.2, 0.13, 0.28), Art.c("hair"), 9, 5)


static func hut(k: MeshKit, wall_h: float) -> void:
	## Trim for a small reef house, 4.2 by 4 m, whose front faces +Z.
	k.cone_roof(Vector3(0, wall_h, 0), Vector3(4.4, 1.7, 4.2), Art.c("plum").darkened(0.15), 0.5)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(2.05 * s, wall_h / 2.0, 2.0), Vector3(0.24, wall_h, 0.24), Art.c("shutter_dark"))
		k.box(Vector3(2.05 * s, wall_h / 2.0, -2.0), Vector3(0.24, wall_h, 0.24), Art.c("shutter_dark"))
	k.box(Vector3(0, 1.5, 2.02), Vector3(1.7, 1.5, 0.12), Art.c("brass_dark"))
	k.box(Vector3(0, 0.68, 2.16), Vector3(1.9, 0.12, 0.36), Art.c("wood_light"))
	k.box(Vector3(2.12, 1.05, -0.4), Vector3(0.12, 2.1, 1.1), Art.c("coral"))
	k.ball(Vector3(2.2, 1.05, -0.05), Vector3.ONE * 0.06, Art.c("brass"), 6, 4)
	# The blind sides: a stone foot, a rail under the eaves, and a barred window with a lit pane.
	for y: Array in [[0.22, 0.44, "reef_light"], [wall_h - 0.16, 0.2, "shutter_dark"]]:
		k.box(Vector3(0, y[0], -2.02), Vector3(4.3, y[1], 0.14), Art.c(y[2]))
		k.box(Vector3(-2.12, y[0], 0), Vector3(0.14, y[1], 4.2), Art.c(y[2]))
	for side: Array in [[Vector3(0, 1.75, -2.04), 0.0], [Vector3(-2.14, 1.75, 0.2), PI / 2.0]]:
		k.at(side[0], side[1])
		k.box(Vector3.ZERO, Vector3(1.35, 1.25, 0.1), Art.c("wood_light"))
		k.box(Vector3.ZERO, Vector3(1.1, 1.0, 0.16), Art.mat("lamp_glow", Art.GLOW))
		for x: float in [-0.28, 0.0, 0.28]:
			k.box(Vector3(x, 0, 0), Vector3(0.05, 1.0, 0.2), Art.c("shutter_dark"))
		k.box(Vector3(0, -0.72, 0), Vector3(1.55, 0.1, 0.34), Art.c("wood_light"))
		k.pop()
	k.cyl(Vector3(-1.2, wall_h + 0.6, -0.8), Vector3(-1.2, wall_h + 2.4, -0.8), 0.22, 0.18, Art.c("reef_light"), 7)
	k.cone_roof(Vector3(-1.2, wall_h + 2.45, -0.8), Vector3(0.5, 0.25, 0.5), Art.c("reef_dark"), 0.12)


static func booth(k: MeshKit) -> void:
	## The keeper's lookout: a round lamp room on a stone foot. Centred, 3.2 m wide.
	k.lathe([Vector2(2.0, 0.0), Vector2(2.0, 0.5), Vector2(1.8, 0.7), Vector2(1.8, 1.4)], 10, [Art.c("reef"), Art.c("reef_light")], false)
	for i: int in 10:
		var a: float = TAU * i / 10.0
		k.cyl(Vector3(cos(a) * 1.8, 1.4, sin(a) * 1.8), Vector3(cos(a) * 1.8, 3.1, sin(a) * 1.8), 0.07, 0.07, Art.c("brass"), 5)
	k.lathe([Vector2(2.3, 3.0), Vector2(2.4, 3.2), Vector2(1.2, 4.2), Vector2(0.3, 4.7), Vector2(0.2, 5.3), Vector2(0.0, 5.4)], 10, [Art.c("plum").darkened(0.15), Art.c("plum").darkened(0.05), Art.c("plum"), Art.c("brass"), Art.c("brass")], false)
	k.ball(Vector3(0, 2.1, 0), Vector3(0.5, 0.7, 0.5), Art.c("nacre"), 10, 6)


static func lamp_post(k: MeshKit) -> void:
	k.cyl(Vector3.ZERO, Vector3(0, 2.6, 0), 0.1, 0.06, Art.c("reef_dark"), 6)
	k.tube(PackedVector3Array([Vector3(0, 2.5, 0), Vector3(0.1, 2.9, 0), Vector3(0.45, 3.0, 0), Vector3(0.7, 2.8, 0)]), [0.05, 0.05, 0.04, 0.03], 5, [Art.c("reef_dark")])
	k.box(Vector3(0.7, 2.5, 0), Vector3(0.34, 0.42, 0.34), Art.c("lampglow"))
	k.cone_roof(Vector3(0.7, 2.72, 0), Vector3(0.36, 0.2, 0.36), Art.c("shutter_dark"), 0.08)


static func reed(k: MeshKit) -> void:
	for i: int in 5:
		var a: float = i * 1.9
		var d: Vector3 = Vector3(cos(a), 0, sin(a))
		var tall: float = 0.8 + 0.18 * (i % 3)
		k.sheet(d * 0.12 + Vector3(0.03, 0, 0), d * 0.12 - Vector3(0.03, 0, 0), d * 0.34 + Vector3(-0.005, tall, 0), d * 0.34 + Vector3(0.005, tall, 0), Color(0.8, 0.85, 0.8) if i % 2 else Color.WHITE)


static func fan_coral(k: MeshKit) -> void:
	for i: int in 7:
		var a: float = (i - 3) * 0.3
		var tip: Vector3 = Vector3(sin(a) * 1.0, cos(a) * 1.15, 0.05 * (i % 2))
		k.tube(PackedVector3Array([Vector3.ZERO, tip * 0.5 + Vector3(0, 0.06, 0), tip]), [0.09, 0.055, 0.025], 5, [Color.WHITE, Color(0.85, 0.85, 0.85)])
		k.ball(tip, Vector3.ONE * 0.05, Color(1, 1, 1), 5, 3)


static func sliver(k: MeshKit) -> void:
	## A shard of mirror on a wire. It turns in the draught.
	k.quad(Vector3(-0.22, -0.5, 0.01), Vector3(0.14, -0.62, 0.01), Vector3(0.24, 0.42, 0.01), Vector3(-0.1, 0.6, 0.01), Color(1, 1, 1))
	k.quad(Vector3(-0.1, 0.6, -0.01), Vector3(0.24, 0.42, -0.01), Vector3(0.14, -0.62, -0.01), Vector3(-0.22, -0.5, -0.01), Color(0.8, 0.86, 0.92))
	k.cyl(Vector3(0, 0.5, 0), Vector3(0, 2.4, 0), 0.01, 0.01, Color(0.4, 0.4, 0.45), 4)


static func switch(k: MeshKit) -> void:
	## One room's switch: a plate, a slot and a handle worn to its owner's hand.
	k.box(Vector3.ZERO, Vector3(0.3, 0.52, 0.05), Color(0.62, 0.6, 0.56))
	k.box(Vector3(0, 0, 0.03), Vector3(0.09, 0.34, 0.03), Color(0.2, 0.2, 0.24))
	k.cyl(Vector3(0, -0.04, 0.03), Vector3(0, -0.14, 0.2), 0.03, 0.024, Color(0.85, 0.82, 0.74), 4)
	k.ball(Vector3(0, -0.15, 0.22), Vector3(0.055, 0.055, 0.055), Color.WHITE, 5, 3)
	k.box(Vector3(0, 0.36, 0.01), Vector3(0.24, 0.12, 0.06), Color(0.75, 0.8, 0.9))
