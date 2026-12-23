class_name EelModel
extends Node3D
## The Locksmith Eel: brass plates, a backbone of piano keys and a padlock for a jaw.
## The body follows the exact path of the head, and sinks onto whatever is under it.

const PARTS: int = 17
const GAP: float = 0.68
const TAIL_FROM: int = 9

var head: Node3D
var jaw: Node3D
## Gives the height a resting body has at a point.
var bed: Callable
## Lifts the tail out of the water around `tail_root` and swings it down on `tail_to`.
var tail_lift: float = 0.0
var tail_slap: float = 0.0
var tail_root: Vector3 = Vector3.ZERO
var tail_to: Vector3 = Vector3.ZERO
## Which key stands up, from 0 at the neck, or -1. `play_keys` runs a wave through all of them.
var raised: int = -1
var play_keys: float = 0.0
var gape: float = 0.0
var pitch: float = 0.0
var roll: float = 0.0
var _parts: Array[Node3D] = []
var _keys: Array[Node3D] = []
var _lift: Array[Spring] = []
var _trail: Array[Vector3] = []
## Metres from the head to each point of the trail.
var _along: PackedFloat32Array = []
var _mats: Array[ShaderMaterial] = []
var _eyes: ShaderMaterial = Art.own("lampglass")
var _clasp: MeshInstance3D
var _time: float = 0.0
var _jaw: Spring = Spring.new()
var _at: Vector3 = Vector3.INF
var _speed: float = 0.0
## Where the wave that drives it is. It runs from the neck to the tail.
var _swim: float = 0.0
var _drive: float = 0.0
var _yaw: Spring = Spring.new()
var _nose: Spring = Spring.new()
var _fresh: bool = true
var _laid: bool = true
var _side: Array[Vector3] = []
var _turns: Array[Quaternion] = []


func _own(k: MeshKit, parent: Node3D) -> MeshInstance3D:
	var m: ShaderMaterial = Art.own("solid")
	_mats.append(m)
	var n: MeshInstance3D = k.node(m)
	parent.add_child(n)
	return n


func _ready() -> void:
	top_level = true
	_build_head()
	for i: int in PARTS:
		_lift.append(Spring.new())
		_side.append(Vector3.RIGHT)
		_turns.append(Quaternion.IDENTITY)
		_build_part(i)


func girth(i: int) -> float:
	## Slim neck, broad shoulders, long taper.
	var t: float = i / float(PARTS - 1)
	return 0.6 * sin(clampf(t * 1.5 + 0.42, 0.0, PI)) * (1.0 - 0.45 * t) + 0.1


func _build_head() -> void:
	head = Node3D.new()
	add_child(head)
	var skin: Color = Art.c("eelskin")
	var brass: Color = Art.c("brass")
	var k: MeshKit = MeshKit.new(5)
	# The lock's body is the skull, with a keyhole in the brow.
	k.grid(_loft([[0.55, 0.3, 0.28, 0.05], [0.2, 0.56, 0.44, 0.05], [-0.35, 0.68, 0.5, 0.06], [-0.95, 0.6, 0.42, 0.02], [-1.3, 0.42, 0.26, -0.04]], 10), [skin, brass, brass.lightened(0.05), brass, skin], true, false)
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.56, -0.42)))
	k.cyl(Vector3(0, 0, -0.03), Vector3(0, 0, 0.06), 0.31, 0.28, Art.c("brass_dark"), 14)
	k.cyl(Vector3(0, 0.05, 0.05), Vector3(0, 0.05, 0.09), 0.1, 0.1, Art.c("ink"), 10)
	k.box(Vector3(0, -0.1, 0.07), Vector3(0.09, 0.2, 0.05), Art.c("ink"))
	k.pop()
	for s: float in [-1.0, 1.0]:
		k.ring(Vector3(0.56 * s, 0.16, -0.72), Vector3(s, 0.25, -0.3), 0.17, 0.05, Art.c("brass_dark"), 14, 5)
		k.sheet(Vector3(0.5 * s, 0.05, 0.15), Vector3(0.62 * s, 0.0, -0.2), Vector3(1.05 * s, -0.12, 0.35), Vector3(0.95 * s, -0.1, 0.75), Art.c("eelbelly"))
		k.tube(PackedVector3Array([Vector3(0.3 * s, -0.08, -1.2), Vector3(0.55 * s, -0.2, -1.6), Vector3(0.5 * s, -0.36, -1.95)]), [0.05, 0.035, 0.012], 5, [brass])
	for i: int in 6:
		k.box(Vector3(-0.3 + i * 0.12, -0.25, -1.16 + absf(i - 2.5) * 0.05), Vector3(0.09, 0.16, 0.06), Art.c("key_white"))
	_own(k, head)
	var e: MeshKit = MeshKit.new()
	for s: float in [-1.0, 1.0]:
		e.ball(Vector3(0.57 * s, 0.17, -0.73), Vector3.ONE * 0.13, Art.c("lampglow"), 9, 6)
	head.add_child(e.node(_eyes, false))
	# The shackle is the lower jaw.
	jaw = Node3D.new()
	jaw.position = Vector3(0, -0.14, -0.1)
	head.add_child(jaw)
	var j: MeshKit = MeshKit.new(6)
	var line: PackedVector3Array = []
	for i: int in 13:
		var a: float = PI * i / 12.0
		line.append(Vector3(cos(a) * 0.52, -0.2, -0.55 - sin(a) * 0.95))
	line.insert(0, Vector3(0.52, -0.12, 0.05))
	line.append(Vector3(-0.52, -0.12, 0.05))
	j.tube(line, [0.13], 8, [Art.c("steel")])
	for i: int in 5:
		var a: float = PI * (i + 1.5) / 7.0
		j.cyl(Vector3(cos(a) * 0.52, -0.1, -0.55 - sin(a) * 0.95), Vector3(cos(a) * 0.5, 0.1, -0.53 - sin(a) * 0.92), 0.06, 0.03, Art.c("key_white"), 5)
	_own(j, jaw)
	var c: MeshKit = MeshKit.new()
	c.ring(Vector3(0, 0.66, -0.42), Vector3.UP, 0.4, 0.055, Art.c("lampglow"), 18, 5)
	_clasp = c.node(Art.own("lampglass"), false)
	_clasp.visible = false
	head.add_child(_clasp)


func _loft(rows: Array, seg: int) -> Array[PackedVector3Array]:
	## Rows of [z, half width, half height, y].
	var out: Array[PackedVector3Array] = []
	for r: Array in rows:
		var row: PackedVector3Array = []
		for j: int in seg:
			var a: float = TAU * j / seg + PI / seg
			row.append(Vector3(cos(a) * r[1], sin(a) * r[2] + r[3], r[0]))
		out.append(row)
	out.reverse()
	return out


func _build_part(i: int) -> void:
	var n: Node3D = Node3D.new()
	add_child(n)
	_parts.append(n)
	var r: float = girth(i)
	var r2: float = girth(mini(i + 1, PARTS - 1)) if i < PARTS - 1 else 0.05
	var k: MeshKit = MeshKit.new(i)
	var plate: Color = Art.c("eelskin").lerp(Art.c("brass"), 0.5 * (i % 2))
	k.grid(_loft([[-0.38, r * 0.92, r * 0.88, 0.0], [-0.3, r * 1.06, r, 0.0], [0.1, r * 1.0, r * 0.95, 0.0], [0.44, r2 * 0.9, r2 * 0.86, 0.0]], 9), [plate.darkened(0.15), plate, plate.lightened(0.08), Art.c("eelbelly")], true, false)
	if i % 3 == 1:
		for s: float in [-1.0, 1.0]:
			k.sheet(Vector3(r * 0.9 * s, 0, -0.2), Vector3(r * 0.9 * s, 0, 0.25), Vector3((r + 0.42) * s, -0.16, 0.6), Vector3((r + 0.3) * s, -0.12, 0.1), Art.c("eelbelly").lightened(0.1))
	if i == PARTS - 1:
		k.sheet(Vector3(0, 0.02, 0.2), Vector3(0, 0.55, 0.75), Vector3(0, 0.1, 1.35), Vector3(0, -0.35, 0.8), Art.c("eelbelly"))
	_own(k, n)
	# One octave runs down the back.
	var key: Node3D = Node3D.new()
	key.position = Vector3(0, r * 0.82, 0)
	n.add_child(key)
	_keys.append(key)
	var m: MeshKit = MeshKit.new(i)
	m.jitter = 0.02
	m.box(Vector3(0, 0.07, 0.0), Vector3(r * 1.5, 0.2, GAP * 0.86), Art.c("key_white"), null, 0.94)
	if i % 7 not in [2, 6]:
		m.box(Vector3(r * 0.24, 0.22, GAP * 0.45), Vector3(r * 0.95, 0.16, GAP * 0.42), Art.c("key_black"), null, 0.85)
	_own(m, key)


func settle(at: Vector3, face: Vector3) -> void:
	## Lays the whole body out behind the head at once.
	_trail.clear()
	_at = at
	_fresh = true
	_laid = true
	for i: int in 90:
		var p: Vector3 = at - face * i * 0.15
		_trail.append(Vector3(p.x, bed.call(p) if bed.is_valid() else p.y, p.z))


func follow(at: Vector3, delta: float) -> void:
	_time += delta
	if _trail.is_empty() or _trail[0].distance_to(at) > 6.0:
		settle(at, Vector3.FORWARD)
	# It pushes itself along: the faster it goes, the quicker and wider it bends. At rest it only breathes.
	_speed = lerpf(_speed, minf(_at.distance_to(at) / maxf(delta, 0.001), 14.0), 1.0 - exp(-5.0 * delta))
	_at = at
	_drive = lerpf(0.35, 1.0, smoothstep(0.2, 5.0, _speed))
	_swim += delta * (1.6 + 0.75 * _speed)
	if at.distance_to(_trail[0]) > 0.14:
		_trail.push_front(at)
		if _trail.size() > 110:
			_trail.pop_back()
	for i: int in _trail.size():
		# The neck still holds itself up. Further back the weight wins.
		var give: float = delta * minf(i * 0.2, 1.0)
		var low: float = bed.call(_trail[i])
		if _trail[i].y > low:
			_trail[i].y = maxf(low, _trail[i].y - give * (2.0 + i * 0.12))
		else:
			_trail[i].y = minf(low, _trail[i].y + give * 4.0)
	_along.resize(_trail.size())
	_along[0] = at.distance_to(_trail[0])
	for i: int in range(1, _trail.size()):
		_along[i] = _along[i - 1] + _trail[i].distance_to(_trail[i - 1])
	var ahead: Vector3 = at - _sample(0.7)
	if Geo.flat(ahead).length() < 0.05:
		ahead = -head.global_basis.z
	ahead.y = clampf(ahead.y, -Geo.flat(ahead).length() * 2.0, Geo.flat(ahead).length() * 2.0)
	head.global_position = at
	# The head swings a little against the wave that starts behind it.
	# Its neck is thick: it never turns on the spot, not even when it is pulled out backwards.
	ahead = ahead.normalized()
	if _fresh:
		_fresh = false
		_yaw.snap(atan2(-ahead.x, -ahead.z))
	_nose.to(asin(clampf(ahead.y, -1.0, 1.0)), 20.0, delta, 0.8)
	head.global_basis = Basis(Vector3.UP, _yaw.turn(atan2(-ahead.x, -ahead.z), 17.0, delta)) * Basis(Vector3.RIGHT, _nose.x) * Basis(Vector3.UP, 0.10 * _drive * sin(_swim + 0.9)) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	jaw.rotation.x = _jaw.to(gape, 36.0, delta, 0.7)
	_place_parts(delta)


func _sample(back: float) -> Vector3:
	## The point `back` metres behind the head along its path.
	var i: int = _along.bsearch(back)
	if i >= _trail.size():
		return _trail[-1]
	if i == 0:
		return _at.lerp(_trail[0], back / maxf(_along[0], 0.0001))
	return _trail[i - 1].lerp(_trail[i], (back - _along[i - 1]) / maxf(_along[i] - _along[i - 1], 0.0001))


func _tail_point(u: float) -> Vector3:
	## A hook that rears up at u = 1 and comes down flat on its target.
	var flat: Vector3 = Geo.flat(tail_to - tail_root)
	var long: float = clampf(flat.length() + 0.4, 2.5, 7.5)
	var lean: float = lerpf(1.75, 0.04, tail_slap)
	var curl: float = lean + (0.7 - 0.7 * tail_slap) * u
	return tail_root + flat.normalized() * cos(curl) * long * u + Vector3.UP * (sin(curl) * long * u + 0.3)


func _place_parts(delta: float) -> void:
	var before: Vector3 = head.global_position
	for i: int in PARTS:
		var back: float = 0.75 + i * GAP
		var at: Vector3 = _sample(back)
		var next: Vector3 = _sample(back + 0.5)
		# The plates are stiff: where the path has a corner, the back rounds it off.
		var ease: float = 1.0 - exp(-13.0 * delta)
		if at.distance_to(next) > 0.05:
			_side[i] = _side[i].lerp((at - next).normalized().cross(Vector3.UP), ease)
		var side: Vector3 = _side[i]
		var far: float = i / float(PARTS - 1)
		var bend: float = sin(_swim - i * 0.62) * _drive * (0.06 + 0.42 * far * far) * smoothstep(0.0, 3.0, i)
		at += side * bend
		if tail_lift > 0.0 and i >= TAIL_FROM:
			var u: float = (i - TAIL_FROM) / float(PARTS - 1 - TAIL_FROM)
			at = at.lerp(_tail_point(u), smoothstep(0.0, 1.0, tail_lift))
		var dir: Vector3 = before - at
		if dir.length() > 0.02:
			var up: Vector3 = Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.BACK
			var turn: Quaternion = (Basis.looking_at(dir.normalized(), up) * Basis(Vector3.BACK, bend * 0.5)).get_rotation_quaternion()
			_turns[i] = turn if _laid else _turns[i].slerp(turn, 1.0 - exp(-20.0 * delta))
			_parts[i].global_transform = Transform3D(Basis(_turns[i]), at)
		before = at
		var want: float = 0.55 if i == raised else 0.0
		if play_keys > 0.0:
			want = maxf(want, 0.3 * play_keys * maxf(0.0, sin(_time * 9.0 - i * 0.9)))
		_keys[i].position.y = girth(i) * 0.82 + _lift[i].to(want, 28.0, delta, 0.6)
	_laid = false


func key_point() -> Vector3:
	return _keys[maxi(raised, 0)].global_position


func show_clasp(on: bool, t: float) -> void:
	_clasp.visible = on
	if on:
		_clasp.scale = Vector3.ONE * (1.0 + 0.08 * sin(t * 9.0))


func set_eyes(power: float) -> void:
	_eyes.set_shader_parameter("power", power)


func flash(v: float) -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("flash", v)
