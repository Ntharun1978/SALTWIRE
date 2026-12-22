class_name HallShell
## The room itself. Its walls have one side only, turned inwards: from outside they are not drawn,
## so the camera can stand behind Iri at the edge of the floor and still see everything.

const R: float = 16.9
const SIDES: int = 24
const WALL_H: float = 15.0


static func dir(a: float) -> Vector3:
	## 0 is north, clockwise seen from above.
	return Vector3(sin(a), 0, -cos(a))


static func floor_mesh() -> MeshKit:
	var k: MeshKit = MeshKit.new(21)
	k.jitter = 0.04
	# Boards laid in rings, with brass inlays between them.
	var bands: Array = [[0.0, 4.0, "wood_dark"], [4.0, 7.4, "wood"], [7.4, 11.0, "wood_dark"], [11.0, 14.2, "wood"], [14.2, 16.9, "slate_dark"]]
	for b: Array in bands:
		var n: int = 48
		for i: int in n:
			var a0: float = TAU * i / n
			var a1: float = TAU * (i + 1) / n
			k.quad(dir(a1) * b[0], dir(a1) * b[1], dir(a0) * b[1], dir(a0) * b[0], Art.c(b[2]))
	for r: float in [4.0, 7.4, 11.0, 14.2]:
		_flat_ring(k, r, 0.07, Art.c("brass"), 0.012)
	for i: int in 12:
		var d: Vector3 = dir(TAU * i / 12.0)
		var s: Vector3 = Vector3(-d.z, 0, d.x) * 0.05
		var up: Vector3 = Vector3.UP * 0.014
		k.quad(d * 11.0 + s + up, d * 14.2 + s + up, d * 14.2 - s + up, d * 11.0 - s + up, Art.c("brass_dark"))
		# Pigeonhole numbers have worn down to small marks.
		var m: Vector3 = dir(TAU * (i + 0.5) / 12.0) * 12.6 + up
		k.push(Transform3D(Basis(Vector3.UP, -TAU * (i + 0.5) / 12.0) * Basis(Vector3.RIGHT, -PI / 2.0), m))
		Etch.draw(k, ["fish", "bowl", "sail", "bell", "drum", "bird"][i % 6], 0.42, Art.c("brass_dark"))
		k.pop()
	# The porch outside the door, and its threshold.
	k.box(Vector3(0, -0.14, 18.6), Vector3(7.0, 0.28, 4.0), Art.c("wood"), Art.c("wood_light"))
	k.box(Vector3(0, 0.0, 16.75), Vector3(5.2, 0.05, 0.5), Art.c("brass"))
	return k


static func _flat_ring(k: MeshKit, r: float, w: float, col: Color, y: float) -> void:
	for i: int in 48:
		var a0: float = TAU * i / 48.0
		var a1: float = TAU * (i + 1) / 48.0
		var up: Vector3 = Vector3.UP * y
		k.quad(dir(a1) * (r - w) + up, dir(a1) * (r + w) + up, dir(a0) * (r + w) + up, dir(a0) * (r - w) + up, col)


static func _panel(k: MeshKit, a0: float, a1: float, y0: float, y1: float, col: Color, r0: float = R, r1: float = R) -> void:
	## One flat inward-facing piece of wall between two angles.
	k.quad(dir(a0) * r0 + Vector3.UP * y0, dir(a1) * r0 + Vector3.UP * y0, dir(a1) * r1 + Vector3.UP * y1, dir(a0) * r1 + Vector3.UP * y1, col)


static func walls() -> Array[MeshKit]:
	## [lit surfaces, glowing windows].
	var k: MeshKit = MeshKit.new(22)
	var g: MeshKit = MeshKit.new(23)
	g.jitter = 0.12
	var step: float = TAU / SIDES
	for i: int in SIDES:
		var a0: float = step * (i - 0.5)
		var a1: float = step * (i + 0.5)
		var north: bool = absf(angle_difference(step * i, 0.0)) < 1.02
		var door: bool = i == SIDES / 2
		if door:
			_doorway(k, a0, a1)
		else:
			_bay(k, g, a0, a1, 0.0, i, north)
		_bay(k, g, a0, a1, 4.6, i + 3, north)
		_bay(k, g, a0, a1, 9.2, i + 5, north)
		# The dome closes in eight-sided steps up to an open eye.
		var prof: Array = [Vector2(R, 13.8), Vector2(R - 0.6, 15.4), Vector2(R - 4.4, 18.6), Vector2(R - 9.6, 20.6), Vector2(4.4, 21.2)]
		for j: int in 4:
			var tone: Color = [Art.c("plum").darkened(0.35), Art.c("indigo"), Art.c("indigo").darkened(0.15), Art.c("indigo").darkened(0.3)][j]
			_panel(k, a0, a1, prof[j].y, prof[j + 1].y, tone if i % 2 == 0 else tone.lightened(0.05), prof[j].x, prof[j + 1].x)
			if north or absf(angle_difference(step * i, 0.0)) < 1.6:
				k.beam(dir(a0) * (prof[j].x - 0.1) + Vector3.UP * (prof[j].y - 0.1), dir(a0) * (prof[j + 1].x - 0.1) + Vector3.UP * (prof[j + 1].y - 0.12), 0.24, 0.3, Art.c("brass_dark"))
	return [k, g]


static func _on_wall(k: MeshKit, a0: float, a1: float, f0: float, f1: float, y0: float, y1: float, inset: float, col: Color) -> void:
	## A piece of one flat bay. f runs from 0 to 1 across it, inset is how far it stands out into the room.
	var mid: Vector3 = dir((a0 + a1) / 2.0) * -inset
	var l: Vector3 = dir(a0).lerp(dir(a1), f0) * R + mid
	var r: Vector3 = dir(a0).lerp(dir(a1), f1) * R + mid
	k.quad(l + Vector3.UP * y0, r + Vector3.UP * y0, r + Vector3.UP * y1, l + Vector3.UP * y1, col)


static func _bay(k: MeshKit, g: MeshKit, a0: float, a1: float, y: float, i: int, solid: bool) -> void:
	## A wall of pigeonholes with a pointed window in every third bay. Flat colour panels carry most of it.
	var wall: Color = Art.c("teal").lerp(Art.c("slate"), 0.35)
	var h: float = 4.6
	_on_wall(k, a0, a1, 0.0, 1.0, y, y + 0.5, 0.0, Art.c("wood_light"))
	_on_wall(k, a0, a1, 0.0, 1.0, y + 0.5, y + h - 0.35, 0.0, wall)
	_on_wall(k, a0, a1, 0.0, 1.0, y + h - 0.35, y + h, 0.0, Art.c("brass"))
	if i % 3 == 0:
		_on_wall(k, a0, a1, 0.2, 0.8, y + 0.85, y + 3.2, 0.03, Art.c("brass"))
		_on_wall(g, a0, a1, 0.25, 0.75, y + 1.0, y + 3.1, 0.06, Color("#7F97CF") if i % 2 == 0 else Color("#B7A6DC"))
		var mid: Vector3 = dir((a0 + a1) / 2.0) * -0.06
		var l: Vector3 = dir(a0).lerp(dir(a1), 0.25) * R + mid + Vector3.UP * (y + 3.1)
		var r: Vector3 = dir(a0).lerp(dir(a1), 0.75) * R + mid + Vector3.UP * (y + 3.1)
		g.tri(l, r, (l + r) / 2.0 + Vector3.UP * 0.95, Color("#CDBFEA"))
		for t: float in [0.41, 0.58]:
			_on_wall(k, a0, a1, t - 0.012, t + 0.012, y + 1.0, y + 3.5, 0.1, Art.c("wood_dark"))
		_on_wall(k, a0, a1, 0.25, 0.75, y + 2.0, y + 2.12, 0.1, Art.c("wood_dark"))
	else:
		for row: int in 4:
			for c: int in 5:
				var f: float = 0.07 + c * 0.174
				var y0: float = y + 0.7 + row * 0.87
				var kind: int = k.rng.randi() % 6
				_on_wall(k, a0, a1, f, f + 0.15, y0, y0 + 0.74, 0.03, wall.darkened(0.55))
				if kind > 1:
					var tone: Color = [Art.c("paper"), Art.c("cream"), Art.c("lilac"), Art.c("mist")][kind % 4].darkened(0.12)
					_on_wall(k, a0, a1, f + 0.015, f + 0.14 - 0.012 * kind, y0 + 0.05, y0 + 0.3 + 0.08 * kind, 0.06, tone)
	if solid:
		var p: Vector3 = dir(a0) * (R - 0.25)
		k.push(Transform3D(Basis(Vector3.UP, -a0), p))
		k.box(Vector3(0, y + h / 2.0, 0), Vector3(0.42, h, 0.42), Art.c("wood"))
		k.box(Vector3(0, y + h - 0.2, 0.05), Vector3(0.8, 0.3, 0.7), Art.c("brass_dark"))
		k.pop()
		if y > 0.0:
			# A gallery rail runs along the back of the upper floors.
			for yy: float in [0.1, 1.05]:
				k.beam(dir(a0) * (R - 1.7) + Vector3.UP * (y + yy), dir(a1) * (R - 1.7) + Vector3.UP * (y + yy), 0.1 if yy > 0.5 else 2.9, 0.1, Art.c("brass") if yy > 0.5 else Art.c("wood"))
			for t: float in [0.0, 0.33, 0.66]:
				var q: Vector3 = dir(lerpf(a0, a1, t)) * (R - 1.7) + Vector3.UP * y
				k.box(q + Vector3.UP * 0.55, Vector3(0.08, 1.0, 0.08), Art.c("brass_dark"))


static func _doorway(k: MeshKit, a0: float, a1: float) -> void:
	var w: float = a1 - a0
	_panel(k, a0, a0 + w * 0.08, 0.0, 4.6, Art.c("wood"))
	_panel(k, a1 - w * 0.08, a1, 0.0, 4.6, Art.c("wood"))
	_panel(k, a0, a1, 3.9, 4.6, Art.c("brass_dark"))


static func outside() -> MeshKit:
	## What the town sees: a round post office with a dome. Hidden while Iri is inside.
	var k: MeshKit = MeshKit.new(24)
	for i: int in SIDES:
		var a0: float = TAU * (i - 0.5) / SIDES
		var a1: float = TAU * (i + 0.5) / SIDES
		var r: float = R + 0.35
		var low: float = 3.9 if i == SIDES / 2 else 0.0
		k.quad(dir(a1) * r + Vector3.UP * low, dir(a0) * r + Vector3.UP * low, dir(a0) * r + Vector3.UP * 14.0, dir(a1) * r + Vector3.UP * 14.0, Art.c("plaster_b") if i % 2 else Art.c("plaster"))
		for f: float in [4.6, 9.2, 13.9]:
			k.beam(dir(a0) * (r + 0.1) + Vector3.UP * f, dir(a1) * (r + 0.1) + Vector3.UP * f, 0.5, 0.35, Art.c("brass_dark"))
		k.push(Transform3D(Basis(Vector3.UP, -a0), dir(a0) * r))
		k.box(Vector3(0, 7.0, 0), Vector3(0.6, 14.0, 0.6), Art.c("stone_dark"))
		k.pop()
		if i % 2 == 0:
			for f: float in [5.6, 10.2]:
				k.push(Transform3D(Basis(Vector3.UP, -TAU * i / SIDES), dir(TAU * i / SIDES) * (r + 0.02) + Vector3.UP * f))
				k.box(Vector3(0, 1.0, 0), Vector3(1.5, 2.2, 0.14), Art.c("lilac"))
				k.box(Vector3(0, 1.0, -0.05), Vector3(0.1, 2.2, 0.14), Art.c("wood_dark"))
				k.pop()
		var prof: Array = [Vector2(r + 0.7, 14.0), Vector2(r - 1.6, 17.2), Vector2(r - 7.0, 20.4), Vector2(4.6, 21.6)]
		for j: int in 3:
			var tone: Color = Art.c("roof_b") if i % 2 else Art.c("roof_b").lightened(0.07)
			k.quad(dir(a1) * prof[j].x + Vector3.UP * prof[j].y, dir(a0) * prof[j].x + Vector3.UP * prof[j].y, dir(a0) * prof[j + 1].x + Vector3.UP * prof[j + 1].y, dir(a1) * prof[j + 1].x + Vector3.UP * prof[j + 1].y, tone)
	k.ring(Vector3(0, 21.6, 0), Vector3.UP, 4.5, 0.35, Art.c("brass"), 24, 6)
	return k
