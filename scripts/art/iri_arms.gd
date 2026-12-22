class_name IriArms
extends Node3D
## The three weapons and the flask. Each is built once with its grip at the origin and its working end along +Y.

## Where the trail starts and ends along each weapon.
const REACH: Dictionary = {"shuttle": [0.14, 0.62], "needles": [0.16, 0.80], "spool": [0.42, 0.90]}

var rig: HumanRig
var held: Dictionary = {}
var trails: Array[SwingTrail] = [SwingTrail.new(), SwingTrail.new()]
## 0 is put away, 1 is in hand.
var drawn: float = 0.0
var _shown: String = ""
var _pop: float = 1.0


func _init(r: HumanRig) -> void:
	rig = r
	var mat: ShaderMaterial = Art.shader("figure")
	held["shuttle"] = [_from(_shuttle().mesh(mat))]
	var needle: ArrayMesh = _needle().mesh(mat)
	held["needles"] = [_from(needle), _from(needle)]
	held["spool"] = [_from(_great_spool().mesh(mat))]
	held["flask"] = [_from(_flask().mesh(mat))]
	for t: SwingTrail in trails:
		add_child(t)


func _from(m: ArrayMesh) -> MeshInstance3D:
	var n: MeshInstance3D = MeshInstance3D.new()
	n.mesh = m
	n.visible = false
	add_child(n)
	return n


func swap_pop() -> void:
	_pop = 0.0


func tick(id: String, want_drawn: bool, slicing: bool, drinking: bool, hidden: bool, delta: float) -> void:
	if id != _shown:
		_shown = id
		_pop = 0.0
	_pop = move_toward(_pop, 1.0, delta / 0.20)
	drawn = move_toward(drawn, 1.0 if want_drawn else 0.0, delta / (0.07 if want_drawn else 0.22))
	var size: float = 1.0 if _pop >= 1.0 else maxf(_spring(_pop), 0.02)
	for key: String in held:
		for n: MeshInstance3D in held[key]:
			n.visible = (key == id and not hidden) or (key == "flask" and drinking)
	var hands: Array[Transform3D] = [rig.palm_r, rig.palm_l]
	var ease_in: float = smoothstep(0.0, 1.0, drawn)
	for i: int in held[id].size():
		var now: Transform3D = hands[i]
		if drawn < 1.0 and id != "spool":
			var home: Transform3D = _sheath(id, i)
			now = Transform3D(Basis(home.basis.get_rotation_quaternion().slerp(now.basis.get_rotation_quaternion(), ease_in)), home.origin.lerp(now.origin, ease_in))
		held[id][i].transform = now.scaled_local(Vector3.ONE * size)
	if drinking:
		held["flask"][0].transform = rig.palm_r
	var world: Transform3D = (get_parent() as Node3D).global_transform
	for i: int in 2:
		var hand: Transform3D = world * hands[i]
		trails[i].feed(hand * Vector3(0, REACH[id][0], 0), hand * Vector3(0, REACH[id][1], 0), slicing and i < held[id].size(), delta)


static func _spring(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0) * cos(t * 7.0)


func _sheath(id: String, i: int) -> Transform3D:
	## Where a weapon hangs when it is not in hand: on the right hip.
	var hip: Transform3D = rig.bone_at(HumanRig.HIPS)
	if id == "shuttle":
		return hip * Transform3D(Basis.from_euler(Vector3(PI - 0.45, 0.2, 0.10)), Vector3(0.198, 0.115, -0.035))
	return hip * Transform3D(Basis.from_euler(Vector3(PI - 0.55 - i * 0.16, 0, 0.13)), Vector3(0.200 + i * 0.022, 0.11, -0.06 + i * 0.03))


# Shapes

func _shuttle() -> SkinKit:
	var k: SkinKit = SkinKit.new()
	var brass: Color = Art.c("brass").lightened(0.10)
	var dark: Color = Art.c("brass_dark")
	k.gloss = 0.15
	_wrap(k, -0.085, 0.085, 0.0165, Art.c("leather"))
	k.gloss = 0.85
	k.ball(Vector3(0, -0.105, 0), Vector3(0.024, 0.024, 0.024), brass, 10, 6)
	# The body of a weaver's shuttle: a boat, blunt at both ends.
	var rows: Array = []
	var cols: Array = []
	for q: Array in [[0.080, 0.020, 0.018], [0.095, 0.034, 0.024], [0.108, 0.030, 0.021], [0.150, 0.044, 0.026], [0.220, 0.057, 0.030], [0.300, 0.063, 0.032], [0.380, 0.061, 0.031], [0.460, 0.052, 0.029], [0.530, 0.037, 0.025], [0.545, 0.040, 0.028], [0.590, 0.032, 0.025], [0.615, 0.018, 0.016]]:
		rows.append(SkinKit.oval(Vector3(0, q[0], 0), Vector3(q[1], 0, 0), Vector3(0, 0, -q[2]), 12, 0.85))
		cols.append(dark if q[0] == 0.108 or q[0] == 0.530 else brass)
	rows.append(PackedVector3Array([Vector3(0, 0.622, 0)]))
	cols.append(brass.lightened(0.15))
	k.loft(rows, cols)
	# The slot with its bobbin of teal thread, on both faces.
	k.gloss = 0.0
	for s: float in [-1.0, 1.0]:
		var slot: PackedVector3Array = []
		for j: int in 14:
			var a: float = TAU * j / 14.0
			slot.append(Vector3(cos(a) * 0.030 * s, 0.310 + sin(a) * 0.115, s * 0.0335))
		k.fan(slot, dark.darkened(0.6))
		k.tube(PackedVector3Array([Vector3(0, 0.225, s * 0.026), Vector3(0, 0.25, s * 0.026), Vector3(0, 0.31, s * 0.026), Vector3(0, 0.37, s * 0.026), Vector3(0, 0.395, s * 0.026)]), [0.008, 0.016, 0.019, 0.016, 0.008], 8, [Art.c("teal_light")])
	return k


func _wrap(k: SkinKit, from: float, to: float, r: float, col: Color) -> void:
	var pts: PackedVector3Array = []
	var radii: Array = []
	var cols: Array = []
	var n: int = 8
	for i: int in n + 1:
		pts.append(Vector3(0, lerpf(from, to, float(i) / n), 0))
		radii.append(r * (1.0 if i % 2 == 0 else 1.13))
		cols.append(col if i % 2 == 0 else col.lightened(0.12))
	k.tube(pts, radii, 7, cols, true, true, 0.85, Vector3.RIGHT)


func _needle() -> SkinKit:
	var k: SkinKit = SkinKit.new()
	var steel: Color = Art.c("steel").lightened(0.28)
	k.gloss = 0.1
	_wrap(k, -0.075, 0.080, 0.0135, Art.c("teal"))
	k.gloss = 0.9
	k.lathe(Vector3.ZERO, Basis.IDENTITY, PackedVector2Array([Vector2(0.012, 0.080), Vector2(0.024, 0.086), Vector2(0.024, 0.094), Vector2(0.012, 0.102)]), 10, [Art.c("brass").lightened(0.1)])
	# A sailmaker's point that swells before it narrows.
	k.tube(PackedVector3Array([Vector3(0, 0.095, 0), Vector3(0, 0.30, 0), Vector3(0, 0.52, 0), Vector3(0, 0.66, 0), Vector3(0, 0.82, 0)]), [0.0095, 0.0095, 0.0135, 0.0125, 0.0015], 6, [steel, steel, steel, steel.lightened(0.2), Art.c("pearl")])
	# The eye, with a tail of cream thread.
	var ring: Array = []
	for i: int in 11:
		var a: float = TAU * i / 10.0
		var out: Vector3 = Vector3(sin(a) * 0.8, -cos(a) * 1.25, 0)
		ring.append(SkinKit.oval(Vector3(0, -0.112, 0) + out * 0.026, out.normalized() * 0.0062, Vector3(0, 0, 0.0062), 5))
	k.loft(ring, [steel])
	k.gloss = 0.0
	k.tube(PackedVector3Array([Vector3(0, -0.132, 0.010), Vector3(0.004, -0.150, -0.006), Vector3(-0.004, -0.180, -0.014), Vector3(0.008, -0.225, -0.008)]), [0.0045, 0.0045, 0.004, 0.0015], 5, [Art.c("cream")])
	return k


func _great_spool() -> SkinKit:
	var k: SkinKit = SkinKit.new()
	var wood: Color = Art.c("wood_light")
	var dark: Color = Art.c("wood")
	var brass: Color = Art.c("brass").lightened(0.10)
	k.gloss = 0.12
	k.tube(PackedVector3Array([Vector3(0, -0.46, 0), Vector3(0, -0.40, 0), Vector3(0, 0.0, 0), Vector3(0, 0.50, 0), Vector3(0, 0.92, 0)]), [0.022, 0.0185, 0.0175, 0.019, 0.021], 8, [dark, dark, dark, dark.lightened(0.05)])
	_wrap(k, -0.40, -0.18, 0.0205, Art.c("leather"))
	_wrap(k, -0.09, 0.10, 0.0205, Art.c("leather"))
	k.gloss = 0.85
	k.ball(Vector3(0, -0.485, 0), Vector3(0.030, 0.034, 0.030), brass, 10, 6)
	k.lathe(Vector3(0, 0.505, 0), Basis.IDENTITY, PackedVector2Array([Vector2(0.021, 0), Vector2(0.032, 0.010), Vector2(0.032, 0.040), Vector2(0.024, 0.052)]), 10, [brass])
	# The reel is the hammer head. It lies across the pole, along the swing.
	var at: Vector3 = Vector3(0, 0.715, 0)
	var turn: Basis = Basis(Vector3.BACK, -PI / 2.0)
	k.gloss = 0.0
	var a: Color = Art.c("cream").darkened(0.05)
	var b: Color = Art.c("teal_light")
	k.lathe(at, turn, PackedVector2Array([Vector2(0.118, -0.150), Vector2(0.134, -0.125), Vector2(0.126, -0.100), Vector2(0.138, -0.072), Vector2(0.128, -0.046), Vector2(0.139, -0.018), Vector2(0.139, 0.018), Vector2(0.128, 0.046), Vector2(0.138, 0.072), Vector2(0.126, 0.100), Vector2(0.134, 0.125), Vector2(0.118, 0.150)]), 16, [a, a, a.darkened(0.2), a, b.darkened(0.2), b, b, b.darkened(0.2), a, a.darkened(0.2), a, a])
	for s: float in [-1.0, 1.0]:
		var t: Basis = turn if s > 0.0 else Basis(Vector3.BACK, PI / 2.0)
		k.gloss = 0.12
		k.lathe(at, t, PackedVector2Array([Vector2(0.115, 0.135), Vector2(0.182, 0.148), Vector2(0.186, 0.160), Vector2(0.186, 0.182)]), 18, [wood.darkened(0.2), wood, wood, wood])
		k.gloss = 0.85
		k.lathe(at, t, PackedVector2Array([Vector2(0.184, 0.180), Vector2(0.192, 0.186), Vector2(0.192, 0.206), Vector2(0.176, 0.214), Vector2(0.150, 0.212)]), 18, [brass, brass, brass, brass.lightened(0.1), brass.darkened(0.2)])
		k.gloss = 0.12
		k.lathe(at, t, PackedVector2Array([Vector2(0.152, 0.206), Vector2(0.060, 0.204), Vector2(0.058, 0.214)]), 16, [wood, wood.darkened(0.12), dark])
		k.gloss = 0.85
		k.lathe(at, t, PackedVector2Array([Vector2(0.060, 0.204), Vector2(0.058, 0.226), Vector2(0.040, 0.236), Vector2(0.0, 0.240)]), 12, [brass])
	return k


func _flask() -> SkinKit:
	var k: SkinKit = SkinKit.new()
	k.gloss = 0.8
	var c: Color = Art.c("brass").lightened(0.1)
	var t: Color = Art.c("teal")
	k.lathe(Vector3.ZERO, Basis.IDENTITY, PackedVector2Array([Vector2(0.0, -0.055), Vector2(0.034, -0.052), Vector2(0.042, -0.02), Vector2(0.038, 0.025), Vector2(0.016, 0.052), Vector2(0.014, 0.075), Vector2(0.018, 0.078), Vector2(0.018, 0.088), Vector2(0.0, 0.090)]), 10, [c, c, t, t, c])
	return k
