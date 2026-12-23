class_name RayModel
extends FieldBody
## The Chorus Ray: fifty painted kites that fly as one manta, a wooden spine, two horn mouths and a tail of flags.
## It faces -Z. The kites are one MultiMesh, so the whole flock is one draw call.

const COLUMNS: Array[int] = [8, 7, 6, 4, 3, 1]
const CHORDS: Array[float] = [8.6, 7.8, 6.6, 4.8, 3.2, 1.0]
const TAIL: int = 18
const LINK: float = 0.62

## Pose: flap strength, wing spread (1 wide, 0.4 folded), bank, dive pitch, settle on the ground.
var _moves: Spring.Many = Spring.Many.new({"flap": 1.0, "spread": 1.0, "bank": 0.0, "pitch": 0.0, "settle": 0.0}, {"flap": 1.0, "spread": 1.0})
var pose: Dictionary = _moves.x
var clasp: MeshInstance3D
var tail_points: PackedVector3Array = []
## Where the tail tip lies, or null when it streams behind.
var tail_goal: Variant = null
var tail_moves: bool = true
## 0 is one animal, 1 is fifty kites that have found their own places.
var parted: float = 0.0
var part_goals: Array[Vector3] = []
var _kites: MultiMesh
var _flags: MultiMesh
## The nodes that hold the kites and the flags. They follow the Ray but never turn with it.
var _flocks: Array[MultiMeshInstance3D] = []
var _spots: Array[Vector2] = []
var _spine: Node3D
var _t: float = 0.0
## Where the wings are in their beat. It is summed up, so a change of pace never makes them jump.
var _beat: float = 0.0
var _force: float = 1.0
var _heave: float = 0.0
var _tail_was: PackedVector3Array = []
var _tail_pull: float = 0.0
var _mats: Array[ShaderMaterial] = []


func _ready() -> void:
	_make_kites()
	_make_spine()
	_make_tail()


func _make_kites() -> void:
	var k: MeshKit = MeshKit.new(9)
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	FoldKit.kite(k, 1.0, Color(1, 1, 1), Color(0.78, 0.74, 0.80))
	k.ring(Vector3(0, 0.12, 0.17), Vector3.BACK, 0.2, 0.035, Art.c("fold_plum_deep"), 10, 4)
	k.pop()
	var mat: ShaderMaterial = Art.own("solid")
	_mats.append(mat)
	_kites = _multi(k.commit(mat), 50)
	var tints: Array[Color] = [Art.c("fold_cream"), Art.c("fold_sky"), Art.c("fold_plum_pale"), Art.c("fold_cream"), Art.c("fold_rose"), Art.c("fold_mint"), Art.c("fold_sky_pale")]
	for c: int in range(-5, 6):
		for r: int in COLUMNS[absi(c)]:
			_spots.append(Vector2(c, r))
	for i: int in 50:
		var c: int = int(_spots[i].x)
		# Bold bands along the wings, so the shape reads as one painted animal.
		_kites.set_instance_color(i, Art.c("fold_plum") if absi(c) == 4 or (c == 0 and i % 2 == 0) else tints[(absi(c) * 2 + int(_spots[i].y)) % tints.size()])


func _multi(mesh: Mesh, count: int) -> MultiMesh:
	var m: MultiMesh = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = count
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = m
	n.top_level = true
	n.custom_aabb = AABB(Vector3(-450, -80, -450), Vector3(900, 200, 900))
	add_child(n)
	_flocks.append(n)
	return m


func _make_spine() -> void:
	_spine = Node3D.new()
	add_child(_spine)
	var wood: Color = Art.c("wood")
	var k: MeshKit = MeshKit.new(2)
	k.tube(PackedVector3Array([Vector3(0, -0.15, -4.4), Vector3(0, -0.35, -2), Vector3(0, -0.4, 1.5), Vector3(0, -0.2, 4.6)]), [0.12, 0.3, 0.26, 0.08], 8, [Art.c("fold_plum_deep"), Art.c("fold_plum"), Art.c("fold_plum"), Art.c("fold_plum_deep")])
	for z: float in [-2.6, -0.6, 1.4]:
		k.beam(Vector3(-3.4 + absf(z) * 0.4, -0.12, z + 0.8), Vector3(0, -0.35, z), 0.1, 0.1, wood)
		k.beam(Vector3(3.4 - absf(z) * 0.4, -0.12, z + 0.8), Vector3(0, -0.35, z), 0.1, 0.1, wood)
	for s: float in [-1.0, 1.0]:
		# The two mouth fins are horns. Everything it ever repeated comes out here.
		k.push(Transform3D(Basis.from_euler(Vector3(-0.1, -s * 0.3, 0)), Vector3(s * 0.55, -0.3, -3.6)))
		FoldKit.horn(k, 1.9, 0.62, Art.c("fold_cream"), Art.c("fold_horn_in"), -0.08, 12)
		k.pop()
		k.ball(Vector3(s * 1.15, -0.05, -3.5), Vector3(0.24, 0.24, 0.3), Art.c("ink"), 8, 5)
		k.ring(Vector3(s * 1.2, -0.05, -3.5), Vector3(s, 0, -0.2), 0.3, 0.07, Art.c("fold_cream"), 14, 5)
	var mat: ShaderMaterial = Art.own("solid")
	_mats.append(mat)
	_spine.add_child(k.node(mat))
	var c: MeshKit = MeshKit.new(4)
	c.push(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO))
	c.lathe([Vector2(0.0, -0.5), Vector2(0.44, -0.5), Vector2(0.44, -0.4), Vector2(0.26, -0.36), Vector2(0.26, 0.36), Vector2(0.44, 0.4), Vector2(0.44, 0.5), Vector2(0.0, 0.5)], 14, [Art.c("brass_dark"), Art.c("brass"), Art.c("brass"), Art.c("wood_light"), Art.c("wood_light"), Art.c("brass"), Art.c("brass"), Art.c("brass_dark")], false)
	c.pop()
	for i: int in 4:
		c.push(Transform3D(Basis(Vector3.RIGHT, PI / 2.0 * i), Vector3(-0.56, 0, 0)))
		c.cyl(Vector3.ZERO, Vector3(0, 0.6, 0), 0.05, 0.04, Art.c("brass_dark"), 5)
		c.pop()
	var cm: ShaderMaterial = Art.own("solid")
	clasp = c.node(cm)
	_spine.add_child(clasp)
	clasp.position = Vector3(-1.75, -0.3, -0.5)


func _make_tail() -> void:
	var k: MeshKit = MeshKit.new(5)
	k.sheet(Vector3(0, 0, -0.3), Vector3(0, 0, 0.3), Vector3(0, -0.75, 0.06), Vector3(0, -0.75, -0.06), Color.WHITE)
	k.cyl(Vector3(0, 0, -0.34), Vector3(0, 0, 0.34), 0.035, 0.035, Art.c("wood_dark"), 5)
	_flags = _multi(k.commit(Art.own("solid")), TAIL)
	for i: int in TAIL:
		_flags.set_instance_color(i, Art.c("fold_plum") if i % 3 == 0 else (Art.c("fold_cream") if i % 3 == 1 else Art.c("fold_sky")))
		tail_points.append(Vector3(0, 0, 4.6 + i * LINK))


func flash(v: float) -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("flash", v)


func show_clasp(open: bool, pulse: float) -> void:
	(clasp.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("flash", (0.45 + 0.35 * sin(pulse * 9.0)) if open else 0.0)
	clasp.scale = Vector3.ONE * (1.45 if open else 1.0)
	clasp.rotation.x += 0.02 if open else 0.004


func tip() -> Vector3:
	return tail_points[TAIL - 1]


func pull_tail_straight() -> void:
	for i: int in TAIL:
		tail_points[i] = global_transform * Vector3(0, 0, 4.6 + i * LINK)
	_tail_was = tail_points.duplicate()


func drive(want: Dictionary, delta: float) -> void:
	_moves.to(want, 10.0, delta)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	var flap: float = maxf(pose["flap"], 0.0)
	_beat += delta * (2.2 + 1.6 * flap)
	# In level flight it beats a few times and then sails.
	var sail: float = smoothstep(0.2, 0.9, sin(_beat * 0.21)) * smoothstep(0.5, 0.9, flap) * (1.0 - smoothstep(1.1, 1.5, flap))
	_force = flap * (1.0 - 0.7 * sail)
	# The body is thrown up while the wings go down.
	_heave = -0.24 * _force * _stroke(_beat + 0.35)
	var lean: float = float(pose["bank"]) + clampf(turning * 0.22, -0.25, 0.25) * (1.0 - float(pose["settle"]))
	var nose: float = clampf(push.z * 0.006, -0.12, 0.12) + 0.03 * _force * cos(_beat)
	var bank: Basis = Basis.from_euler(Vector3(-float(pose["pitch"]) + nose * (1.0 - float(pose["settle"])), 0, lean))
	_spine.transform = Transform3D(bank, Vector3.UP * _heave)
	_spine.visible = parted < 0.05
	for n: MultiMeshInstance3D in _flocks:
		n.global_position = global_position
	_place_kites(bank)
	_place_tail(delta)


func _stroke(at: float) -> float:
	## Down with force, up again more slowly.
	return sin(at + 0.38 * cos(at))


func _put(flock: MultiMesh, i: int, at: Transform3D) -> void:
	flock.set_instance_transform(i, Transform3D(at.basis, at.origin - global_position))


func _place_kites(bank: Basis) -> void:
	var spread: float = pose["spread"]
	var settle: float = pose["settle"]
	for i: int in 50:
		var c: float = _spots[i].x
		var a: float = absf(c)
		var rows: int = COLUMNS[int(a)]
		var v: float = (_spots[i].y + 0.5) / rows
		var x: float = c * 1.42 * spread
		var z: float = -4.3 + a * 1.05 + CHORDS[int(a)] * v + (1.0 - spread) * a * 0.9
		# The shoulder leads and the tip comes late and bends far. The trailing edge follows the leading one.
		var late: float = _beat - a * 0.36 - a * a * 0.055 - v * 0.8
		var wave: float = _stroke(late)
		var y: float = _heave + wave * a * a * 0.075 * _force + a * a * 0.05 * (1.0 - spread) * 2.0 - settle * a * 0.1
		y += 0.05 * sin(_t * 7.0 + i * 1.7) + 0.03 * (i % 3)
		var tilt: Basis = Basis.from_euler(Vector3(0.05 * sin(_t * 5.0 + i) + cos(late) * a * 0.05 * _force, 0.12 * signf(c) * a * 0.3, signf(c) * (cos(late - 0.4) * (0.10 + 0.05 * a) * _force + (1.0 - spread) * 0.7)))
		var size: float = 1.22 - 0.06 * a
		var at: Transform3D = global_transform * Transform3D(bank * tilt * Basis.from_scale(Vector3.ONE * size), bank * Vector3(x, y, z))
		if parted > 0.0 and i < part_goals.size():
			at = _parted_at(at, i)
		_put(_kites, i, at)


func _parted_at(from: Transform3D, i: int) -> Transform3D:
	## Each kite leaves at its own moment and flies an arc to its own pole.
	var t: float = smoothstep(0.0, 1.0, clampf(parted * 1.5 - 0.5 * (i % 10) / 10.0, 0.0, 1.0))
	var goal: Vector3 = part_goals[i]
	var mid: Vector3 = from.origin.lerp(goal, t) + Vector3.UP * sin(t * PI) * (16.0 + 2.0 * (i % 5))
	return Transform3D(from.basis.rotated(Vector3.UP, t * 5.0).rotated(Vector3.RIGHT, t * PI * 0.5), mid)


func _place_tail(delta: float) -> void:
	tail_points[0] = _spine.global_transform * Vector3(0, -0.2, 4.7)
	if _tail_was.size() != TAIL or _tail_was[0].distance_to(tail_points[0]) > 8.0:
		_tail_was = tail_points.duplicate()
	_tail_pull = lerpf(_tail_pull, 1.0 if tail_goal is Vector3 else 0.0, 1.0 - exp(-9.0 * delta))
	var wind: Vector3 = global_basis.z
	var side: Vector3 = global_basis.x
	for i: int in range(1, TAIL):
		var p: Vector3 = tail_points[i]
		var kept: Vector3 = p - _tail_was[i]
		_tail_was[i] = p
		if tail_goal is Vector3:
			p = p.lerp(tail_points[0].lerp(tail_goal, float(i) / (TAIL - 1)) - Vector3.UP * sin(PI * i / (TAIL - 1)) * 0.8, 1.0 - exp(-7.0 * _tail_pull * delta))
		else:
			# Every flag keeps some of its own way, so a turn runs down the tail like a wave down a rope.
			p += kept.limit_length(0.5) * 0.82 + (wind * 0.6 + Vector3.DOWN * 0.5) * delta * 2.2 + side * sin(_t * 2.6 - i * 0.5) * delta * 0.5
			var off: Vector3 = p - tail_points[i - 1]
			p = tail_points[i - 1] + off.limit_length(LINK) if off.length() > LINK else p
		tail_points[i] = p
		var dir: Vector3 = (tail_points[i] - tail_points[i - 1]).normalized()
		dir = dir if dir.length() > 0.5 and absf(dir.y) < 0.98 else Vector3.FORWARD
		var flutter: float = (sin(_t * 13.0 + i * 1.1) * 0.75) if tail_moves else 0.0
		_put(_flags, i, Transform3D(Basis.looking_at(dir) * Basis(Vector3.BACK, flutter) * Basis.from_scale(Vector3.ONE * (0.0 if parted > 0.05 else 1.0 + 0.2 * float(i == TAIL - 1))), p))
	_tail_was[0] = tail_points[0]
	_put(_flags, 0, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), tail_points[0]))
