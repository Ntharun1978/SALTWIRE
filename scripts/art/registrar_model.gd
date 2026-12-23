class_name RegistrarModel
extends Node3D
## The Registrar of Lost Things: a three-storey sorting carousel built around somebody's desk.
## Storeys turn against each other, three telescopic arms carry stamp presses, and a porcelain face rides its own yoke.
## Local +Z is the front, towards the door of the hall.

const EMBLEMS: Array[String] = ["fish", "bowl", "sail"]
const FACE_Y: float = 6.7
const BONE: float = 4.6
const PRESS_H: float = 1.95

## Where each press should be, in local space, and how far it is turned to show its underside.
var heads: Array[Vector3] = []
var tilts: Array[float] = [0.0, 0.0, 0.0]
var rates: Array[float] = [5.0, 5.0, 5.0]
var limp: Array[bool] = [false, false, false]
var spin: float = 1.0
var lift: float = 0.0
## Local yaw the face turns to, and its nod.
var look_yaw: float = 0.0
var nod: float = 0.0
var smile: float = 1.0
var speak: float = 0.0
var cage: Node3D
var face: RegistrarFace
var neck: Node3D
var mirrors: RegistrarMirrors
var _rings: Array[Node3D] = []
var _press: Array[Node3D] = []
var _upper: Array[Node3D] = []
var _lower: Array[Node3D] = []
var _now: Array[Spring.Place] = []
var _tilt: Array[Spring] = [Spring.new(), Spring.new(), Spring.new()]
## Storeys full of paper take their time to get going, and to stop.
var _whirl: Array[Spring] = [Spring.new(), Spring.new(), Spring.new()]
var _elbow: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP]
var _rise: Spring = Spring.new()
var _turn: Spring = Spring.new()
var _bow: Spring = Spring.new()
## The whole tower rocks slowly after a blow, the way a mast does.
var _sway: Spring.Place = Spring.Place.new()
var _tremble: float = 0.0
var _mats: Array[ShaderMaterial] = []
var _time: float = 0.0
var _jolt: float = 0.0


func _ready() -> void:
	add_child(_plinth().node())
	cage = Node3D.new()
	add_child(cage)
	cage.add_child(_cage_mesh().node())
	cage.add_child(_cage_lamps().node(HallArt.glow(), false))
	for i: int in 3:
		var r: Node3D = Node3D.new()
		r.position.y = [4.35, 6.7, 8.75][i]
		r.add_child(_storey([3.05, 2.3, 2.75][i], [1.7, 2.0, 1.3][i], 20 - i * 3, i).node(null, false))
		cage.add_child(r)
		_rings.append(r)
	neck = Node3D.new()
	neck.position.y = FACE_Y
	cage.add_child(neck)
	face = RegistrarFace.new()
	neck.add_child(face)
	face.position = Vector3(0, 0, 4.0)
	mirrors = RegistrarMirrors.new()
	mirrors.position = Vector3(0, 0, 4.2)
	neck.add_child(mirrors)
	for i: int in 3:
		heads.append(rest(i))
		_now.append(Spring.Place.new(rest(i)))
		_upper.append(_limb(true))
		_lower.append(_limb(false))
		_press.append(_press_head(i))


static func rest(i: int) -> Vector3:
	## Folded like a mantis, the way the machine waits.
	return [Vector3(-4.9, 5.0, 1.6), Vector3(0, 10.6, 4.6), Vector3(4.9, 5.0, 1.6)][i]


static func shown(i: int) -> Vector3:
	## Held out below the face, so the emblem on its underside can be read from the door and stays clear of the HUD.
	return [Vector3(-4.4, 5.0, 5.8), Vector3(0, 4.5, 6.6), Vector3(4.4, 5.0, 5.8)][i]


static func shoulder(i: int) -> Vector3:
	return [Vector3(-2.5, 5.55, 1.5), Vector3(0, 9.7, 1.6), Vector3(2.5, 5.55, 1.5)][i]


func _plinth() -> MeshKit:
	var k: MeshKit = MeshKit.new(3)
	k.lathe([Vector2(4.1, 0.0), Vector2(4.05, 0.14), Vector2(3.75, 0.2), Vector2(3.7, 0.32), Vector2(0.0, 0.32)], 28, [Art.mat("brass_dark", Art.BRASS), Art.mat("brass", Art.BRASS), Art.c("wood_dark"), Art.c("wood")], false)
	for i: int in 28:
		var a: float = TAU * i / 28.0
		k.box(Vector3(cos(a) * 3.92, 0.2, sin(a) * 3.92), Vector3(0.16, 0.1, 0.16), Art.c("cream"))
	# The lead screw everything turns on.
	k.cyl(Vector3(0, 0.3, 0), Vector3(0, 13.6, 0), 0.34, 0.34, Art.mat("brass_dark", Art.BRASS), 10)
	for i: int in 44:
		var a: float = i * 0.9
		k.box(Vector3(cos(a) * 0.36, 0.5 + i * 0.29, sin(a) * 0.36), Vector3(0.22, 0.09, 0.22), Art.mat("brass", Art.BRASS))
	return k


func _cage_mesh() -> MeshKit:
	var k: MeshKit = MeshKit.new(5)
	# Ten turned posts stand around the desk. The two at the front are left out.
	for i: int in 12:
		var a: float = PI / 2.0 + TAU * (i + 0.5) / 12.0
		if absf(angle_difference(a, PI / 2.0)) < 0.4:
			continue
		var at: Vector3 = Vector3(cos(a) * 3.45, 0, sin(a) * 3.45)
		k.push(Transform3D(Basis.IDENTITY, at))
		k.lathe([Vector2(0.2, 0.34), Vector2(0.2, 0.55), Vector2(0.1, 0.7), Vector2(0.15, 1.5), Vector2(0.09, 2.4), Vector2(0.2, 2.75), Vector2(0.24, 3.1)], 7, [Art.mat("brass", Art.BRASS), Art.mat("brass_dark", Art.BRASS), Art.c("plum"), Art.c("plum"), Art.mat("brass", Art.BRASS), Art.mat("brass_dark", Art.BRASS)])
		k.pop()
	# The first floor: a heavy moulded ring with a fringe of address tags.
	k.lathe([Vector2(0.0, 3.0), Vector2(3.3, 3.0), Vector2(3.95, 3.15), Vector2(4.05, 3.42), Vector2(3.6, 3.55), Vector2(0.0, 3.6)], 30, [Art.c("wood_dark"), Art.c("wood"), Art.mat("brass", Art.BRASS), Art.c("wood"), Art.c("wood")], false)
	for i: int in 54:
		var a: float = TAU * i / 54.0
		var d: Vector3 = Vector3(cos(a), 0, sin(a))
		var s: Vector3 = Vector3(-d.z, 0, d.x) * 0.14
		var drop: float = 0.34 + 0.2 * absf(sin(i * 2.3))
		var tone: Color = [Art.c("paper"), Art.c("cream"), Art.c("lilac")][i % 3]
		var p: Vector3 = d * 3.98 + Vector3.UP * 3.16
		k.sheet(p - s, p - s + Vector3(0, -drop, 0), p + s + Vector3(0, -drop - 0.06, 0), p + s, tone)
	# The two upper floors and the shoulder brackets.
	k.lathe([Vector2(0.0, 5.25), Vector2(3.1, 5.25), Vector2(3.3, 5.42), Vector2(3.0, 5.62), Vector2(0.0, 5.66)], 26, [Art.c("wood_dark"), Art.mat("brass", Art.BRASS), Art.c("plum"), Art.c("wood")], false)
	k.lathe([Vector2(0.0, 7.75), Vector2(2.7, 7.8), Vector2(3.05, 7.95), Vector2(2.8, 8.1), Vector2(0.0, 8.1)], 26, [Art.c("wood_dark"), Art.mat("brass", Art.BRASS), Art.c("plum"), Art.c("wood")], false)
	for i: int in 3:
		var p: Vector3 = shoulder(i)
		k.beam(Vector3(p.x * 0.3, p.y - 0.1, p.z * 0.3), p, 0.5, 0.42, Art.mat("brass_dark", Art.BRASS))
		k.ball(p, Vector3.ONE * 0.52, Art.mat("brass", Art.BRASS), 12, 7)
	_canopy(k)
	return k


func _canopy(k: MeshKit) -> void:
	## Twelve sagging panels in two tones, a scalloped edge and a bell on top.
	for i: int in 12:
		var a0: float = TAU * i / 12.0
		var a1: float = TAU * (i + 1) / 12.0
		var am: float = (a0 + a1) / 2.0
		var tone: Color = Art.c("cream") if i % 2 == 0 else Art.c("plum")
		var prof: Array = [Vector2(4.35, 9.5), Vector2(3.0, 10.35), Vector2(1.6, 11.6), Vector2(0.5, 13.0)]
		for j: int in 3:
			var q0: Vector2 = prof[j]
			var q1: Vector2 = prof[j + 1]
			var b0: Vector3 = Vector3(cos(a0) * q0.x, q0.y, sin(a0) * q0.x)
			var b1: Vector3 = Vector3(cos(a1) * q0.x, q0.y, sin(a1) * q0.x)
			var t0: Vector3 = Vector3(cos(a0) * q1.x, q1.y, sin(a0) * q1.x)
			var t1: Vector3 = Vector3(cos(a1) * q1.x, q1.y, sin(a1) * q1.x)
			var bm: Vector3 = (b0 + b1) / 2.0 - Vector3.UP * 0.12
			var tm: Vector3 = (t0 + t1) / 2.0 - Vector3.UP * 0.1
			k.sheet(b0, t0, tm, bm, tone)
			k.sheet(bm, tm, t1, b1, tone.darkened(0.05))
		var e0: Vector3 = Vector3(cos(a0) * 4.35, 9.5, sin(a0) * 4.35)
		var e1: Vector3 = Vector3(cos(a1) * 4.35, 9.5, sin(a1) * 4.35)
		var low: Vector3 = Vector3(cos(am) * 4.45, 8.75, sin(am) * 4.45)
		var other: Color = Art.c("plum") if i % 2 == 0 else Art.c("cream")
		k.sheet(e0, e0.lerp(low, 0.75) + Vector3.DOWN * 0.1, low, e0.lerp(e1, 0.5), other)
		k.sheet(e0.lerp(e1, 0.5), low, e1.lerp(low, 0.75) + Vector3.DOWN * 0.1, e1, other.darkened(0.06))
		k.beam(Vector3(cos(a0) * 4.35, 9.52, sin(a0) * 4.35), Vector3(cos(a0) * 0.5, 13.02, sin(a0) * 0.5), 0.09, 0.09, Art.mat("brass", Art.BRASS))
	k.ring(Vector3(0, 9.5, 0), Vector3.UP, 4.38, 0.09, Art.mat("brass", Art.BRASS), 30, 5)
	k.push(Transform3D(Basis.IDENTITY, Vector3(0, 13.0, 0)))
	k.lathe([Vector2(0.75, 0.0), Vector2(0.62, 0.16), Vector2(0.45, 0.75), Vector2(0.25, 1.05), Vector2(0.1, 1.15), Vector2(0.0, 1.6)], 12, [Art.mat("brass", Art.BRASS), Art.mat("brass", Art.BRASS), Art.mat("brass_dark", Art.BRASS), Art.mat("brass", Art.BRASS)])
	k.pop()


func _cage_lamps() -> MeshKit:
	## Bulbs under each moulding. They run all the way round, like any fairground ride.
	var k: MeshKit = MeshKit.new(6)
	k.jitter = 0.0
	for row: Array in [[3.9, 3.0, 22], [3.25, 5.24, 18], [4.4, 9.36, 24]]:
		for i: int in row[2]:
			var a: float = TAU * i / float(row[2])
			k.ball(Vector3(cos(a) * row[0], row[1], sin(a) * row[0]), Vector3.ONE * 0.085, Art.c("hall_warm") if i % 2 == 0 else Art.c("lilac"), 6, 4)
	return k


func _storey(r: float, h: float, bays: int, seed_value: int) -> MeshKit:
	## A drum of pigeonholes. Most hold letters, some have a boat, a few are empty.
	var k: MeshKit = MeshKit.new(30 + seed_value)
	k.lathe([Vector2(r - 0.45, -h / 2.0), Vector2(r - 0.45, h / 2.0)], bays, [Art.c("wood_dark").darkened(0.35)], false)
	var rows: int = 2 if h < 1.9 else 3
	for i: int in bays:
		var a: float = TAU * i / bays
		var wide: float = TAU * r / bays
		k.push(Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
		k.box(Vector3(wide / 2.0, 0, r - 0.2), Vector3(0.09, h, 0.5), Art.c("wood_light"))
		for j: int in rows:
			var y: float = -h / 2.0 + (j + 0.5) * h / rows
			k.box(Vector3(0, y - h / rows / 2.0 + 0.04, r - 0.2), Vector3(wide, 0.08, 0.52), Art.c("wood"))
			var kind: int = k.rng.randi() % 7
			if kind < 5:
				for s: int in 1 + kind % 3:
					var tone: Color = [Art.c("paper"), Art.c("cream"), Art.c("lilac"), Art.c("mist")][k.rng.randi() % 4]
					k.push(Transform3D(Basis(Vector3.BACK, k.rng.randf_range(-0.22, 0.22)), Vector3(-wide * 0.25 + s * wide * 0.22, y, r - 0.16 + s * 0.05)))
					k.box(Vector3.ZERO, Vector3(wide * 0.42, h / rows * 0.62, 0.035), tone)
					k.pop()
			elif kind == 5:
				k.push(Transform3D(Basis(Vector3.UP, 1.2).scaled(Vector3.ONE * 0.8), Vector3(0, y - 0.1, r - 0.1)))
				HallArt.boat(k, Art.c("paper"))
				k.pop()
		k.pop()
	for y: float in [-h / 2.0, h / 2.0]:
		k.ring(Vector3(0, y, 0), Vector3.UP, r + 0.02, 0.07, Art.mat("brass", Art.BRASS), bays, 5)
	return k


# Arms

func _limb(upper: bool) -> Node3D:
	## A press arm along +Y: a wooden casing, two brass rods and a piston collar.
	var k: MeshKit = MeshKit.new(40)
	var w: float = 0.46 if upper else 0.34
	k.box(Vector3(0, BONE * 0.42, 0), Vector3(w, BONE * 0.72, w * 1.25), Art.c("plum") if upper else Art.c("wood"), null, 0.72)
	for x: float in [-1.0, 1.0]:
		k.cyl(Vector3(x * w * 0.72, 0.1, 0), Vector3(x * w * 0.6, BONE, 0), 0.085, 0.07, Art.mat("brass", Art.BRASS), 6)
	for y: float in [0.12, 0.45, 0.8]:
		k.box(Vector3(0, BONE * y, 0), Vector3(w * 1.9, 0.15, w * 1.5), Art.mat("brass_dark", Art.BRASS))
	k.ball(Vector3(0, BONE, 0), Vector3.ONE * (0.42 if upper else 0.34), Art.mat("brass", Art.BRASS), 10, 6)
	var n: Node3D = k.node(null, upper)
	cage.add_child(n)
	return n


func _press_head(i: int) -> Node3D:
	## Handle, spring, drum and a cream plate with the emblem cut in ink.
	var n: Node3D = Node3D.new()
	cage.add_child(n)
	var k: MeshKit = MeshKit.new(44)
	k.cyl(Vector3.ZERO, Vector3(0, -0.7, 0), 0.2, 0.24, Art.mat("brass_dark", Art.BRASS), 8)
	for j: int in 4:
		k.ring(Vector3(0, -0.2 - j * 0.15, 0), Vector3.UP, 0.34, 0.055, Art.c("steel"), 12, 4)
	k.lathe([Vector2(0.0, -PRESS_H + 0.12), Vector2(1.34, -PRESS_H + 0.12), Vector2(1.44, -PRESS_H + 0.3), Vector2(1.3, -PRESS_H + 0.45), Vector2(1.12, -1.0), Vector2(0.7, -0.74), Vector2(0.0, -0.7)], 20, [Art.mat("brass_dark", Art.BRASS), Art.mat("brass", Art.BRASS), Art.mat("brass", Art.BRASS), Art.c("plum"), Art.c("plum"), Art.mat("brass", Art.BRASS)])
	k.ring(Vector3(0, -1.22, 0), Vector3.UP, 1.24, 0.07, Art.mat("brass", Art.BRASS), 20, 5)
	n.add_child(_own(k))
	var plate: MeshKit = MeshKit.new(45)
	plate.jitter = 0.0
	plate.push(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -PRESS_H + 0.06, 0)))
	plate.cyl(Vector3(0, 0, -0.06), Vector3(0, 0, 0.05), 1.3, 1.3, Art.c("cream"), 24)
	Etch.draw(plate, EMBLEMS[i], 0.98, Art.c("ink"))
	plate.pop()
	plate.push(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -PRESS_H - 0.0, 0)))
	Etch.draw(plate, EMBLEMS[i], 0.98, Art.c("ink"))
	plate.pop()
	n.add_child(_own(plate, false))
	return n


func _own(k: MeshKit, shadows: bool = true) -> MeshInstance3D:
	var m: ShaderMaterial = Art.own("solid")
	_mats.append(m)
	return k.node(m, shadows)


func press_point(i: int) -> Vector3:
	return _press[i].global_position


func flash(i: int, v: float) -> void:
	## Whitens one press, as a warning or as an answer to a hit.
	for j: int in 2:
		_mats[i * 2 + j].set_shader_parameter("flash", v)


func jolt(strength: float) -> void:
	if strength > _jolt + 0.2:
		_sway.v += Vector3(0.24 * signf(sin(_time * 5.0)), 0.0, -0.4) * strength
	_jolt = maxf(_jolt, strength)


func hide_arm(i: int) -> void:
	for n: Node3D in [_upper[i], _lower[i], _press[i]]:
		n.visible = false


func show_arms() -> void:
	for i: int in 3:
		for n: Node3D in [_upper[i], _lower[i], _press[i]]:
			n.visible = true
		limp[i] = false


func pose(delta: float) -> void:
	_time += delta
	_jolt = move_toward(_jolt, 0.0, delta * 1.6)
	_tremble = lerpf(_tremble, _jolt, 1.0 - exp(-14.0 * delta)) if not Settings.get_value("reduced_motion") else 0.0
	cage.position.y = _rise.to(lift, 3.6, delta)
	var rock: Vector3 = _sway.to(Vector3.ZERO, 6.0, delta, 0.16)
	cage.rotation = Vector3(sin(_time * 39.0) * 0.010 * _tremble + rock.z, 0, sin(_time * 33.0) * 0.012 * _tremble + rock.x)
	for i: int in 3:
		_rings[i].rotation.y += delta * _whirl[i].to(spin, 2.4 - i * 0.4, delta) * [0.28, -0.42, 0.2][i]
		_rings[i].position.y = [4.35, 6.7, 8.75][i] + sin(_time * 1.7 + i) * 0.03 * minf(absf(_whirl[i].x), 1.5)
	neck.rotation.y = _turn.turn(clampf(look_yaw, -1.25, 1.25), 6.4, delta)
	# The porcelain is heavy at the top: it leans into its own turns and hangs back in a jolt.
	face.rotation = Vector3(_bow.to(nod + 0.12, 13.0, delta, 0.55) - rock.z * 1.5, 0, sin(_time * 0.7) * 0.06 - clampf(_turn.v * 0.16, -0.2, 0.2) - rock.x * 1.5 + _tremble * sin(_time * 27.0) * 0.05)
	face.pose(smile, speak, delta)
	for i: int in 3:
		_pose_arm(i, delta)


func _pose_arm(i: int, delta: float) -> void:
	var goal: Vector3 = heads[i] - cage.position
	if limp[i]:
		goal = Vector3(shoulder(i).x * 1.5, shoulder(i).y - 3.0 + sin(_time * 1.4 + i) * 0.12, shoulder(i).z + 1.7)
	elif rates[i] < 9.0:
		goal += Vector3(sin(_time * 1.1 + i * 2.0) * 0.12, sin(_time * 1.6 + i) * 0.14, 0)
	# Slow moves swing a little past their end. A strike goes straight down.
	_now[i].to(goal, minf(rates[i], 5.0) * 1.3 if limp[i] else rates[i] * 2.0, delta, 0.35 if limp[i] else (0.75 if rates[i] < 9.0 else 1.0))
	var tip: float = _tilt[i].to(0.25 if limp[i] else tilts[i], 10.0 if limp[i] else maxf(rates[i], 7.0) * 2.0, delta, 0.8)
	var from: Vector3 = shoulder(i)
	var to: Vector3 = _now[i].x
	var reach: Vector3 = to - from
	var d: float = maxf(reach.length(), 0.6)
	var bone: float = maxf(BONE, d * 0.53)
	var dir: Vector3 = reach.normalized()
	var bend: Vector3 = Vector3(signf(from.x) * 0.45, 1.0, -0.1)
	bend = (bend - dir * bend.dot(dir)).normalized()
	# The elbow rolls round to its best side. It never flips over.
	var held: Vector3 = (_elbow[i] - dir * _elbow[i].dot(dir)).normalized()
	bend = held.rotated(dir, held.signed_angle_to(bend, dir) * (1.0 - exp(-6.0 * delta)))
	_elbow[i] = bend
	var half: float = minf(d / 2.0, bone)
	var elbow: Vector3 = from + dir * half + bend * sqrt(maxf(bone * bone - half * half, 0.0))
	_aim(_upper[i], from, elbow)
	_aim(_lower[i], elbow, to)
	var turn: Basis = Basis(Vector3.UP, atan2(to.x, maxf(to.z, 0.5)) * 0.3 * tip) * Basis(Vector3.RIGHT, -PI / 2.0 * tip)
	if limp[i]:
		# A press that hangs loose swings on its hinge.
		turn = Basis.from_euler(Vector3(clampf(_now[i].v.z * 0.06, -0.4, 0.4), 0, clampf(-_now[i].v.x * 0.06, -0.4, 0.4))) * turn
	_press[i].transform = Transform3D(turn, to)


func _aim(n: Node3D, from: Vector3, to: Vector3) -> void:
	var y: Vector3 = to - from
	var up: Vector3 = y.normalized()
	var side: Vector3 = up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	n.transform = Transform3D(Basis(side, up, side.cross(up)).scaled_local(Vector3(1, y.length() / BONE, 1)), from)
