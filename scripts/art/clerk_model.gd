class_name ClerkModel
extends Node3D
## The Root Clerk: a walking banyan with four filing drawers for knees and a canopy of paper leaves.
## The legs are solved from foot positions, so the feet stay planted while the body moves.

const HIP_H: float = 5.4

var feet: Array[Vector3] = []
var drawers: Array[Node3D] = []
var trunk: Node3D
var crown: Node3D
var clasp: MeshInstance3D
var _upper: Array[Node3D] = []
var _lower: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _mats: Array[ShaderMaterial] = []
var _time: float = 0.0
var _kneel: Spring = Spring.new()
## Where each foot is in the world. It stays there until it is moved.
var _at: Array[Spring.Place] = []
var _lift_from: PackedVector3Array = []
var _step: PackedFloat32Array = []
var _bent: Spring.Place = Spring.Place.new(Vector3(0, HIP_H, 0))
var _wave: Spring.Place = Spring.Place.new()
var _look: Spring = Spring.new()
var _pull: Array[Spring] = [Spring.new(), Spring.new(), Spring.new(), Spring.new()]
var _swing: Array[Spring] = [Spring.new(), Spring.new()]
var _shake: float = 0.0
var _tremble: float = 0.0


func _part(k: MeshKit, parent: Node3D) -> MeshInstance3D:
	var m: ShaderMaterial = Art.own("solid")
	var n: MeshInstance3D = k.node(m)
	_mats.append(m)
	parent.add_child(n)
	return n


func _ready() -> void:
	trunk = Node3D.new()
	trunk.position.y = HIP_H
	add_child(trunk)
	_part(_trunk_mesh(), trunk)
	crown = Node3D.new()
	crown.position = Vector3(0, 3.6, 0)
	trunk.add_child(crown)
	_part(_crown_mesh(), crown)
	var c: MeshKit = MeshKit.new(3)
	c.ring(Vector3.ZERO, Vector3.BACK, 0.62, 0.2, Art.c("brass"), 18, 7)
	c.box(Vector3(0, -0.5, 0), Vector3(0.62, 0.72, 0.34), Art.c("brass_dark"))
	c.cyl(Vector3(0, -0.42, -0.2), Vector3(0, -0.42, -0.3), 0.13, 0.11, Art.c("ink"), 9)
	clasp = _part(c, trunk)
	clasp.position = Vector3(0, -0.5, -1.45)
	for i: int in 4:
		feet.append(rest_foot(i))
		_at.append(Spring.Place.new(rest_foot(i)))
		_lift_from.append(Vector3.ZERO)
		_step.append(-1.0)
		_upper.append(_limb(2.95, 0.62, 0.44, i))
		_lower.append(_limb(3.1, 0.42, 0.62, i + 7))
		_knees.append(_drawer(i))
	for s: float in [-1.0, 1.0]:
		_hands.append(_arm(s))


static func rest_foot(i: int) -> Vector3:
	var a: float = PI / 4.0 + i * PI / 2.0
	return Vector3(cos(a) * 3.7, 0, sin(a) * 3.7)


func _limb(length: float, r0: float, r1: float, seed_value: int) -> Node3D:
	## A bundle of twisted roots along +Y.
	var n: Node3D = Node3D.new()
	add_child(n)
	var k: MeshKit = MeshKit.new(seed_value)
	for i: int in 4:
		var a: float = TAU * i / 4.0
		var pts: PackedVector3Array = []
		var radii: Array = []
		for j: int in 7:
			var t: float = j / 6.0
			var r: float = lerpf(r0, r1, t) * 0.55
			pts.append(Vector3(cos(a + t * 2.4) * r, t * length, sin(a + t * 2.4) * r))
			radii.append(lerpf(r0, r1, t) * (0.62 if i % 2 == 0 else 0.5))
		k.tube(pts, radii, 7, [Art.c("bark") if i % 2 == 0 else Art.c("bark_light")])
	_part(k, n)
	return n


func _drawer(i: int) -> Node3D:
	## A wooden filing drawer in the knee. It slides out and shows its cut-out.
	var knee: Node3D = Node3D.new()
	add_child(knee)
	var k: MeshKit = MeshKit.new(i + 30)
	k.box(Vector3.ZERO, Vector3(1.35, 1.0, 1.25), Art.c("wood"))
	for y: float in [-0.52, 0.52]:
		k.box(Vector3(0, y, 0), Vector3(1.5, 0.1, 1.4), Art.c("wood_dark"))
	_part(k, knee)
	var box: Node3D = Node3D.new()
	knee.add_child(box)
	var d: MeshKit = MeshKit.new(i + 40)
	d.box(Vector3(0, 0, -0.62), Vector3(1.15, 0.78, 0.1), Art.c("wood_light"))
	d.box(Vector3(0, -0.34, -0.1), Vector3(1.0, 0.06, 1.0), Art.c("wood_dark"))
	for j: int in 6:
		d.box(Vector3(0.02 * (j % 3), 0.0, -0.42 + j * 0.14), Vector3(0.9, 0.55 + 0.06 * (j % 2), 0.03), Art.c("paper"))
	d.ring(Vector3(0, -0.2, -0.7), Vector3.UP, 0.12, 0.035, Art.c("brass"), 10, 4)
	_part(d, box)
	drawers.append(box)
	return knee


func _trunk_mesh() -> MeshKit:
	var k: MeshKit = MeshKit.new(12)
	k.lathe([Vector2(1.1, -1.5), Vector2(1.75, -0.8), Vector2(1.55, 0.3), Vector2(1.1, 1.6), Vector2(1.25, 2.9), Vector2(1.9, 3.7)], 11, [Art.c("bark"), Art.c("bark"), Art.c("bark_light"), Art.c("bark"), Art.c("bark"), Art.c("bark")])
	for i: int in 13:
		var a: float = TAU * i / 13.0 + 0.2
		var r: float = 1.45 + 0.25 * sin(i * 2.3)
		var pts: PackedVector3Array = []
		for j: int in 7:
			var t: float = j / 6.0
			pts.append(Vector3(cos(a + t * 0.7) * (r + 0.55 * absf(t - 0.5)), 3.9 - t * (4.6 + 0.8 * sin(i * 1.7)), sin(a + t * 0.7) * (r + 0.55 * absf(t - 0.5))))
		k.tube(pts, [0.2, 0.15, 0.17, 0.12, 0.13, 0.08, 0.03], 6, [Art.c("bark_light") if i % 3 == 0 else Art.c("bark")])
	# A face made of a ledger slot, two round reading lenses and a beard of tags.
	k.box(Vector3(0, 1.75, -1.18), Vector3(1.5, 0.2, 0.3), Art.c("wood_dark"))
	for s: float in [-1.0, 1.0]:
		k.ring(Vector3(0.48 * s, 2.35, -1.28), Vector3.BACK, 0.34, 0.07, Art.c("brass"), 16, 5)
		k.ball(Vector3(0.48 * s, 2.35, -1.2), Vector3(0.27, 0.27, 0.1), Art.c("glow"), 10, 5)
		k.box(Vector3(0.48 * s, 2.82, -1.25), Vector3(0.75, 0.13, 0.22), Art.c("bark"))
	for i: int in 9:
		var x: float = (i - 4) * 0.17
		k.box(Vector3(x, 1.3 - 0.16 * absf(sin(i * 2.0)), -1.36 + absf(x) * 0.2), Vector3(0.13, 0.42, 0.03), Art.c("paper") if i % 3 else Art.c("cream"))
	return k


func _crown_mesh() -> MeshKit:
	## Branches carrying layered clumps of paper leaves.
	var k: MeshKit = MeshKit.new(17)
	for i: int in 9:
		var a: float = TAU * i / 9.0
		var len_out: float = 2.6 + 0.7 * sin(i * 1.9)
		var tip: Vector3 = Vector3(cos(a) * len_out, 1.1 + 0.6 * cos(i * 2.7), sin(a) * len_out)
		k.tube(PackedVector3Array([Vector3.ZERO, Vector3(tip.x * 0.4, 0.75, tip.z * 0.4), tip]), [0.42, 0.28, 0.1], 6, [Art.c("bark")])
		_leaves(k, tip, 1.25, 34)
	_leaves(k, Vector3(0, 2.0, 0), 1.8, 60)
	return k


func _leaves(k: MeshKit, at: Vector3, r: float, count: int) -> void:
	for i: int in count:
		var d: Vector3 = Vector3(k.rng.randf_range(-1, 1), k.rng.randf_range(-0.55, 0.8), k.rng.randf_range(-1, 1)).normalized()
		var p: Vector3 = at + d * r * k.rng.randf_range(0.7, 1.05) * Vector3(1.15, 0.75, 1.15)
		var side: Vector3 = d.cross(Vector3.UP).normalized() * 0.2
		var down: Vector3 = (Vector3.DOWN * 0.45 + d * 0.3)
		var tone: Color = [Art.c("paper"), Art.c("cream"), Art.c("leaf_light"), Art.c("leaf")][k.rng.randi() % 4]
		k.sheet(p - side, p + side, p + side * 0.7 + down, p - side * 0.7 + down, tone)


func _arm(s: float) -> Node3D:
	var n: Node3D = Node3D.new()
	n.position = Vector3(1.35 * s, 1.5, -0.3)
	trunk.add_child(n)
	var k: MeshKit = MeshKit.new(50)
	k.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.9 * s, -0.5, -0.4), Vector3(1.0 * s, -1.7, -1.1), Vector3(0.6 * s, -2.1, -1.9)]), [0.3, 0.24, 0.17, 0.13], 7, [Art.c("bark_light")])
	for i: int in 4:
		k.tube(PackedVector3Array([Vector3(0.6 * s, -2.1, -1.9), Vector3((0.4 + i * 0.13) * s, -2.25, -2.25), Vector3((0.38 + i * 0.13) * s, -2.6, -2.3)]), [0.07, 0.055, 0.02], 5, [Art.c("bark")])
	if s > 0.0:
		k.cyl(Vector3(0.55, -2.3, -2.1), Vector3(0.55, -2.95, -2.1), 0.09, 0.09, Art.c("wood"), 7)
		k.box(Vector3(0.55, -3.1, -2.1), Vector3(0.55, 0.3, 0.42), Art.c("brass"))
	_part(k, n)
	return n


func knee_point(i: int) -> Vector3:
	return _knees[i].global_position


func flash(v: float) -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("flash", v)


func rustle() -> void:
	_shake = 1.0


func plant() -> void:
	## All four feet at rest, at once.
	for i: int in 4:
		_at[i].snap(global_transform * rest_foot(i))
		_step[i] = -1.0
	_bent.snap(Vector3(0, HIP_H - _kneel.x * 3.3, 0))


func stand(i: int, goal: Vector3, delta: float) -> void:
	## Leaves the foot where it is. Only when it should stand somewhere else is it picked up and set down there.
	if _step[i] < 0.0:
		if _at[i].x.distance_to(goal) < 0.3:
			_at[i].v = Vector3.ZERO
			return
		_step[i] = 0.0
		_lift_from[i] = _at[i].x
	carry(i, goal, minf(_step[i] + delta / 0.7, 1.0))
	if _step[i] >= 1.0:
		_step[i] = -1.0


func carry(i: int, goal: Vector3, part: float) -> void:
	## One step of a very heavy leg: torn loose, swung over, and dropped.
	if part <= 0.0 or (_step[i] < 0.0 and part >= 1.0):
		return
	if _step[i] < 0.0:
		_lift_from[i] = _at[i].x
	_step[i] = part
	var from: Vector3 = _lift_from[i]
	var high: float = sin(PI * pow(part, 0.75)) * (0.4 + minf(from.distance_to(goal) * 0.4, 0.9))
	var on: Vector3 = from.lerp(goal, smoothstep(0.08, 0.86, part))
	on.y = lerpf(from.y, goal.y, smoothstep(0.3, 1.0, part)) + high
	_at[i].snap(on)


func raise(i: int, goal: Vector3, delta: float) -> void:
	_step[i] = -1.0
	_at[i].to(goal, 8.0, delta)


func strike(i: int, goal: Vector3, delta: float) -> void:
	_step[i] = -1.0
	var was: float = _at[i].x.y - goal.y
	_at[i].to(goal, 48.0, delta)
	if was > 0.25 and _at[i].x.y - goal.y <= 0.25:
		# The whole tree feels it.
		_bent.v += Vector3(0, -3.2, 0) + (_at[i].x - global_position) * Vector3(0.25, 0, 0.25)
		_shake = 1.0


func face(yaw: float, turning: bool, delta: float) -> void:
	trunk.rotation.y = _look.turn(yaw if turning else _look.x + _look.v * 0.12, 4.0, delta)


func foot_points() -> PackedVector3Array:
	var out: PackedVector3Array = []
	for p: Spring.Place in _at:
		out.append(p.x)
	return out


func pose(kneel: float, open_drawer: int, exposed: bool, delta: float) -> void:
	## The feet stand in the world. Everything else follows from them.
	_time += delta
	if _at[0].x.distance_to(global_position) > 16.0:
		plant()
	var calm: float = 0.35 if Settings.get_value("reduced_motion") else 1.0
	var down: float = _kneel.to(kneel, 9.0, delta, 0.8)
	_shake = move_toward(_shake, 0.0, delta * 0.8)
	_tremble = lerpf(_tremble, _shake * calm, 1.0 - exp(-9.0 * delta))
	var back: Transform3D = global_transform.affine_inverse()
	var mid: Vector3 = Vector3.ZERO
	var load: float = 0.0
	for i: int in 4:
		feet[i] = back * _at[i].x
		# A foot in the air carries nothing, so the trunk leans over the other three.
		var bears: float = 1.0 - 0.7 * clampf(feet[i].y, 0.0, 1.0)
		mid += Vector3(feet[i].x, minf(feet[i].y, 1.0) * 0.75, feet[i].z) * bears
		load += bears
	mid /= load
	var hip: Vector3 = Vector3(mid.x * 0.7, HIP_H - down * 3.3 + sin(_time * 1.1) * 0.08 + mid.y * 0.3, mid.z * 0.7)
	trunk.position = _bent.to(hip, 7.5, delta, 0.75)
	trunk.rotation.x = -down * 0.22 + sin(_time * 0.8) * 0.02 + _bent.v.z * 0.03
	trunk.rotation.z = sin(_time * 0.63) * 0.03 - _bent.v.x * 0.03 + _tremble * sin(_time * 34.0) * 0.03
	# The crown is a sail of paper on a long stick. It hangs back, comes over, and rustles out.
	var drag: Vector3 = _wave.to(Vector3(_bent.v.z * 0.07, _look.v * 0.10, -_bent.v.x * 0.07) + Vector3(absf(_bent.v.y) * 0.02, 0, 0), 4.6, delta, 0.22)
	crown.rotation = Vector3(sin(_time * 0.9) * 0.03 + clampf(drag.x, -0.2, 0.2), clampf(-drag.y, -0.25, 0.25), cos(_time * 0.7) * 0.03 + clampf(drag.z, -0.2, 0.2) + _tremble * sin(_time * 41.0) * 0.07)
	crown.scale.y = 1.0 + clampf(-_bent.v.y * 0.03, -0.10, 0.10)
	for i: int in 2:
		_swing[i].to(-down * 0.35 - _bent.v.z * 0.10 + _bent.v.y * 0.05, 5.0 + i * 0.6, delta, 0.25)
		_hands[i].rotation = Vector3(sin(_time * 1.3 + i) * 0.1 + clampf(_swing[i].x, -0.9, 0.7), clampf(-_look.v * 0.2, -0.3, 0.3), 0.0)
	for i: int in 4:
		_solve_leg(i)
		drawers[i].position.z = _pull[i].to(-0.75 if i == open_drawer else 0.0, 17.0, delta, 0.7)
	clasp.scale = Vector3.ONE * (1.25 if exposed else 1.0)
	(clasp.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("flash", 0.45 + 0.35 * sin(_time * 9.0) if exposed else 0.0)


func _solve_leg(i: int) -> void:
	## Two bones from hip to foot. The knee bends outwards and up.
	var a: float = PI / 4.0 + i * PI / 2.0
	var out: Vector3 = Vector3(cos(a), 0, sin(a))
	var hip: Vector3 = trunk.position + Vector3.DOWN * 0.7 + out * 1.0
	var foot: Vector3 = feet[i]
	var to: Vector3 = foot - hip
	var l1: float = 2.95
	var l2: float = 3.1
	var d: float = clampf(to.length(), 0.8, l1 + l2 - 0.05)
	var cos_a: float = clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var dir: Vector3 = to.normalized()
	var bend: Vector3 = (out + Vector3.UP * 0.7)
	bend = (bend - dir * bend.dot(dir)).normalized()
	var knee: Vector3 = hip + dir * l1 * cos_a + bend * l1 * sqrt(1.0 - cos_a * cos_a)
	_aim(_upper[i], hip, knee, l1)
	_aim(_lower[i], knee, foot, l2)
	_knees[i].position = knee
	_knees[i].rotation = Vector3(0, atan2(-out.x, -out.z), 0)


func _aim(n: Node3D, from: Vector3, to: Vector3, length: float) -> void:
	var y: Vector3 = to - from
	var side: Vector3 = y.cross(Vector3.FORWARD if absf(y.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
	var b: Basis = Basis(side, y.normalized(), side.cross(y.normalized()))
	n.transform = Transform3D(b.scaled_local(Vector3(1, y.length() / length, 1)), from)
