class_name Landmarks
extends Node3D
## The three later islands on the horizon, each a silhouette with one light. Names and places are in
## data/presentation_r1.json. When an island becomes a real region, call `hide_one` with its letter.

var _shown: Dictionary = {}


func _ready() -> void:
	for id: String in Data.file("presentation_r1")["landmarks"]:
		var at: Array = Data.file("presentation_r1")["landmarks"][id]["at"]
		var k: MeshKit = MeshKit.new(hash(id) % 100)
		k.grade = 0.2
		match id:
			"B":
				_kiln(k)
			"C":
				_fold(k)
			"D":
				_lantern(k)
		var n: MeshInstance3D = k.node(null, false)
		n.name = id
		add_child(n)
		n.global_position = Geo.to_world(at[0], at[1])
		_shown[id] = n


func hide_one(id: String) -> void:
	if _shown.has(id):
		_shown[id].visible = false


func _mass(k: MeshKit, foot: Vector3, r: float, h: float, cols: Array, lean: float = 0.0, seg: int = 11) -> void:
	## A crag: stepped rings of rock that narrow upwards.
	var rows: Array[PackedVector3Array] = []
	var steps: int = 6
	for i: int in steps + 1:
		var u: float = float(i) / steps
		var row: PackedVector3Array = []
		for j: int in seg:
			var a: float = TAU * j / seg
			var w: float = r * (1.0 - pow(u, 1.5) * 0.82) * k.rng.randf_range(0.84, 1.14)
			row.append(foot + Vector3(cos(a) * w + lean * u * h, -4.0 + (h + 4.0) * u, -sin(a) * w))
		rows.append(row)
	k.grid(rows, cols, true, false)
	var top: Vector3 = Vector3.ZERO
	for p: Vector3 in rows[steps]:
		top += p / seg
	for j: int in seg:
		k.tri(top + Vector3.UP * 2.0, rows[steps][j], rows[steps][(j + 1) % seg], cols[-1])


func _kiln(k: MeshKit) -> void:
	## Kiln Sound: black shoulders, five chimneys and a ribbon of glass that climbs out of the tallest.
	var ash: Color = Art.c("ash")
	var warm: Color = Art.c("cliff_warm").darkened(0.35)
	_mass(k, Vector3(0, 0, 0), 128, 40, [ash.darkened(0.2), ash, ash, warm, ash.lightened(0.12)])
	_mass(k, Vector3(-86, 0, 30), 66, 26, [ash.darkened(0.2), ash, warm, ash])
	_mass(k, Vector3(82, 0, 46), 74, 32, [ash.darkened(0.2), ash, ash, warm])
	for q: Array in [[0, 0, 128, 17], [-46, 18, 84, 12], [40, 26, 96, 13], [78, 40, 66, 9], [-84, 34, 58, 9]]:
		var foot: Vector3 = Vector3(q[0], 14, q[1])
		var r: float = q[3]
		var h: float = q[2]
		k.at(foot)
		k.lathe([Vector2(r * 1.25, 0), Vector2(r * 0.86, h * 0.35), Vector2(r * 0.62, h * 0.72), Vector2(r * 0.56, h * 0.88), Vector2(r * 0.80, h * 0.92), Vector2(r * 0.74, h), Vector2(r * 0.5, h)], 10, [warm.darkened(0.25), warm, Art.c("roof_b"), warm, ash, ash, ash])
		k.ball(Vector3(0, h, 0), Vector3(r * 0.55, r * 0.7, r * 0.55), Art.mat("blossom", Art.GLOW), 8, 5)
		k.pop()
	var glass: Color = Art.c("cobalt").lightened(0.28)
	var last: Array = []
	for i: int in 57:
		var u: float = i / 56.0
		var a: float = u * TAU * 2.35
		var r: float = 14.0 + 58.0 * sin(u * PI * 0.86)
		var p: Vector3 = Vector3(cos(a) * r, 136.0 + u * 66.0 - 26.0 * sin(u * PI), sin(a) * r * 0.75)
		var wide: Vector3 = Vector3(cos(a) * 1.5, 7.5 * (1.0 - u * 0.65), sin(a) * 1.5)
		if i > 0:
			k.sheet(last[0], p - wide, p + wide, last[1], Art.mat("canvas_blue", Art.GLOW) if i % 7 == 3 else glass.lightened(0.18 * (i % 3)))
		last = [p - wide, p + wide]


func _fold(k: MeshKit) -> void:
	## The Fold: a cliff pleated like paper, and a flock of sails hanging still above it.
	var paper: Color = Art.c("stone")
	var shade: Color = Art.c("cliff_lilac")
	var n: int = 26
	for layer: int in 3:
		var pts: Array[Vector3] = []
		for i: int in n + 1:
			var u: float = float(i) / n
			var out: float = 26.0 if i % 2 == 0 else 0.0
			pts.append(Vector3(lerpf(-150, 150, u) * (1.0 - layer * 0.17), 0, 46.0 - layer * 40.0 + out - 40.0 * pow(absf(u - 0.5) * 2.0, 2.0)))
		var top: float = [48.0, 82.0, 112.0][layer]
		for i: int in n:
			var u: float = (i + 0.5) / n
			var h: float = top * (0.55 + 0.45 * sin(u * PI)) + (6.0 if i % 4 < 2 else -4.0)
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var c: Color = (paper if i % 2 == 0 else shade).lerp(Art.c("sky"), layer * 0.12)
			k.fade_quad(a + Vector3.DOWN * 4, b + Vector3.DOWN * 4, b + Vector3(0, h, -10), a + Vector3(0, h, -10), c.darkened(0.25), c)
			k.quad(a + Vector3(0, h, -10), b + Vector3(0, h, -10), b + Vector3(0, h - 8, -60), a + Vector3(0, h - 8, -60), Art.c("moss"))
	for i: int in 15:
		var a: float = i * 2.4
		var at: Vector3 = Vector3(cos(a) * (30.0 + i * 8.5), 118.0 + 30.0 * sin(i * 1.7) + i * 1.5, sin(a) * 40.0)
		var s: float = k.rng.randf_range(15, 27)
		k.push(Transform3D(Basis(Vector3.UP, 0.35 + 0.12 * (i % 3)), at))
		var col: Color = Art.c(["cream", "sky", "plum", "cream", "lilac"][i % 5])
		var foot: Vector3 = Vector3(0, -s, 0)
		for q: int in 4:
			var u0: float = q / 4.0
			var u1: float = (q + 1) / 4.0
			var belly: Callable = func(u: float) -> Vector3: return Vector3(s * 0.62 * u, -s * 0.62 + s * 0.1 * u, s * 0.34 * sin(u * PI))
			k.sheet(belly.call(u0), belly.call(u1), Vector3(s * 0.25 * u1, s * 0.6 - s * 0.35 * u1, s * 0.1 * sin(u1 * PI)), Vector3(s * 0.25 * u0, s * 0.6 - s * 0.35 * u0, s * 0.1 * sin(u0 * PI)), col.darkened(0.06 * q))
		k.beam(foot, Vector3(0, s * 0.62, 0), 0.8, 0.8, Art.c("trim"))
		k.pop()
	k.ball(Vector3(0, 128, -20), Vector3(5, 5, 5), Art.mat("lamp_glow", Art.GLOW), 8, 5)


func _lantern(k: MeshKit) -> void:
	## Lantern Deep: reef arches around a lighthouse that stands on its head and shines into the water.
	var dark: Color = Art.c("indigo").lightened(0.10)
	var slate: Color = Art.c("slate_dark").lightened(0.12)
	_mass(k, Vector3(-70, 0, 20), 78, 30, [dark, slate, slate, Art.c("slate")], 0.2)
	_mass(k, Vector3(92, 0, -10), 60, 42, [dark, slate, Art.c("slate")], -0.3)
	_mass(k, Vector3(6, 0, 70), 54, 14, [dark, slate, slate])
	for q: Array in [[-78, 24, 96, -14, 74, 14.0], [-10, 60, 104, 40, 52, 10.0], [-128, 44, -50, -30, 44, 9.0]]:
		var pts: PackedVector3Array = []
		var rad: Array[float] = []
		for i: int in 13:
			var u: float = i / 12.0
			pts.append(Vector3(lerpf(q[0], q[2], u), -6.0 + float(q[4]) * 1.7 * pow(sin(u * PI), 0.75), lerpf(q[1], q[3], u)))
			rad.append(float(q[5]) * (1.35 - 0.75 * sin(u * PI)) * k.rng.randf_range(0.86, 1.12))
		k.tube(pts, rad, 8, [slate, dark], false, true)
	# The lighthouse hangs from the great arch, lamp down.
	var pearl: Color = Art.c("pearl")
	k.at(Vector3(8, 0, 6))
	for i: int in 5:
		var y0: float = 26.0 + i * 18.0
		k.lathe([Vector2(8.0 + i * 1.5, y0), Vector2(9.5 + i * 1.5, y0 + 18.0)], 12, [pearl if i % 2 == 0 else Art.c("slate")], false)
	k.lathe([Vector2(9.5 + 6.0, 116.0), Vector2(20, 118), Vector2(19, 124), Vector2(6, 132), Vector2(0, 136)], 12, [slate], false)
	k.lathe([Vector2(0, 6.0), Vector2(7, 9.0), Vector2(12.0, 12.0), Vector2(12.0, 14.0), Vector2(7.0, 14.0)], 12, [Art.c("trim")], false)
	k.lathe([Vector2(6.5, 14.0), Vector2(6.8, 24.0)], 10, [Art.mat("spark", Art.GLOW)], false)
	k.lathe([Vector2(11.5, 24.0), Vector2(12.0, 27.0), Vector2(8.0, 27.5)], 12, [Art.c("trim")], false)
	k.lathe([Vector2(26.0, -1.0), Vector2(6.0, 10.0)], 12, [Color(Art.c("glow"), Art.GLOW)], false)
	k.pop()
