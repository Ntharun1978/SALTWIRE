class_name RepeaterModel
extends FieldBody
## A swallow kite with a parrot's face, tied to a peg. While it repeats something it shows a second outline.

const HIGH: float = 2.7

var kite: Node3D
var ghost: Node3D
var _jaw: Node3D
var _tie: MeshInstance3D
var _t: float = 0.0
var _up: Spring = Spring.new(1.0)
var _peg: MeshInstance3D
## Where the peg stands in the world, and how far it is in a hop.
var _at: Vector3 = Vector3.INF
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _hop: float = -1.0
var _pull: Spring.Place = Spring.Place.new(Vector3(0, HIGH, 0.9))
var _lean: Spring.Place = Spring.Place.new(Vector3(-0.25, 0, 0))
var _beak: Spring = Spring.new(0.15)
var _snap: Spring = Spring.new()


func _ready() -> void:
	var peg: MeshKit = MeshKit.new(2)
	peg.cyl(Vector3(0, 0, 0), Vector3(0.08, 0.75, 0), 0.09, 0.07, Art.c("wood"), 6)
	peg.ring(Vector3(0.08, 0.66, 0), Vector3.UP, 0.16, 0.05, Art.c("brass"), 12, 5)
	peg.ball(Vector3(0, 0.06, 0), Vector3(0.42, 0.14, 0.42), Art.c("slate"), 8, 4)
	_peg = _own(peg)
	add_child(_peg)
	kite = Node3D.new()
	add_child(kite)
	var k: MeshKit = MeshKit.new(3)
	FoldKit.kite(k, 0.95, Art.c("fold_sky"), Art.c("fold_plum"), 2)
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.2, 0.28, 0.16), Vector3(0.12, 0.14, 0.08), Art.c("cream"), 8, 5)
		k.ball(Vector3(s * 0.2, 0.28, 0.24), Vector3(0.05, 0.07, 0.03), Art.c("ink"), 6, 4)
	k.push(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.12, 0.16)))
	k.box(Vector3(0, 0, 0.12), Vector3(0.2, 0.09, 0.3), Art.c("apricot"), null, 0.6)
	k.pop()
	for i: int in 4:
		k.sheet(Vector3(-0.11, -0.95 - i * 0.3, 0), Vector3(0.11, -0.95 - i * 0.3, 0), Vector3(0.0, -1.18 - i * 0.3, 0.05), Vector3(0.0, -1.18 - i * 0.3, -0.05), Art.c("cream") if i % 2 else Art.c("fold_plum"))
	kite.add_child(_own(k))
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, 0.04, 0.16)
	var j: MeshKit = MeshKit.new(4)
	j.box(Vector3(0, -0.02, 0.1), Vector3(0.16, 0.06, 0.22), Art.c("apricot").darkened(0.2))
	_jaw.add_child(_own(j))
	kite.add_child(_jaw)
	ghost = Node3D.new()
	add_child(ghost)
	var g: MeshKit = MeshKit.new(5)
	var out: Array[Vector2] = [Vector2(0, 0.7), Vector2(-1.1, 0.35), Vector2(-0.35, -0.1), Vector2(-0.4, -0.9), Vector2(0, -0.35), Vector2(0.4, -0.9), Vector2(0.35, -0.1), Vector2(1.1, 0.35)]
	for size: float in [1.22, 1.5]:
		for i: int in out.size():
			var a: Vector2 = out[i] * size
			var b: Vector2 = out[(i + 1) % out.size()] * size
			g.beam(Vector3(a.x, a.y, -0.06), Vector3(b.x, b.y, -0.06), 0.05, 0.05, Art.c("cream"))
	ghost.add_child(_own(g))
	ghost.visible = false
	_tie = MeshInstance3D.new()
	var line: MeshKit = MeshKit.new(6)
	line.cyl(Vector3(0, 0, 0), Vector3(0, 0, -1), 0.03, 0.03, Art.c("cream"), 5)
	_tie.mesh = line.commit()
	add_child(_tie)


func pose(state: String, time: float, tell: float, delta: float) -> void:
	_t += delta
	var down: bool = state == "EXPOSED"
	var free: bool = state == "RELEASED"
	if down:
		# The line is cut: it tumbles, hits the stones and flops once.
		_up.v = maxf(_up.v - 7.0 * delta, -5.0)
		_up.x += _up.v * delta
		if _up.x < 0.0:
			_up.x = 0.0
			_up.v *= -0.3
	else:
		_up.to(1.0, 5.5, delta, 0.6)
	var taut: bool = state in ["TELL", "ACT"]
	var sway: Vector3 = Vector3(sin(_t * 1.3) * 0.5 + sin(_t * 3.1) * 0.10, sin(_t * 2.1) * 0.15, 0.4 + cos(_t * 1.1) * 0.2) * (0.15 if taut else 1.0)
	# It hangs in the wind of its own way and is pulled along by the line.
	var drag: Vector3 = Vector3(going.x, 0.0, going.z) * (-0.16 if not taut else 0.0)
	var up: float = clampf(_up.x, 0.0, 1.15)
	var goal: Vector3 = Vector3(0, 0, 0.9) + (sway + drag) * minf(up, 1.0)
	_pull.to(goal, 14.0 if taut else 7.0, delta, 0.8 if taut else 0.55)
	kite.position = _pull.x + Vector3(0, lerpf(0.55, HIGH, up), 0)
	if free:
		kite.position += Vector3(0, time * time * 1.4, time * 1.5)
	var tilt: Vector3 = Vector3(lerpf(-1.45, -0.25, minf(up, 1.0)) + (0.25 if taut else 0.0), 0, sin(_t * 1.7) * 0.2 * minf(up, 1.0) + _pull.v.x * 0.16)
	_lean.to(tilt, 14.0, delta, 0.5)
	kite.rotation = Vector3(_lean.x.x, PI, _lean.x.z + (sin(_t * 22.0) * 0.12 * smoothstep(0.0, 0.3, 1.0 - up) if down else 0.0))
	_jaw.rotation.x = _beak.to(0.15 + (0.55 * absf(sin(time * 9.0)) if taut else 0.0), 40.0, delta, 0.8)
	_step_peg(delta)
	ghost.visible = taut
	ghost.transform = kite.transform
	if state == "TELL":
		ghost.scale = Vector3.ONE * lerpf(1.6, 1.0, time / tell)
	_tie.visible = not down and not free
	var from: Vector3 = _peg.transform * Vector3(0.08, 0.68, 0)
	var to: Vector3 = kite.position - from
	_tie.transform = Transform3D(Basis.looking_at(to.normalized(), Vector3.RIGHT) * Basis.from_scale(Vector3(1.6 if taut else 1.0, 1.6 if taut else 1.0, to.length())), from)


func _step_peg(delta: float) -> void:
	## A peg cannot glide. The kite tugs it loose, it hops, and it stands again.
	var here: Vector3 = global_position
	if _at == Vector3.INF or _at.distance_to(here) > 3.0:
		_at = here
		_hop = -1.0
	var way: Vector3 = global_basis * Geo.flat(going)
	if _hop < 0.0 and Geo.flat_distance(_at, here) > (0.22 if way.length() > 0.2 else 0.06):
		_hop = 0.0
		_from = _at
		_snap.v += 3.0
	if _hop >= 0.0:
		_hop = minf(_hop + delta / 0.26, 1.0)
		if _hop < 0.6:
			_to = here + way * 0.2
		_at = _from.lerp(_to, smoothstep(0.1, 0.9, _hop)) + Vector3.UP * 0.22 * sin(PI * _hop)
		if _hop >= 1.0:
			_hop = -1.0
			_snap.v -= 4.0
	else:
		_at.y = here.y
	_peg.global_position = _at
	# It is pulled over towards the kite and springs back.
	var to: Vector3 = Geo.flat(kite.position)
	_peg.rotation = Vector3(to.z, 0, -to.x) * 0.06 + Vector3(_snap.to(0.0, 22.0, delta, 0.3), 0, 0)


func foot_points() -> PackedVector3Array:
	return PackedVector3Array([_at]) if _at != Vector3.INF else PackedVector3Array()
