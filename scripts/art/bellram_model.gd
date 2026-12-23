class_name BellramModel
extends FieldBody
## A mountain goat built from old horn speakers. It faces -Z. Its chest is a round grille, its beard a bell clapper.

const THIGH: float = 0.72
const SHANK: float = 0.70
const STAND: float = 1.62
## When each hoof lands. A trot goes on diagonal pairs. At a gallop both hind legs throw it from one front leg to the other.
const TROT: Array[float] = [0.0, 0.5, 0.52, 0.02]
const GALLOP: Array[float] = [0.42, 0.54, 0.0, 0.09]

var body: Node3D
var chest: Node3D
var neck: Node3D
var head: Node3D
var clapper: Node3D
var tail: Node3D
var clasp: MeshInstance3D
var bell: MeshInstance3D
var wool: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _p: Spring.Many = Spring.Many.new({"crouch": 0.0, "pitch": 0.0, "roll": 0.0, "neck": 0.0, "head": 0.0, "turn": 0.0, "chest": 0.0, "tap": 0.0, "sit": 0.0, "lift": 0.0, "back": 0.0, "kick": 0.0})
var _bones: Array[MultiMesh] = []
var _sway: Spring.Place = Spring.Place.new()
var _bob: Spring.Place = Spring.Place.new()
var _nod: Spring = Spring.new()
var _wag: Spring = Spring.new()
var _bank: Spring = Spring.new()
var _go: Spring = Spring.new()
var _run: Spring = Spring.new()
var _t: float = 0.0


func _part(k: MeshKit, parent: Node3D) -> MeshInstance3D:
	var m: ShaderMaterial = Art.own("solid")
	var n: MeshInstance3D = k.node(m)
	_mats.append(m)
	parent.add_child(n)
	return n


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n: Node3D = Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


func _ready() -> void:
	var skin: Color = Art.c("fold_horn")
	var dark: Color = Art.c("fold_horn_in")
	var cream: Color = Art.c("fold_cream")
	var brass: Color = Art.c("brass")
	body = _joint(self, Vector3(0, 1.62, 0))
	var k: MeshKit = MeshKit.new(3)
	# A barrel of bent staves, deep at the chest and narrow at the hips.
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	k.lathe([Vector2(0.18, -1.32), Vector2(0.5, -1.18), Vector2(0.6, -0.7), Vector2(0.56, -0.1), Vector2(0.7, 0.55), Vector2(0.74, 0.92), Vector2(0.6, 1.16)], 12, [skin.darkened(0.2), skin, skin, skin, cream, cream, cream], false, Vector2(0.94, 1.12))
	for y: float in [-0.9, -0.3, 0.4]:
		k.ring(Vector3(0, y, 0), Vector3.UP, 0.64 + 0.08 * y, 0.045, brass, 16, 5)
	k.pop()
	# Small horns stand along the spine like a rough coat.
	for i: int in 9:
		var z: float = -0.75 + i * 0.22
		var s: float = -1.0 if i % 2 else 1.0
		k.push(Transform3D(Basis.from_euler(Vector3(1.15 - i * 0.05, s * 0.5, 0)), Vector3(s * 0.2, 0.6 - i * 0.012, z)))
		FoldKit.horn(k, 0.55 - i * 0.02, 0.2 - i * 0.008, skin.lightened(0.08) if i % 3 else Art.c("fold_sky"), dark, 0.0, 8)
		k.pop()
	_part(k, body)
	_build_chest(cream, dark, brass)
	_build_head(skin, dark, cream, brass)
	tail = _joint(body, Vector3(0, 0.42, 1.24))
	var tk: MeshKit = MeshKit.new(6)
	tk.push(Transform3D(Basis(Vector3.RIGHT, 2.4), Vector3.ZERO))
	FoldKit.horn(tk, 0.42, 0.16, cream, dark, 0.2, 8)
	tk.pop()
	_part(tk, tail)
	_grow_legs(skin, cream, brass)


func _grow_legs(skin: Color, cream: Color, brass: Color) -> void:
	legs = Legs.new()
	legs.upper = THIGH
	legs.lower = SHANK
	legs.slow_s = 0.9
	legs.quick_s = 0.3
	legs.slack = 0.24
	legs.shuffle_s = 0.24
	for i: int in 4:
		var s: float = -1.0 if i % 2 == 0 else 1.0
		var front: bool = i < 2
		# The joint halfway down is a wrist in front and an ankle behind, so they fold in opposite ways.
		legs.add(Vector3(0.44 * s, -0.32, -0.72 if front else 0.78), Vector3(0.38 * s, 0.0, -0.76 if front else 0.86), Vector3(0, 0, -1.0 if front else 1.0), TROT[i])
	var l: MeshKit = MeshKit.new(10)
	l.ball(Vector3(0, -0.05, 0), Vector3(0.24, 0.32, 0.28), skin, 8, 5)
	l.cyl(Vector3(0, 0.05, 0), Vector3(0, THIGH, 0), 0.17, 0.09, skin, 8)
	var c: MeshKit = MeshKit.new(14)
	c.ball(Vector3.ZERO, Vector3.ONE * 0.12, brass, 7, 4)
	c.cyl(Vector3.ZERO, Vector3(0, SHANK - 0.12, 0), 0.075, 0.07, cream, 7)
	# Square hooves, because they were music-stand feet.
	var h: MeshKit = MeshKit.new(15)
	h.box(Vector3(0, 0.1, -0.03), Vector3(0.27, 0.2, 0.34), Art.c("fold_hoof"), null, 0.8)
	for k: MeshKit in [l, c, h]:
		_mats.append(Art.own("solid"))
		_bones.append(_many(k, 4, 3.0, _mats.back()))


func _build_chest(cream: Color, dark: Color, brass: Color) -> void:
	## The grille swells before the ram makes noise. The clasp sits in its middle.
	chest = _joint(body, Vector3(0, -0.06, -1.14))
	var k: MeshKit = MeshKit.new(4)
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	k.lathe([Vector2(0.0, 0.05), Vector2(0.4, 0.04), Vector2(0.56, -0.02), Vector2(0.62, -0.12)], 18, [dark, dark, cream, cream])
	k.pop()
	k.ring(Vector3(0, 0, -0.06), Vector3.FORWARD, 0.57, 0.065, brass, 20, 6)
	for i: int in 5:
		var x: float = (i - 2) * 0.19
		var h: float = sqrt(0.3 - x * x)
		k.box(Vector3(x, 0, -0.09), Vector3(0.055, h * 1.9, 0.05), brass)
	_part(k, chest)
	var c: MeshKit = MeshKit.new()
	c.ring(Vector3(0, 0, -0.16), Vector3.FORWARD, 0.24, 0.075, brass, 14, 6)
	c.box(Vector3(0, -0.2, -0.17), Vector3(0.2, 0.22, 0.12), Art.c("brass_dark"))
	clasp = _part(c, chest)


func _build_head(skin: Color, dark: Color, cream: Color, brass: Color) -> void:
	neck = _joint(body, Vector3(0, 0.42, -0.92))
	var n: MeshKit = MeshKit.new(5)
	n.cyl(Vector3(0, -0.1, 0.12), Vector3(0, 0.66, -0.34), 0.36, 0.2, skin, 10)
	for i: int in 3:
		n.ring(Vector3(0, 0.08 + i * 0.2, 0.02 - i * 0.12), Vector3(0, 0.75, -0.45), 0.33 - i * 0.05, 0.035, brass, 12, 4)
	_part(n, neck)
	head = _joint(neck, Vector3(0, 0.7, -0.38))
	var h: MeshKit = MeshKit.new(6)
	h.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 - 0.32), Vector3(0, 0.04, 0)))
	h.lathe([Vector2(0.06, -0.3), Vector2(0.26, -0.16), Vector2(0.27, 0.1), Vector2(0.18, 0.42), Vector2(0.15, 0.62), Vector2(0.0, 0.68)], 10, [skin, skin, skin, cream, cream, cream], true, Vector2(0.88, 1.0))
	h.pop()
	for s: float in [-1.0, 1.0]:
		h.ball(Vector3(0.21 * s, 0.09, -0.2), Vector3(0.045, 0.07, 0.07), Art.c("ink"), 7, 5)
		h.box(Vector3(0.235 * s, 0.17, -0.2), Vector3(0.05, 0.03, 0.2), skin.darkened(0.3))
		h.ball(Vector3(0.24 * s, 0.09, -0.21), Vector3(0.015, 0.022, 0.022), cream, 5, 3)
		h.sheet(Vector3(0.2 * s, 0.14, 0.02), Vector3(0.24 * s, 0.05, 0.08), Vector3(0.62 * s, 0.0, 0.16), Vector3(0.5 * s, 0.14, 0.1), skin)
		# The great horns curl back, down and forward again, and open into speaker mouths.
		var pts: PackedVector3Array = []
		var radii: Array = []
		for i: int in 13:
			var t: float = i / 12.0
			var a: float = 0.5 + t * 4.6
			var r: float = 0.4 + 0.12 * t
			pts.append(Vector3(s * (0.14 + 0.62 * t * t + 0.1 * t), 0.28 + sin(a) * r - 0.1, 0.42 - cos(a) * r - 0.12))
			radii.append(0.1 + 0.05 * t + 0.27 * pow(t, 6.0))
		h.tube(pts, radii, 12, [skin.lightened(0.06), Art.c("fold_plum"), skin.lightened(0.06), Art.c("fold_plum"), skin.lightened(0.06), Art.c("fold_plum"), skin.lightened(0.06), Art.c("fold_plum"), skin.lightened(0.06), skin.lightened(0.06), cream, cream, cream], true, false)
		var tip: Vector3 = (pts[12] - pts[11]).normalized()
		h.ring(pts[12], tip, 0.42, 0.035, brass, 18, 5)
		h.push(Transform3D(Basis.looking_at(tip), pts[12]))
		h.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
		h.lathe([Vector2(0.09, -0.34), Vector2(0.2, -0.12), Vector2(0.41, 0.01)], 14, [dark, dark, dark.lightened(0.12)])
		h.pop()
		h.pop()
		# Tufts of wool that stick to the horns after a good stop.
		var w: MeshKit = MeshKit.new(20)
		for i: int in 9:
			w.ball(pts[12] + Vector3(sin(i * 2.4) * 0.26, cos(i * 2.4) * 0.26, -0.03 + 0.05 * (i % 3)), Vector3.ONE * (0.15 + 0.04 * (i % 3)), Art.c("fold_wool") if i % 2 else cream, 7, 4)
		wool.append(_part(w, head))
	_part(h, head)
	clapper = _joint(head, Vector3(0, -0.22, -0.3))
	var b: MeshKit = MeshKit.new(7)
	b.cyl(Vector3.ZERO, Vector3(0, -0.24, 0), 0.025, 0.025, Art.c("wood_dark"), 5)
	b.lathe([Vector2(0.2, -0.56), Vector2(0.17, -0.5), Vector2(0.11, -0.32), Vector2(0.05, -0.22), Vector2(0.0, -0.2)], 12, [Art.c("brass_dark"), brass, brass, brass, brass])
	b.ball(Vector3(0, -0.6, 0), Vector3.ONE * 0.07, Art.c("fold_hoof"), 7, 4)
	bell = _part(b, clapper)
	show_wool(false)


func show_wool(on: bool) -> void:
	for w: MeshInstance3D in wool:
		w.visible = on


func flash(v: float) -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("flash", v)


func show_clasp(open: bool, pulse: float) -> void:
	(clasp.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("flash", (0.45 + 0.35 * sin(pulse * 9.0)) if open else 0.0)
	clasp.scale = Vector3.ONE * (1.5 if open else 1.0)


func drive(want: Dictionary, delta: float, rate: float = 9.0) -> void:
	## Every joint has weight. `rate` says how quickly the pose is taken. The gait follows from the ground it covers.
	_p.to(want, rate * 2.0, delta)
	_t += delta
	var speed: float = Geo.flat(going).length()
	var go: float = _go.to(clampf(speed / 5.0, 0.0, 1.0), 14.0, delta)
	var run: float = _run.to(smoothstep(8.0, 11.0, speed), 14.0, delta)
	_pick_gait(speed)
	var beat: float = legs.phase * TAU
	# At a trot it springs from pair to pair. At a gallop the whole back rocks, once in each stride.
	var bounce: float = -cos((beat - 0.9) * 2.0) * 0.045 * go * (1.0 - run) + (0.10 * cos(beat - 5.2) + 0.04) * run
	var rock: float = sin(beat * 2.0) * 0.025 * go * (1.0 - run) + sin(beat + 0.2) * 0.15 * run
	var q: Dictionary = _p.x
	var sit: float = q["sit"]
	var lean: Vector3 = _sway.to(Vector3(legs.load_at.x * 0.18 * (1.0 - run), 0.0, legs.load_at.z * 0.05), 15.0, delta)
	_bank.to(clampf(turning * speed * 0.012, -0.24, 0.24), 8.0, delta)
	var shove: float = clampf(push.z * 0.0035, -0.14, 0.14)
	body.position = Vector3(lean.x, STAND - float(q["crouch"]) * 0.5 + float(q["lift"]) - sit * 0.30 + bounce + sin(_t * 2.1) * 0.015, sit * 0.12 + float(q["back"]) + lean.z)
	body.rotation = Vector3(-float(q["pitch"]) + sit * 0.56 + rock - shove, sin(beat) * 0.03 * go, float(q["roll"]) + _bank.x - lean.x * 0.5)
	_hold_head(rock - shove, run, delta)
	chest.scale = Vector3.ONE * (1.0 + float(q["chest"]) * 0.42) + Vector3(0, 0, float(q["chest"]) * 0.8)
	_wag.to(-0.3 + sin(_t * 5.0) * 0.12 * (1.0 - go) + 0.35 * run - _sway.v.y * 0.1 - rock * 1.5, 20.0, delta, 0.4)
	tail.rotation = Vector3(_wag.x, -_sway.x.x * 2.0, 0.0)
	_lay_legs(run, delta)


func _pick_gait(speed: float) -> void:
	var fast: bool = legs.duty < 0.3
	fast = speed > (8.0 if fast else 10.0)
	legs.duty = 0.26 if fast else 0.46
	legs.reach = 1.5 if fast else 1.0
	legs.lift = 0.42 if fast else 0.30
	for i: int in 4:
		legs.beats[i] = GALLOP[i] if fast else TROT[i]


func _hold_head(rock: float, run: float, delta: float) -> void:
	## The neck takes up most of what the back does, so the eyes stay on Iri. The bell hangs, and swings when it is thrown.
	var q: Dictionary = _p.x
	var sit: float = q["sit"]
	var give: Vector3 = _bob.to(Vector3(-rock * 0.75, 0.0, 0.0), 24.0, delta, 0.8)
	neck.rotation = Vector3(-float(q["neck"]) - sit * 0.29 + give.x + 0.02 * sin(_t * 2.1 - 0.6), float(q["turn"]) * 0.5 + clampf(turning * 0.05, -0.3, 0.3) * (1.0 - run), 0)
	head.rotation = Vector3(-float(q["head"]) + give.x * 0.3 - _p.speed("neck") * 0.02, float(q["turn"]) * 0.6, float(q["turn"]) * -0.35)
	var tilt: float = body.rotation.x + neck.rotation.x + head.rotation.x
	_nod.to(clampf(push.z * 0.03, -0.9, 0.9) + sin(_t * 3.1) * 0.05 - _p.speed("neck") * 0.12, 8.5, delta, 0.16)
	clapper.rotation = Vector3(clampf(_nod.x - tilt, -1.7, 1.4), 0, sin(_t * 2.3) * 0.08 + float(q["turn"]) * 0.9)


func _lay_legs(run: float, delta: float) -> void:
	var q: Dictionary = _p.x
	var sit: float = clampf(q["sit"], 0.0, 1.0)
	for i: int in 4:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		if i == 1:
			legs.extra[i] = Vector3(0, 0.52, -0.34) * maxf(q["tap"], 0.0)
		elif i >= 2:
			legs.extra[i] = Vector3(side * 0.12 * sit, 0.62 * maxf(q["kick"], 0.0), -0.34 * sit + 0.95 * maxf(q["kick"], 0.0))
			legs.bends[i] = Vector3(side * 0.8 * sit, 0.2 * sit, 1.0 - 2.0 * sit)
	_step_legs(body.transform, delta)
	for i: int in 4:
		_bones[0].set_instance_transform(i, Legs.bone(legs.hip[i], legs.knee[i], THIGH))
		_bones[1].set_instance_transform(i, Legs.bone(legs.knee[i], legs.foot[i], SHANK))
		_bones[2].set_instance_transform(i, _flat_foot(i, -0.5 * maxf(q["tap"], 0.0) * float(i == 1) - 0.4 * run * float(legs.air[i] >= 0.0)))
