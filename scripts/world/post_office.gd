class_name PostOffice
extends Node3D
## The open sorting hall at the heart of the quay: a two-tier tiled roof on columns, and inside it the wall map,
## the great brass wheel, pigeonholes, a counter, a workbench, lamps and letters on lines.

var region: Region
var wheel: Node3D
var _k: MeshKit
var _cloth: MeshKit


func _p(e: float, n: float, up: float) -> Vector3:
	return region.enu(e, n, up)


func build(r: Region, k: MeshKit, fine: MeshKit, cloth: MeshKit) -> void:
	region = r
	_k = k
	_cloth = cloth
	_roof()
	_columns()
	_k = fine
	_counter()
	_wall_map()
	_pigeonholes()
	_workbench()
	_hanging()
	_wheel()


func _roof() -> void:
	var tile: Color = Art.mat("tile_teal", Art.TILE)
	var beam: Color = Art.c("wood_dark")
	_k.push(Transform3D(Basis.IDENTITY, _p(1.4, 1.0, 9.15)))
	TownKit.hip_roof(_k, Vector3.ZERO, 20.6, 15.6, 4.0, 1.5, tile, 0.34)
	# The lantern storey: a ring of lit glass under a second roof.
	_k.box(Vector3(0, 4.7, 0), Vector3(12.1, 1.7, 5.2), Art.mat("cream", Art.PLASTER))
	for i: int in 7:
		for s: float in [-1.0, 1.0]:
			_k.box(Vector3((i - 3) * 1.62, 4.75, s * 2.62), Vector3(1.2, 1.05, 0.08), Art.mat("lamp_glow", Art.GLOW))
			_k.box(Vector3((i - 3) * 1.62, 4.75, s * 2.67), Vector3(0.06, 1.05, 0.06), beam)
	for i: int in 8:
		for s: float in [-1.0, 1.0]:
			_k.box(Vector3((i - 3.5) * 1.62, 4.7, s * 2.64), Vector3(0.2, 1.7, 0.16), beam)
	TownKit.hip_roof(_k, Vector3(0, 5.6, 0), 12.4, 5.6, 2.5, 1.0, tile)
	for s: float in [-1.0, 1.0]:
		_k.lathe_at(Vector3(s * 3.4, 8.0, 0), [Vector2(0.0, 0.0), Vector2(0.2, 0.05), Vector2(0.1, 0.35), Vector2(0.28, 0.7), Vector2(0.06, 1.0), Vector2(0.0, 1.9)], 8, Art.mat("brass", Art.BRASS))
	_k.pop()
	# Trusses under the ceiling.
	for e: float in [-8.0, -1.0, 6.0, 11.0]:
		_k.beam(_p(e, -6.4, 8.72), _p(e, 8.2, 8.72), 0.3, 0.42, beam)
		for n: float in [-6.2, 7.6]:
			var s: float = 1.0 if n < 0.0 else -1.0
			_k.beam(_p(e, n, 7.3), _p(e, n + s * 1.5, 8.55), 0.2, 0.2, beam)
	for n: float in [-6.2, 1.6, 7.9]:
		_k.beam(_p(-8.4, n, 8.4), _p(11.4, n, 8.4), 0.26, 0.34, beam)
	for i: int in 11:
		_k.beam(_p(-9.0 + i * 2.05, -6.9, 8.86), _p(-9.0 + i * 2.05, 8.6, 8.86), 0.12, 0.14, Art.c("wood"))


func _columns() -> void:
	for q: Array in [[-8.0, -6.2], [-1.0, -6.2], [6.0, -6.2], [11.0, -6.2], [-8.0, 1.6]]:
		var foot: Vector3 = _p(q[0], q[1], 3.0)
		_k.box(foot + Vector3(0, 0.22, 0), Vector3(1.0, 0.44, 1.0), Art.c("stone"))
		_k.box(foot + Vector3(0, 0.52, 0), Vector3(0.84, 0.18, 0.84), Art.c("stone").lightened(0.1))
		_k.box(foot + Vector3(0, 5.35, 0), Vector3(0.86, 0.34, 0.86), Art.c("wood"))
		_k.box(foot + Vector3(0, 2.0, 0), Vector3(0.72, 0.1, 0.72), Art.mat("brass", Art.BRASS))
	# A dado and picture rail on the plastered walls.
	_k.box(_p(1, 7.86, 3.55), Vector3(20, 1.1, 0.1), Art.mat("tile_teal", Art.PLANK))
	_k.box(_p(1, 7.84, 4.16), Vector3(20, 0.12, 0.16), Art.c("wood_dark"))
	_k.box(_p(10.86, 3, 3.55), Vector3(0.1, 1.1, 11), Art.mat("tile_teal", Art.PLANK))
	_k.box(_p(10.84, 3, 4.16), Vector3(0.16, 0.12, 11), Art.c("wood_dark"))


func _counter() -> void:
	## Sela's counter. She stands in front of it.
	var at: Vector3 = _p(5.0, 5.9, 3.0)
	_k.at(at)
	_k.box(Vector3(0, 0.5, 0), Vector3(5.6, 1.0, 0.8), Art.mat("wood", Art.PLANK))
	_k.box(Vector3(0, 1.05, 0), Vector3(5.9, 0.1, 1.05), Art.c("wood_light"))
	for i: int in 5:
		_k.box(Vector3((i - 2) * 1.12, 0.52, 0.42), Vector3(0.9, 0.66, 0.05), Art.c("tile_teal"))
	# Scale, two mugs, ink stamp, bell, ledgers and a lamp.
	var brass: Color = Art.mat("brass", Art.BRASS)
	_k.cyl(Vector3(-1.9, 1.1, 0), Vector3(-1.9, 1.75, 0), 0.05, 0.03, brass, 6)
	_k.beam(Vector3(-2.35, 1.7, 0), Vector3(-1.45, 1.74, 0), 0.04, 0.05, brass)
	for s: float in [-1.0, 1.0]:
		_k.lathe_at(Vector3(-1.9 + s * 0.44, 1.32, 0), [Vector2(0.0, 0.0), Vector2(0.14, 0.02), Vector2(0.2, 0.08), Vector2(0.17, 0.08), Vector2(0.0, 0.03)], 9, brass)
		_k.cyl(Vector3(-1.9 + s * 0.44, 1.38, 0), Vector3(-1.9 + s * 0.44, 1.72, 0), 0.012, 0.012, brass, 4)
	for s: float in [0.0, 0.32]:
		_k.lathe_at(Vector3(0.9 + s, 1.1, 0.1 - s * 0.4), [Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.09, 0.2), Vector2(0.07, 0.2), Vector2(0.0, 0.16)], 9, Art.c("canvas_blue") if s > 0.0 else Art.c("blossom"))
	_book(Vector3(-0.2, 1.1, 0), 0.3, Art.c("indigo"))
	_book(Vector3(-0.15, 1.19, 0.02), -0.1, Art.c("plum"))
	_k.box(Vector3(2.1, 1.12, 0.15), Vector3(0.5, 0.03, 0.36), Art.c("paper"))
	_k.box(Vector3(2.2, 1.16, 0.1), Vector3(0.46, 0.03, 0.3), Art.c("paper"))
	_k.lathe_at(Vector3(1.75, 1.1, 0.3), [Vector2(0, 0), Vector2(0.09, 0), Vector2(0.05, 0.08), Vector2(0.07, 0.24), Vector2(0, 0.26)], 7, Art.c("wood_dark"))
	_k.pop()
	region.solids.solid(at + Vector3(0, 0.55, 0), Vector3(5.8, 1.1, 0.9), Basis.IDENTITY, false)


func _book(at: Vector3, yaw: float, col: Color) -> void:
	_k.at(at, yaw)
	_k.box(Vector3(0, 0.045, 0), Vector3(0.36, 0.08, 0.26), Art.c("paper"))
	_k.box(Vector3(0, 0.09, 0), Vector3(0.38, 0.02, 0.28), col)
	_k.pop()


func _wall_map() -> void:
	## The whole sea in cut card: four islands, routes of brass wire, and one gap where a town should be.
	_k.at(_p(-4.6, 7.8, 6.1))
	_k.box(Vector3.ZERO, Vector3(5.6, 3.5, 0.12), Art.c("wood_dark"))
	_k.box(Vector3(0, 0, 0.05), Vector3(5.2, 3.1, 0.1), Art.c("canvas_blue").lerp(Art.c("teal"), 0.4))
	var brass: Color = Art.mat("brass", Art.BRASS)
	var spots: Array = [[-0.2, -0.25, 0.34, "stone"], [-1.7, 0.75, 0.46, "leaf"], [1.25, 1.0, 0.36, "ash"], [1.75, -0.95, 0.4, "plum"], [-1.45, -1.1, 0.36, "indigo"]]
	for s: Array in spots:
		var pts: PackedVector3Array = []
		for i: int in 9:
			var a: float = TAU * i / 9.0
			var r: float = float(s[2]) * _k.rng.randf_range(0.78, 1.15)
			pts.append(Vector3(s[0] + cos(a) * r, s[1] + sin(a) * r, 0.14))
		for i: int in 9:
			_k.tri(Vector3(s[0], s[1], 0.17), pts[i], pts[(i + 1) % 9], Art.c(s[3]).lightened(0.12))
		_k.ball(Vector3(s[0], s[1], 0.2), Vector3.ONE * 0.06, brass, 6, 4)
	for w: Array in [[0, 1], [0, 2], [0, 3], [0, 4], [1, 4], [2, 3]]:
		var a: Vector3 = Vector3(spots[w[0]][0], spots[w[0]][1], 0.2)
		var b: Vector3 = Vector3(spots[w[1]][0], spots[w[1]][1], 0.2)
		_k.beam(a, b, 0.025, 0.025, brass)
	# The empty space, and the pin holes around it.
	_k.ring(Vector3(-0.2, 1.25, 0.11), Vector3.BACK, 0.27, 0.014, Art.c("cream"), 14, 4)
	_k.pop()


func _pigeonholes() -> void:
	for set_up: Array in [[_p(8.6, 7.72, 3.0), 0.0, 4.0], [_p(10.72, 4.0, 3.0), -PI / 2.0, 6.0]]:
		_k.at(set_up[0], set_up[1])
		var w: float = set_up[2]
		_k.box(Vector3(0, 2.0, 0.02), Vector3(w, 3.7, 0.06), Art.c("wood_dark").darkened(0.35))
		var n: int = int(w / 0.5)
		for i: int in n + 1:
			_k.box(Vector3(-w / 2.0 + i * w / n, 2.0, 0.22), Vector3(0.06, 3.7, 0.42), Art.c("wood"))
		for j: int in 8:
			_k.box(Vector3(0, 0.15 + j * 0.528, 0.22), Vector3(w + 0.06, 0.06, 0.44), Art.c("wood_light"))
		for i: int in n:
			for j: int in 7:
				if _k.rng.randf() < 0.62:
					var tone: Color = Art.c(["paper", "cream", "lilac", "blossom_pale", "mist"][_k.rng.randi() % 5])
					var tall: float = _k.rng.randf_range(0.18, 0.36)
					_k.box(Vector3(-w / 2.0 + (i + 0.5) * w / n + _k.rng.randf_range(-0.05, 0.05), 0.19 + j * 0.528 + tall / 2.0, 0.22), Vector3(_k.rng.randf_range(0.12, 0.3), tall, 0.24), tone)
		_k.pop()
	# Parcels and mail sacks in the corner.
	for q: Array in [[9.4, 6.4, 0.7, 0.2], [9.9, 5.5, 0.55, 0.8], [9.55, 6.2, 0.42, 1.1]]:
		var lift: float = 0.7 if q[2] < 0.5 else 0.0
		_parcel(_p(q[0], q[1], 3.0 + lift), q[2], q[3])
	for q: Array in [[-7.2, 6.9, 0.5], [-6.4, 7.1, 0.42], [-7.4, 6.0, 0.4]]:
		PropKit.sack(_k, _p(q[0], q[1], 3.0), q[2], Art.c("rope"))


func _parcel(at: Vector3, s: float, yaw: float) -> void:
	_k.at(at, yaw)
	_k.box(Vector3(0, s * 0.4, 0), Vector3(s * 1.2, s * 0.8, s), Art.c("beach").darkened(0.12))
	_k.box(Vector3(0, s * 0.4, 0), Vector3(s * 1.22, s * 0.82, 0.05), Art.c("cream"))
	_k.box(Vector3(0, s * 0.4, 0), Vector3(0.05, s * 0.82, s * 1.02), Art.c("cream"))
	_k.pop()


func _workbench() -> void:
	## The outfit bench: a dress form, spools and folded cloth.
	_k.at(_p(10.2, -4.2, 3.0), -PI / 2.0)
	_k.box(Vector3(0, 0.88, 0), Vector3(2.6, 0.1, 0.95), Art.c("wood_light"))
	for x: float in [-1.15, 1.15]:
		for z: float in [-0.36, 0.36]:
			_k.box(Vector3(x, 0.42, z), Vector3(0.12, 0.84, 0.12), Art.c("wood"))
	_k.box(Vector3(0, 0.24, 0), Vector3(2.3, 0.07, 0.75), Art.c("wood"))
	for i: int in 4:
		_k.cyl(Vector3(-0.9 + i * 0.27, 0.93, -0.2), Vector3(-0.9 + i * 0.27, 1.17, -0.2), 0.085, 0.085, Art.c(["rose", "canvas_blue", "jade", "lilac"][i]), 8)
	for i: int in 3:
		_k.box(Vector3(0.65, 0.98 + i * 0.09, -0.05), Vector3(0.62, 0.08, 0.46), Art.c(["plum", "cream", "tile_teal"][i]))
	_k.lathe_at(Vector3(1.75, 0, 0), [Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.05, 0.1), Vector2(0.04, 0.8), Vector2(0.17, 0.9), Vector2(0.13, 1.15), Vector2(0.21, 1.42), Vector2(0.06, 1.55), Vector2(0.05, 1.66), Vector2(0.0, 1.68)], 9, Art.c("cream"))
	_k.pop()


func _hanging() -> void:
	for q: Array in [[-4.5, 0.6], [2.5, 0.6], [8.4, 0.8], [-4.5, -4.4], [2.5, -4.4]]:
		var top: Vector3 = _p(q[0], q[1], 8.5)
		_k.beam(top, top + Vector3.DOWN * 1.2, 0.03, 0.03, Art.c("trim"))
		PropKit.lantern(_k, top + Vector3.DOWN * 1.15, 0.34)
	# Letters on lines, high above everybody's head.
	for line: Array in [[-7.6, -2.0, 5.8, 3.4], [-7.6, 4.6, 5.2, 4.8]]:
		var a: Vector3 = _p(line[0], line[1], 7.9)
		var b: Vector3 = _p(line[0] + 13.4, line[3], 7.7)
		var last: Vector3 = a
		for i: int in 18:
			var t: float = (i + 1) / 18.0
			var p: Vector3 = a.lerp(b, t) - Vector3.UP * 2.6 * t * (1.0 - t)
			_k.beam(last, p, 0.02, 0.02, Art.c("rope"))
			if i % 4 != 3:
				var m: Vector3 = (last + p) / 2.0
				var side: Vector3 = Geo.flat(p - last).normalized() * 0.21
				var c: Color = Art.c(["paper", "cream", "blossom_pale", "lilac"][i % 4])
				_cloth.quad(m - side + Vector3.DOWN * 0.34, m + side + Vector3.DOWN * 0.34, m + side, m - side, Color(c, 0.3))
			last = p


func _wheel() -> void:
	## The brass sorting wheel, the sign of the whole port. It turns slowly on the back wall.
	wheel = Node3D.new()
	wheel.name = "SortingWheel"
	var k: MeshKit = MeshKit.new(12)
	var brass: Color = Art.mat("brass", Art.BRASS)
	var dark: Color = Art.mat("brass_dark", Art.BRASS)
	k.ring(Vector3.ZERO, Vector3.BACK, 1.85, 0.12, brass, 32, 7)
	k.ring(Vector3.ZERO, Vector3.BACK, 1.28, 0.06, brass, 28, 6)
	k.ring(Vector3.ZERO, Vector3.BACK, 0.42, 0.10, dark, 16, 6)
	for i: int in 12:
		k.push(Transform3D(Basis(Vector3.BACK, TAU * i / 12.0), Vector3.ZERO))
		k.cyl(Vector3(0, 0.3, 0), Vector3(0, 1.85, 0), 0.05, 0.035, brass, 6)
		k.box(Vector3(0, 1.57, 0.05), Vector3(0.34, 0.24, 0.26), dark, brass)
		k.box(Vector3(0, 1.6, 0.12), Vector3(0.24, 0.16, 0.04), Art.c("paper"))
		k.box(Vector3(0, 2.02, 0), Vector3(0.16, 0.2, 0.16), brass)
		k.pop()
	k.ball(Vector3(0, 0, 0.12), Vector3(0.28, 0.28, 0.18), brass, 12, 6)
	wheel.add_child(k.node())
	add_child(wheel)
	wheel.global_position = _p(0.6, 7.35, 6.15)
	# Its cradle.
	_k.at(_p(0.6, 7.5, 3.0))
	for s: float in [-1.0, 1.0]:
		_k.beam(Vector3(s * 1.5, 0, 0.1), Vector3(s * 0.2, 3.2, 0.1), 0.24, 0.3, Art.c("wood_dark"))
	_k.box(Vector3(0, 0.35, 0.1), Vector3(3.7, 0.7, 0.7), Art.mat("wood", Art.PLANK))
	_k.box(Vector3(0, 0.74, 0.1), Vector3(3.9, 0.1, 0.8), Art.c("wood_light"))
	_k.pop()


func _process(delta: float) -> void:
	if wheel != null:
		wheel.rotation.z -= delta * (0.03 if Settings.get_value("reduced_motion") else 0.16)
