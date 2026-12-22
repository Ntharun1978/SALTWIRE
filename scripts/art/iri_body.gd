class_name IriBody
extends RefCounted
## Iri's figure and clothes: teal courier jacket over a cream shirt, ink trousers, strapped boots, satchel and spool.

const TORSO: Array = [
	[0.800, 0.128, 0.086, 0.098], [0.840, 0.143, 0.095, 0.110], [0.880, 0.142, 0.094, 0.106], [0.920, 0.129, 0.088, 0.092],
	[0.965, 0.114, 0.081, 0.078], [1.005, 0.110, 0.079, 0.074], [1.050, 0.115, 0.084, 0.077], [1.095, 0.123, 0.097, 0.083],
	[1.135, 0.129, 0.109, 0.087], [1.170, 0.133, 0.104, 0.089], [1.205, 0.137, 0.088, 0.086], [1.235, 0.128, 0.072, 0.078],
	[1.262, 0.100, 0.058, 0.066], [1.285, 0.068, 0.047, 0.054], [1.310, 0.046, 0.041, 0.043]]

var kit: SkinKit = SkinKit.new()
var rig: HumanRig = HumanRig.make()
var part: HumanParts
var skin: Color = Art.c("skin")
var ink: Color = Art.c("ink")
var teal: Color = Art.c("teal")
var cream: Color = Art.c("cream").darkened(0.08)
var hide: Color = Art.c("leather")
var tan: Color = Art.c("leather_light")
var brass: Color = Art.c("brass")


func build() -> HumanRig:
	part = HumanParts.new(kit, rig)
	for step: Callable in [_head, _torso, _leg.bind(0), _leg.bind(1), _boot.bind(0), _boot.bind(1), _arm.bind(0), _arm.bind(1), _belt, _satchel, _spool, _cowl]:
		var before: int = kit.triangles()
		step.call()
		if OS.has_environment("COUNT_TRIS"):
			print(step.get_method(), " ", kit.triangles() - before)
	return rig


func _head() -> void:
	kit.bone = HumanRig.NECK
	kit.gloss = 0.10
	kit.weigh = func(p: Vector3) -> PackedFloat32Array:
		var a: float = smoothstep(1.305, 1.37, p.y)
		return PackedFloat32Array([HumanRig.NECK, 1.0 - a, HumanRig.HEAD, a])
	kit.loft([HumanParts.ring([1.270, 0.052, 0.046, 0.050, 0.006], 12), HumanParts.ring([1.310, 0.0370, 0.036, 0.040, 0.006], 12), HumanParts.ring([1.345, 0.0360, 0.034, 0.041, 0.004], 12), HumanParts.ring([1.40, 0.041, 0.030, 0.052, 0.002], 12)], [skin, skin, skin.darkened(0.12), skin.darkened(0.22)])
	kit.weigh = Callable()
	kit.bone = HumanRig.HEAD
	var head: HumanHead = HumanHead.new(kit, rig.rest[HumanRig.HEAD], {
		"skin": skin, "lip": Art.c("lip"), "iris": Art.c("iris"), "hair": Art.c("hair"),
		"lips": 1.2, "smile": 1.3, "blush": 1.3, "eye": 1.18, "eye_open": 1.06, "lash": 1.1, "jaw": 1.0, "brow": 1.15, "mouth": 1.15, "nose": 1.15})
	head.build()
	head.ears()
	head.eyes(HumanRig.EYES, HumanRig.GAZE, HumanRig.BROWS)
	head.mouth(HumanRig.MOUTH)
	kit.bone = HumanRig.HEAD
	IriHair.new(kit, rig, head).build()


func _torso() -> void:
	var cols: Array = [ink, ink, ink]
	for i: int in range(3, TORSO.size()):
		cols.append(teal)
	part.torso(TORSO, cols, 18)
	# Jacket skirt: short in front, longer behind, with a cream hem.
	var t: Color = teal
	part.skirt([[0.985, 0.119, 0.088, 0.086], [0.930, 0.143, 0.103, 0.110], [0.870, 0.163, 0.119, 0.133], [0.790, 0.176, 0.131, 0.149], [0.752, 0.181, 0.137, 0.156], [0.750, 0.183, 0.139, 0.158], [0.728, 0.185, 0.141, 0.160]], [t, t, t, t.darkened(0.06), t.darkened(0.06), cream, cream], 20, 0.62, ink.darkened(0.2), 0.022, 0.085)
	# Front placket, piping and two brass buttons.
	part.strap(TORSO, [[90, 1.255], [90, 1.20], [90, 1.14], [90, 1.08], [90, 1.02], [90, 0.985]], 0.020, 0.0035, cream, false, 0.002)
	kit.gloss = 0.8
	for y: float in [1.165, 1.115, 1.065]:
		var p: Vector3 = HumanParts.around(HumanParts.station_at(TORSO, y), deg_to_rad(90.0), 0.0075)
		kit.weigh = part.weigh_torso
		kit.ball(p, Vector3(0.0065, 0.0065, 0.004), brass.lightened(0.15), 6, 4)
		kit.weigh = Callable()
	kit.gloss = 0.0


func _leg(s: int) -> void:
	var c: Color = ink
	var d: Color = ink.darkened(0.14)
	part.leg(s, [[0.900, 0.058, 0.076, 0.0, 0.004], [0.850, 0.076, 0.092, 0.0, 0.006], [0.790, 0.082, 0.093, -0.002, 0.004], [0.720, 0.079, 0.086, 0.0, 0.0], [0.640, 0.072, 0.077, 0.001, -0.002], [0.560, 0.065, 0.070, 0.0, -0.004], [0.500, 0.0605, 0.066, 0.0, -0.005], [0.455, 0.0590, 0.065, 0.0, -0.004], [0.410, 0.0590, 0.063, 0.0, 0.0], [0.360, 0.0610, 0.066, 0.0, 0.005], [0.310, 0.0650, 0.071, 0.0, 0.008], [0.278, 0.0640, 0.070, 0.0, 0.009], [0.262, 0.050, 0.056, 0.0, 0.010]], [c, c, c, c, c, c, d, c, d, c, c, d, d], 10)


func _boot(s: int) -> void:
	part.leg(s, [[0.288, 0.062, 0.068, 0.0, 0.010], [0.302, 0.0705, 0.0765, 0.0, 0.010], [0.284, 0.0725, 0.0785, 0.0, 0.010], [0.258, 0.069, 0.075, 0.0, 0.010], [0.250, 0.056, 0.063, 0.0, 0.010], [0.200, 0.0510, 0.058, 0.0, 0.009], [0.150, 0.0455, 0.051, 0.0, 0.006], [0.110, 0.0425, 0.049, 0.0, 0.003], [0.080, 0.0400, 0.050, 0.0, 0.004]], [tan.darkened(0.2), tan, tan, tan.darkened(0.12), hide, hide, hide, hide, hide], 12)
	part.shoe(s, hide, Art.c("wood_dark").darkened(0.2))
	# Three straps, as on the sandals she used to wear, each with a brass buckle.
	var at: Vector3 = rig.rest[HumanRig.THIGH_L if s == 0 else HumanRig.THIGH_R]
	for q: Array in [[0.205, 0.0535, 0.0605, 0.009, 0.05], [0.150, 0.0485, 0.054, 0.006, -0.05]]:
		var pts: PackedVector3Array = []
		var outs: PackedVector3Array = []
		for j: int in 12:
			var a: float = TAU * j / 12.0
			pts.append(Vector3(at.x + cos(a) * q[1], q[0] + sin(a) * q[4] * 0.22, q[3] + sin(a) * q[2]))
			outs.append(Vector3(cos(a), 0, sin(a)))
		kit.weigh = part.weigh_leg(s)
		kit.band(pts, outs, 0.020, 0.0045, tan, true)
		kit.gloss = 0.8
		kit.slab(Vector3(at.x + HumanParts.side(s) * (q[1] + 0.004), q[0], q[3]), Basis.IDENTITY, Vector3(0.007, 0.024, 0.020), brass, 0.3)
		kit.gloss = 0.0
		kit.weigh = Callable()
	kit.bone = HumanRig.FOOT_L if s == 0 else HumanRig.FOOT_R
	var pts: PackedVector3Array = []
	var outs: PackedVector3Array = []
	for j: int in 9:
		var a: float = PI * j / 8.0
		pts.append(Vector3(at.x + cos(a) * 0.0425, 0.020 + pow(sin(a), 0.72) * 0.079, -0.052 - sin(a) * 0.004))
		outs.append(Vector3(cos(a), sin(a), -0.25))
	kit.band(pts, outs, 0.020, 0.004, tan)


func _arm(s: int) -> void:
	var shade: Color = cream.darkened(0.10)
	# Cream sleeve, full at the shoulder and gathered above the elbow.
	part.arm(s, [[-0.062, 0.022, 0.030, -0.004], [-0.030, 0.043, 0.049, -0.003], [0.010, 0.0475, 0.053, 0.0], [0.060, 0.0450, 0.049, 0.0], [0.115, 0.0465, 0.049, 0.0], [0.160, 0.0510, 0.053, 0.0], [0.190, 0.0510, 0.053, 0.0], [0.203, 0.0400, 0.042, 0.0]], [cream, cream, cream, shade, cream, cream, shade, shade], 12)
	part.arm(s, [[0.194, 0.0420, 0.0440], [0.198, 0.0455, 0.0475], [0.218, 0.0455, 0.0475], [0.223, 0.0410, 0.0430]], [teal, teal, teal, teal.darkened(0.3)], 12)
	# Bare forearm, wrapped wrist.
	kit.gloss = 0.10
	part.arm(s, [[0.170, 0.034, 0.036], [0.225, 0.0350, 0.0370], [0.262, 0.0355, 0.0370], [0.310, 0.0325, 0.0335], [0.350, 0.0280, 0.0290], [0.440, 0.0225, 0.0240]], [skin], 10)
	kit.gloss = 0.0
	var w: Array = []
	var tones: Array = []
	for i: int in 6:
		var t: float = 0.335 + i * 0.0195
		var r: float = lerpf(0.0335, 0.0275, i / 5.0)
		w.append([t, r + (0.0018 if i % 2 == 1 else 0.0), r + 0.001 + (0.0018 if i % 2 == 1 else 0.0)])
		tones.append(hide if i % 2 == 0 else hide.lightened(0.10))
	part.arm(s, w, tones, 10)
	part.hand(s, skin, hide)
	if s == 0:
		# Teo's thread, tied around her finger.
		kit.bone = HumanRig.KNUCKLE_L
		var d: Vector3 = part.f[0]
		var at: Vector3 = rig.rest[HumanRig.HAND_L] + d * 0.101 + Vector3(0, 0, 0.0095)
		var side: Vector3 = Vector3(0, 0, 1)
		var rows: Array = []
		for i: int in 3:
			rows.append(SkinKit.oval(at + d * (i - 1) * 0.004, side * (0.0112 if i == 1 else 0.0098), d.cross(side) * (0.0112 if i == 1 else 0.0098), 7))
		kit.loft(rows, [Art.c("teo_thread")])


func _belt() -> void:
	var loop: Array = []
	for i: int in 18:
		loop.append([i * 20.0, 0.985])
	part.strap(TORSO, loop, 0.042, 0.007, hide, true, 0.012)
	kit.weigh = part.weigh_torso
	kit.gloss = 0.85
	kit.slab(HumanParts.around(HumanParts.station_at(TORSO, 0.985), deg_to_rad(90.0), 0.021), Basis.IDENTITY, Vector3(0.046, 0.050, 0.010), brass.lightened(0.08), 0.35)
	kit.gloss = 0.0
	kit.slab(HumanParts.around(HumanParts.station_at(TORSO, 0.985), deg_to_rad(90.0), 0.0265), Basis.IDENTITY, Vector3(0.026, 0.028, 0.004), hide.darkened(0.3), 0.3)
	kit.weigh = Callable()
	# Satchel strap from the right shoulder to the left hip, front and back.
	part.strap(TORSO, [[44, 1.262], [58, 1.225], [74, 1.175], [92, 1.125], [112, 1.075], [134, 1.030], [160, 0.992]], 0.028, 0.0055, tan, false, 0.006)
	part.strap(TORSO, [[180, 0.985], [205, 1.02], [232, 1.07], [260, 1.13], [286, 1.19], [312, 1.24], [330, 1.262]], 0.028, 0.0055, tan, false, 0.006)


func _satchel() -> void:
	# Square cream courier bag on the left hip. It swings on its own bone.
	kit.bone = HumanRig.SIDE
	var at: Vector3 = Vector3(-0.212, 0.835, 0.030)
	var turn: Basis = Basis.from_euler(Vector3(0, 0.12, -0.10))
	var linen: Color = Art.c("linen")
	kit.slab(at, turn, Vector3(0.062, 0.165, 0.200), linen.darkened(0.10), 0.35)
	kit.slab(at + turn * Vector3(-0.030, 0.030, 0), turn, Vector3(0.018, 0.120, 0.208), linen, 0.45)
	kit.slab(at + turn * Vector3(-0.002, 0.084, 0), turn, Vector3(0.070, 0.016, 0.208), linen, 0.45)
	for z: float in [-0.058, 0.058]:
		kit.slab(at + turn * Vector3(-0.041, 0.022, z), turn, Vector3(0.006, 0.120, 0.022), tan, 0.35)
		kit.gloss = 0.85
		kit.slab(at + turn * Vector3(-0.045, -0.024, z), turn, Vector3(0.007, 0.022, 0.028), brass, 0.35)
		kit.gloss = 0.0
	# A stamp on the flap: a teal wave in a ring.
	kit.lathe(at + turn * Vector3(-0.0395, 0.034, 0), turn * Basis(Vector3(0, 0, 1), PI / 2.0), PackedVector2Array([Vector2(0.024, 0.0), Vector2(0.024, 0.0022), Vector2(0.018, 0.0022), Vector2(0.018, 0.0)]), 12, [teal])
	for z: float in [-0.085, 0.085]:
		kit.tube(PackedVector3Array([Vector3(-0.118, 0.990, z * 0.35), Vector3(-0.160, 0.955, 0.012 + z * 0.7), at + turn * Vector3(0.0, 0.080, z)]), [0.012], 5, [tan], false, false, 0.35, Vector3(0, 0, 1))


func _spool() -> void:
	# The big brass reel between her shoulders, wound with cream thread. It spins on its own bone before a throw.
	var at: Vector3 = rig.rest[HumanRig.SPOOL]
	var turn: Basis = Basis(Vector3.RIGHT, PI / 2.0)
	var light: Color = brass.lightened(0.12)
	var dark: Color = Art.c("brass_dark")
	kit.bone = HumanRig.SPOOL
	var r: float = 0.128
	kit.gloss = 0.0
	var thread: Color = Art.c("cream").darkened(0.06)
	kit.lathe(at, turn, PackedVector2Array([Vector2(r * 0.74, -0.028), Vector2(r * 0.80, -0.020), Vector2(r * 0.76, -0.010), Vector2(r * 0.82, 0.0), Vector2(r * 0.76, 0.010), Vector2(r * 0.80, 0.020), Vector2(r * 0.74, 0.028)]), 14, [thread, thread, thread.darkened(0.25)])
	kit.gloss = 0.85
	for q: float in [-1.0, 1.0]:
		var z: float = 0.030 * q
		# A flange with a rolled rim.
		var p: PackedVector2Array = [Vector2(r * 0.80, z - 0.002), Vector2(r * 0.97, z - 0.004), Vector2(r, z), Vector2(r * 0.97, z + 0.006), Vector2(r * 0.86, z + 0.003), Vector2(r * 0.80, z + 0.002)]
		kit.lathe(at, turn, p, 18, [light, light, light, light, brass, dark])
	# Six spokes, a hub and a crank peg on the outside.
	for i: int in 6:
		var a: float = TAU * i / 6.0
		var d: Vector3 = Vector3(cos(a), sin(a), 0)
		kit.slab(at + d * r * 0.52 + Vector3(0, 0, 0.031), Basis(d, d.rotated(Vector3.BACK, PI / 2.0), Vector3.BACK), Vector3(r * 0.66, 0.017, 0.009), light, 0.3)
	kit.gloss = 0.0
	kit.lathe(at, turn, PackedVector2Array([Vector2(r * 0.80, 0.0245), Vector2(0.0, 0.0250)]), 16, [dark.darkened(0.45)])
	kit.gloss = 0.85
	kit.lathe(at, turn, PackedVector2Array([Vector2(0.034, 0.028), Vector2(0.034, 0.040), Vector2(0.027, 0.046), Vector2(0.012, 0.048), Vector2(0.0, 0.050)]), 12, [light, light, brass, dark, light])
	kit.cyl_peg(at + Vector3(r * 0.55, 0, 0.034), 0.009, 0.022, light)
	kit.gloss = 0.0
	# The leather cradle that holds it.
	kit.bone = HumanRig.CHEST
	kit.slab(at + Vector3(0, 0, -0.050), Basis.IDENTITY, Vector3(0.120, 0.150, 0.026), hide, 0.4)


func _cowl() -> void:
	# The rolled collar of the cape.
	var red: Color = Art.vermilion()
	kit.weigh = func(p: Vector3) -> PackedFloat32Array:
		var a: float = smoothstep(1.27, 1.34, p.y) * 0.6
		return PackedFloat32Array([HumanRig.CHEST, 1.0 - a, HumanRig.NECK, a])
	var rows: Array = []
	var tones: Array = []
	var cut: Array = [[1.216, 0.128, 0.092, 0.098, 0.006], [1.236, 0.134, 0.098, 0.102, 0.006], [1.262, 0.116, 0.092, 0.096, 0.008], [1.290, 0.088, 0.078, 0.084, 0.008], [1.314, 0.077, 0.070, 0.078, 0.008], [1.330, 0.068, 0.060, 0.070, 0.008], [1.322, 0.056, 0.048, 0.058, 0.008], [1.300, 0.046, 0.040, 0.046, 0.008]]
	for i: int in cut.size():
		var row: PackedVector3Array = []
		for j: int in 20:
			var a: float = TAU * j / 20.0
			var p: Vector3 = HumanParts.around(cut[i], a)
			# Uneven folds, lower at the throat.
			var dip: float = maxf(sin(a), 0.0)
			p.y -= dip * dip * (0.030 if i < 4 else 0.024)
			var fold: float = 1.0 + 0.030 * sin(a * 3.0 + i * 1.3) + 0.018 * sin(a * 5.0 - i * 0.7)
			row.append(Vector3(p.x * fold, p.y, p.z * fold))
		rows.append(row)
		tones.append(red.darkened([0.18, 0.0, 0.0, 0.10, 0.0, 0.0, 0.25, 0.4][i]))
	kit.loft(rows, tones)
	kit.weigh = Callable()
	# Brass clasp at the throat.
	kit.bone = HumanRig.CHEST
	kit.gloss = 0.85
	kit.lathe(Vector3(0.0, 1.212, -0.103), Basis(Vector3.RIGHT, -PI / 2.0 - 0.25), PackedVector2Array([Vector2(0.021, -0.004), Vector2(0.022, 0.002), Vector2(0.017, 0.006), Vector2(0.008, 0.007), Vector2(0.0, 0.010)]), 12, [brass, brass.lightened(0.2), brass, Art.c("brass_dark"), brass.lightened(0.2)])
	kit.gloss = 0.0
