class_name IriHair
extends RefCounted
## Dark curls tied high: a smooth swept cap, a burst of ringlets at the crown and loose curls at the face.

var kit: SkinKit
var rig: HumanRig
var head: HumanHead
var dark: Color = Art.c("hair")
var tip: Color = Art.c("hair_tip")
var middle: Vector3
var size: Vector3 = Vector3(0.1045, 0.128, 0.1175)
var knot: Vector3


func _init(k: SkinKit, r: HumanRig, h: HumanHead) -> void:
	kit = k
	rig = r
	head = h
	middle = h.base + Vector3(0, 0.146, 0.008)
	knot = Vector3(0, 0.88, 0.47).normalized()


func build() -> void:
	kit.gloss = 0.42
	kit.bone = HumanRig.HEAD
	_cap()
	_tie()
	_burst()
	_loose()
	kit.gloss = 0.0


func _edge(a: float) -> Vector3:
	## The hairline as a direction from the middle of the head. Angle 0 is straight ahead.
	var turn: float = absf(wrapf(a, -PI, PI))
	var up: float = 0.0
	var line: Array = [[0.0, 0.43], [0.45, 0.45], [0.80, 0.36], [1.05, 0.12], [1.22, -0.20], [1.38, -0.30], [1.55, -0.02], [1.80, -0.10], [2.2, -0.46], [2.7, -0.62], [3.15, -0.66]]
	for i: int in line.size() - 1:
		if turn >= line[i][0]:
			up = lerpf(line[i][1], line[i + 1][1], smoothstep(line[i][0], line[i + 1][0], turn))
	return Vector3(sin(a), tan(up), -cos(a)).normalized()


func _on(dir: Vector3, lift: float = 0.0) -> Vector3:
	var r: float = 1.0 / sqrt(pow(dir.x / size.x, 2.0) + pow(dir.y / size.y, 2.0) + pow(dir.z / size.z, 2.0))
	return middle + dir * (r + lift)


func _cap() -> void:
	# Locks run from the hairline to the tie. Ridges between them catch the light.
	var seg: int = 32
	var rows: Array = []
	var cols: Array = []
	var steps: int = 5
	for i: int in steps + 1:
		var t: float = float(i) / steps
		var row: PackedVector3Array = []
		var shade: PackedColorArray = []
		for j: int in seg:
			var a: float = PI - TAU * j / seg
			var from: Vector3 = _edge(a)
			var dir: Vector3 = from.slerp(knot, t * 0.93)
			var ridge: float = sin(a * 8.0 + t * 1.2)
			var puff: float = 0.0
			if i == 0:
				puff = -0.012
			elif i == 1:
				puff = 0.001
			else:
				puff = 0.006 * sin(PI * t)
			row.append(_on(dir, puff + ridge * 0.0030 * sin(PI * minf(t * 1.2, 1.0))))
			shade.append(dark.lerp(tip, 0.25 + 0.35 * ridge * 0.5 + 0.25 * sin(PI * t)))
		rows.append(row)
		cols.append(shade)
	kit.loft(rows, cols)


func _tie() -> void:
	# A cream ribbon around the base of the curls.
	kit.gloss = 0.05
	var at: Vector3 = _on(knot, -0.004)
	var turn: Basis = Basis(Quaternion(Vector3.UP, knot))
	var c: Color = Art.c("teal_light")
	kit.lathe(at, turn, PackedVector2Array([Vector2(0.034, -0.006), Vector2(0.043, 0.002), Vector2(0.044, 0.013), Vector2(0.036, 0.020)]), 12, [c])
	for s: float in [-1.0, 1.0]:
		var p: Vector3 = at + turn * Vector3(s * 0.020, 0.006, 0.040)
		kit.bone = HumanRig.BUN
		kit.tube(PackedVector3Array([p, p + Vector3(s * 0.020, -0.020, 0.028), p + Vector3(s * 0.026, -0.065, 0.040), p + Vector3(s * 0.040, -0.115, 0.036)]), [0.008, 0.013, 0.014, 0.010], 6, [c], true, true, 0.22, Vector3(1, 0, 0.4))
		kit.bone = HumanRig.HEAD
	kit.gloss = 0.42


func lock(from: Vector3, dir: Vector3, bend: Vector3, length: float, thick: float, curl: float, seg: int = 6, droop: float = 0.0) -> void:
	## One curl. It leaves along `dir` and rolls up around `bend`, tighter towards its end.
	var pts: PackedVector3Array = []
	var radii: Array = []
	var cols: Array = []
	var n: int = 8
	var at: Vector3 = from
	var d: Vector3 = dir.normalized()
	var axis: Vector3 = (bend - d * bend.dot(d)).normalized()
	for i: int in n:
		var t: float = float(i) / (n - 1)
		pts.append(at)
		radii.append(thick * lerpf(0.8, 1.0, smoothstep(0.0, 0.35, t)) * lerpf(1.0, 0.32, smoothstep(0.45, 1.0, t)))
		cols.append(dark.lerp(tip, 0.05 + t * 0.95))
		d = d.rotated(axis, curl * (0.4 + 1.2 * t) / (n - 1))
		d = (d + Vector3.DOWN * droop / n).normalized()
		at += d * length / (n - 1) * lerpf(1.15, 0.75, t)
	kit.tube(pts, radii, seg, cols, false, true)


func _burst() -> void:
	kit.bone = HumanRig.BUN
	var core: Vector3 = _on(knot, 0.046)
	var turn: Basis = Basis(Quaternion(Vector3.UP, knot))
	kit.ball(core, Vector3(0.062, 0.056, 0.062), dark, 9, 5)
	var count: int = 20
	for i: int in count:
		var h: float = 1.0 - (i + 0.5) / count * 1.45
		var a: float = i * 2.39996
		var r: float = sqrt(maxf(1.0 - h * h, 0.0))
		var d: Vector3 = turn * Vector3(cos(a) * r, h, sin(a) * r)
		# Every curl rolls over sideways, alternately left and right, and the low ones hang.
		var bend: Vector3 = d.cross(turn * Vector3(cos(a * 1.7), 0.6, sin(a * 1.7))) * (1.0 if i % 2 == 0 else -1.0)
		lock(core + d * 0.040, d, bend, 0.118 + 0.020 * sin(i * 1.7), 0.0205, 4.7, 5, 0.25)


func _loose() -> void:
	# A side-swept fringe, a curl in front of each ear and short curls on the nape.
	kit.bone = HumanRig.LOCKS
	var top: Vector3 = _on(Vector3(-0.12, 0.66, -0.74).normalized(), 0.004)
	lock(top, Vector3(0.70, 0.30, -0.65), Vector3(-0.55, -0.35, -0.75), 0.150, 0.0165, 2.9, 6, 0.9)
	lock(top + Vector3(0.018, 0.010, 0.010), Vector3(0.90, 0.35, -0.35), Vector3(-0.35, -0.2, -0.9), 0.172, 0.0170, 2.7, 6, 0.8)
	lock(top + Vector3(-0.010, 0.0, 0.0), Vector3(-0.70, 0.25, -0.65), Vector3(0.45, 0.25, 0.85), 0.115, 0.0145, 3.2, 6, 0.9)
	for s: float in [-1.0, 1.0]:
		var temple: Vector3 = _on(Vector3(s * 0.88, 0.30, -0.42).normalized(), 0.001)
		lock(temple, Vector3(s * 0.10, -0.95, -0.10), Vector3(1.0, 0.0, -s * 0.35), 0.175, 0.0125, 2.7, 5, 0.6)
		lock(temple + Vector3(0, -0.010, 0.016), Vector3(s * 0.16, -0.95, 0.10), Vector3(0.9, 0.0, s * 0.4), 0.120, 0.0110, 3.4, 5, 0.6)
		var nape: Vector3 = _on(Vector3(s * 0.45, -0.52, 0.72).normalized(), -0.004)
		lock(nape, Vector3(s * 0.35, -0.7, 0.45), Vector3(1.0, 0, -s * 0.5), 0.085, 0.0115, 3.4, 5)
	kit.bone = HumanRig.HEAD
