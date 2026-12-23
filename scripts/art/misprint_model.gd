class_name MisprintModel
extends FieldBody
## A sheet of wet newsprint folded into a dog. Set free, it unfolds and lies flat like any other page.

const UPPER: float = 0.35
const LOWER: float = 0.38
const STAND: float = 0.62

var _trunk: Node3D = Node3D.new()
var _head: Node3D = Node3D.new()
var _jaw: Node3D = Node3D.new()
var _tail: Node3D = Node3D.new()
var _ears: Array[Node3D] = []
var _upper: MultiMesh
var _lower: MultiMesh
var _paws: MultiMesh
var _page: Node3D = Node3D.new()
var _p: Spring.Many = Spring.Many.new({"y": STAND, "tip": 0.0, "head": 0.0, "jaw": 0.0, "wide": 1.0, "thin": 1.0, "long": 1.0, "air": 0.0}, {"wide": 1.0, "thin": 1.0, "long": 1.0, "y": STAND})
var _sway: Spring.Place = Spring.Place.new()
var _look: Spring = Spring.new()
var _ear: Array[Spring] = [Spring.new(), Spring.new()]
var _wag: Spring = Spring.new()
var _tilt: Spring = Spring.new()
var _clock: float = randf() * 10.0


func _ready() -> void:
	add_child(_trunk)
	_trunk.position.y = 0.62
	var paper: Color = Art.c("news")
	var ink: Color = Art.c("news_ink")
	var k: MeshKit = MeshKit.new(5)
	# A long tent of paper: two sloping flanks, a sharp spine, a folded chest and an open hem.
	var spine: Array[Vector3] = [Vector3(0, 0.34, -0.52), Vector3(0, 0.26, 0.0), Vector3(0, 0.36, 0.55)]
	for s: float in [-1.0, 1.0]:
		for i: int in 2:
			var low_a: Vector3 = Vector3(s * (0.30 - i * 0.05), -0.16 + i * 0.05, -0.55 + i * 0.55)
			var low_b: Vector3 = Vector3(s * (0.25 + i * 0.05), -0.11 - i * 0.03, i * 0.58)
			k.sheet(spine[i], spine[i + 1], low_b, low_a, paper if i == 0 else paper.darkened(0.07))
			_print(k, spine[i], spine[i + 1], low_b, low_a, s, ink, i)
	k.sheet(spine[0], Vector3(0.30, -0.16, -0.55), Vector3(0, -0.24, -0.72), Vector3(-0.30, -0.16, -0.55), paper.darkened(0.1))
	k.sheet(spine[2], Vector3(0.3, -0.14, 0.58), Vector3(0, -0.05, 0.7), Vector3(-0.3, -0.14, 0.58), paper.darkened(0.14))
	k.ring(Vector3(0, 0.36, 0.12), Vector3(0, 1, 0.1), 0.11, 0.03, Art.c("brass"), 12, 5)
	_trunk.add_child(_own(k))
	_head.position = Vector3(0, 0.30, -0.56)
	_trunk.add_child(_head)
	var h: MeshKit = MeshKit.new(6)
	h.box(Vector3(0, 0.12, -0.12), Vector3(0.30, 0.26, 0.30), paper, null, 0.75)
	h.box(Vector3(0, 0.06, -0.40), Vector3(0.18, 0.13, 0.32), paper.darkened(0.05), null, 0.7)
	h.box(Vector3(0, 0.12, -0.57), Vector3(0.10, 0.07, 0.05), ink)
	for s: float in [-1.0, 1.0]:
		h.box(Vector3(s * 0.10, 0.17, -0.265), Vector3(0.05, 0.075, 0.03), ink)
		h.box(Vector3(s * 0.151, 0.03, -0.12), Vector3(0.01, 0.02, 0.2), ink)
	_head.add_child(_own(h))
	_jaw.position = Vector3(0, 0.0, -0.24)
	_head.add_child(_jaw)
	var j: MeshKit = MeshKit.new()
	j.box(Vector3(0, -0.02, -0.14), Vector3(0.15, 0.04, 0.27), paper.darkened(0.16))
	_jaw.add_child(_own(j))
	for s: float in [-1.0, 1.0]:
		var ear: Node3D = Node3D.new()
		ear.position = Vector3(s * 0.12, 0.24, -0.08)
		var e: MeshKit = MeshKit.new()
		e.sheet(Vector3(-0.06, 0, 0), Vector3(0.07, 0, 0.04), Vector3(s * 0.12, -0.22, 0.05), Vector3(s * 0.10, -0.24, -0.02), paper.darkened(0.12))
		e.sheet(Vector3(-0.03, 0.005, 0.0), Vector3(0.04, 0.005, 0.02), Vector3(s * 0.105, -0.12, 0.03), Vector3(s * 0.09, -0.12, 0.0), ink)
		ear.add_child(_own(e))
		_head.add_child(ear)
		_ears.append(ear)
	_grow_legs(paper, ink)
	_tail.position = Vector3(0, 0.33, 0.55)
	_trunk.add_child(_tail)
	var t: MeshKit = MeshKit.new()
	t.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.12, 0.2), Vector3(0, 0.34, 0.28), Vector3(0, 0.44, 0.18), Vector3(0, 0.34, 0.12)]), [0.05, 0.045, 0.04, 0.035, 0.03], 6, [paper.darkened(0.08)])
	_tail.add_child(_own(t))
	var p: MeshKit = MeshKit.new(8)
	KilnParts.newspaper(p, Vector2(1.7, 1.25))
	_page.add_child(_own(p))
	_page.visible = false
	add_child(_page)


func _print(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, side: float, ink: Color, part: int) -> void:
	## Lines of type that follow the fold, with one blurred headline.
	var out: Vector3 = Vector3(side * 0.012, 0.008, 0)
	for row: int in 5:
		var v0: float = 0.16 + row * 0.155
		var v1: float = v0 + (0.075 if row == 0 else 0.035)
		var u1: float = 0.92 - fposmod(row * 0.37 + part * 0.2, 0.3)
		var q: Array[Vector3] = []
		for uv: Vector2 in [Vector2(0.08, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(0.08, v1)]:
			q.append(a.lerp(b, uv.x).lerp(d.lerp(c, uv.x), uv.y) + out)
		k.sheet(q[0], q[1], q[2], q[3], ink if row == 0 else ink.lerp(Art.c("news"), 0.4))


func _grow_legs(paper: Color, ink: Color) -> void:
	## Four folded strips. A dog trots on diagonal pairs with a short moment in the air between them.
	legs = Legs.new()
	legs.upper = UPPER
	legs.lower = LOWER
	legs.reach = 0.56
	legs.duty = 0.44
	legs.slow_s = 0.62
	legs.quick_s = 0.34
	legs.lift = 0.17
	legs.slack = 0.13
	legs.shuffle_s = 0.16
	for i: int in 4:
		var s: float = -1.0 if i % 2 == 0 else 1.0
		var front: bool = i < 2
		legs.add(Vector3(s * 0.19, 0.06, -0.42 if front else 0.44), Vector3(s * 0.17, 0.0, -0.46 if front else 0.46), Vector3(0, 0, -1.0 if front else 1.0), [0.0, 0.5, 0.52, 0.02][i])
	var m: MeshKit = MeshKit.new(1)
	m.sheet(Vector3(-0.05, UPPER, 0.0), Vector3(0.05, UPPER, 0.05), Vector3(0.09, -0.05, 0.06), Vector3(-0.09, -0.05, -0.07), paper.darkened(0.06))
	m.sheet(Vector3(-0.05, UPPER, 0.0), Vector3(-0.09, -0.05, -0.07), Vector3(0.03, -0.05, -0.09), Vector3(0.05, UPPER, 0.05), paper.darkened(0.12))
	_upper = _many(m, 4)
	m = MeshKit.new(2)
	m.sheet(Vector3(-0.05, 0.0, -0.02), Vector3(0.05, 0.0, 0.04), Vector3(0.045, LOWER, 0.02), Vector3(-0.045, LOWER, -0.03), paper.darkened(0.12))
	m.sheet(Vector3(-0.05, 0.0, -0.02), Vector3(-0.045, LOWER, -0.03), Vector3(0.045, LOWER, 0.02), Vector3(0.05, 0.0, 0.04), paper.darkened(0.16))
	_lower = _many(m, 4)
	m = MeshKit.new(3)
	m.box(Vector3(0, 0.025, -0.05), Vector3(0.12, 0.05, 0.18), ink)
	_paws = _many(m, 4)


func pose(state: String, t: float, tell: float, speed: float, leap: float, delta: float) -> void:
	_clock += delta
	var calm: float = 0.0 if Settings.get_value("reduced_motion") else 1.0
	var breath: float = sin(_clock * 2.4)
	var gait: float = clampf(speed / 2.0, 0.0, 1.0) * float(state in ["APPROACH", "RETURN"])
	# Lowest while a pair of legs carries it, highest between two pairs.
	var bounce: float = -cos((legs.phase - 0.22) * TAU * 2.0) * 0.032 * gait
	var want: Dictionary = {"y": STAND + 0.008 * breath, "tip": clampf(-push.z * 0.008, -0.16, 0.16), "head": 0.03 * breath, "air": 0.0}
	var quick: float = 20.0
	var ears: float = 0.08 * breath
	var wag: float = 0.35 * sin(_clock * 3.0)
	match state:
		"IDLE": want["head"] = -0.45 + 0.1 * sin(_clock * 1.3) + 0.12 * maxf(sin(_clock * 0.37), 0.0) * sin(_clock * 9.0)
		"NOTICE":
			want.merge({"head": 0.3, "jaw": 0.25, "y": STAND + 0.03, "tip": 0.04}, true)
			ears = 0.5
			wag = 0.5 * sin(_clock * 12.0)
		"TELL":
			# Front down, haunches up, quivering: the oldest invitation to jump out of the way there is.
			var f: float = smoothstep(0.0, 0.40, t / tell)
			var coil: float = smoothstep(0.75, 1.0, t / tell)
			want.merge({"y": STAND - 0.15 * f - 0.07 * coil, "tip": -0.36 * f + 0.12 * coil, "head": 0.62 * f, "jaw": 0.12 * f}, true)
			ears = -0.9 * f
			wag = 0.6 * sin(_clock * 13.0)
			quick = 26.0
		"ACT":
			# Hind legs throw it up, the body stretches out, and the front paws reach for the page.
			want.merge({"y": STAND + 1.05 * sin(leap * PI), "tip": lerpf(0.62, -0.42, smoothstep(0.1, 0.95, leap)), "head": lerpf(-0.2, 0.3, leap), "jaw": 0.8, "air": 1.0, "long": 1.08, "thin": 0.95}, true)
			ears = -1.1
			quick = 60.0
		"EXPOSED":
			# Splat. It tries to peel one corner after another off the floor.
			want.merge({"y": 0.20, "wide": 1.35, "thin": 0.5, "long": 1.2, "head": -0.3 + 0.8 * maxf(sin(t * 5.0), 0.0), "tip": 0.05 * maxf(sin(t * 5.0), 0.0), "air": 1.0}, true)
			ears = -0.3 + 0.3 * sin(t * 5.0)
			quick = 34.0 if t < 0.4 else 20.0
		"RELEASED": _unfold(t, want)
	_p.to(want, quick, delta, 0.62 if state == "EXPOSED" and t < 0.6 else 1.0)
	var q: Dictionary = _p.x
	var lean: Vector3 = _sway.to(Vector3(legs.load_at.x * 0.10, bounce, 0.0), 26.0, delta)
	_trunk.position = Vector3(lean.x + (sin(t * 46.0) * 0.012 * calm * smoothstep(0.0, 0.45, t / tell) if state == "TELL" else 0.0), float(q["y"]) + lean.y, 0.0)
	_trunk.scale = Vector3(q["wide"], maxf(q["thin"], 0.02), q["long"])
	# It leans into its circle, and the hips swing against the shoulders.
	_tilt.to(clampf(turning * speed * 0.035, -0.22, 0.22), 9.0, delta)
	_trunk.rotation = Vector3(float(q["tip"]) + 0.03 * sin(legs.phase * TAU * 2.0) * gait, 0.05 * sin(legs.phase * TAU) * gait, _tilt.x - lean.x * 0.9)
	# The head stays level while the body works under it, and looks where it is about to go.
	_look.to(clampf(turning * 0.12, -0.5, 0.5), 10.0, delta)
	_head.position.y = 0.30 - lean.y * 0.7
	_head.rotation = Vector3(float(q["head"]) - _trunk.rotation.x * 0.6, _look.x - _trunk.rotation.y, -_trunk.rotation.z * 0.7)
	_jaw.rotation.x = -float(q["jaw"])
	for i: int in 2:
		var flop: float = ears - _p.speed("y") * 0.22 - _p.speed("head") * 0.05 - lean.y * 5.0 + clampf(push.z * 0.02, -0.5, 0.5)
		_ears[i].rotation.x = clampf(_ear[i].to(flop, 19.0 + i * 1.5, delta, 0.28), -1.5, 1.3)
	_wag.to(wag * maxf(calm, 0.4) - turning * 0.12, 24.0, delta, 0.5)
	_tail.rotation = Vector3(clampf(-_p.speed("y") * 0.10, -0.7, 0.7), _wag.x, 0.0)
	_lay_legs(state, t, leap, delta)


func _unfold(t: float, want: Dictionary) -> void:
	var f: float = smoothstep(0.0, 0.9, t)
	want.merge({"y": lerpf(0.4, 0.03, f), "wide": lerpf(1.3, 2.0, f), "thin": lerpf(0.5, 0.02, f), "long": lerpf(1.2, 0.8, f), "air": 1.0}, true)
	_page.visible = true
	_page.scale = Vector3(maxf(f, 0.02), 1.0, maxf(f, 0.02))
	_page.position = Vector3(0, 0.06 + 0.5 * sin(f * PI), 0)
	_page.rotation = Vector3(0.4 * sin(f * PI), 0.5 * f, 0)
	_trunk.visible = f < 0.85


func _lay_legs(state: String, t: float, leap: float, delta: float) -> void:
	legs.flight = clampf(_p.x["air"], 0.0, 1.0)
	var flat: float = 0.0 if state in ["ACT", "APPROACH"] else 1.0
	for i: int in 4:
		var s: float = -1.0 if i % 2 == 0 else 1.0
		var goal: Vector3
		if state != "ACT":
			# All four stuck out flat on the wet paper. One at a time comes unstuck.
			var peel: float = maxf(sin(t * 9.0 + i * 1.7), 0.0) * 0.14 * float(state == "EXPOSED")
			var out: float = 0.6 if state == "RELEASED" and t > 0.5 else 1.0
			goal = Vector3(s * (0.44 - 0.2 * peel), peel, (-0.98 if i < 2 else 1.0) * out)
		else:
			# Tucked at the top of the leap, then the front reaches down and out.
			var reach_out: float = smoothstep(0.35, 0.95, leap)
			var push_off: float = 1.0 - smoothstep(0.0, 0.45, leap)
			var under: Vector3 = Vector3(s * 0.16, _trunk.position.y - 0.36, -0.42 if i < 2 else 0.40)
			under += Vector3(0, 0.02 - 0.16 * reach_out, -0.42 * reach_out) if i < 2 else Vector3(0, -0.20 * push_off, 0.45 * push_off - 0.22 * reach_out)
			goal = under
		legs.hang[i] = legs.hang[i].lerp(goal, 1.0 - exp(-45.0 * delta)) if legs.flight > 0.02 else goal
	_step_legs(_trunk.transform, delta)
	var shown: float = 1.0 if _trunk.visible else 0.001
	for i: int in 4:
		_upper.set_instance_transform(i, Legs.bone(legs.hip[i], legs.knee[i], UPPER, shown))
		_lower.set_instance_transform(i, Legs.bone(legs.knee[i], legs.foot[i], LOWER, shown))
		_paws.set_instance_transform(i, _flat_foot(i, (0.7 - leap * 0.5) * (1.0 - flat) * legs.flight).scaled_local(Vector3.ONE * shown))
