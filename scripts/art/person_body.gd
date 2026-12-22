class_name PersonBody
extends RefCounted
## Builds one townsperson from a look in data/people_looks_r1.json, as a single skinned mesh.

## Height, half width, front and back for a straight and for a curved figure.
const STRAIGHT: Array = [[0.800, 0.124, 0.086, 0.094], [0.850, 0.134, 0.093, 0.102], [0.910, 0.131, 0.093, 0.092], [0.985, 0.127, 0.092, 0.082], [1.060, 0.134, 0.098, 0.086], [1.130, 0.145, 0.105, 0.092], [1.190, 0.149, 0.097, 0.094], [1.235, 0.138, 0.076, 0.084], [1.265, 0.105, 0.060, 0.070], [1.290, 0.070, 0.050, 0.057], [1.312, 0.050, 0.044, 0.047]]
const CURVED: Array = [[0.800, 0.132, 0.088, 0.104], [0.850, 0.150, 0.098, 0.116], [0.910, 0.140, 0.092, 0.102], [0.985, 0.112, 0.081, 0.076], [1.060, 0.121, 0.092, 0.080], [1.130, 0.133, 0.115, 0.088], [1.190, 0.135, 0.098, 0.088], [1.235, 0.124, 0.071, 0.078], [1.265, 0.094, 0.055, 0.064], [1.290, 0.062, 0.046, 0.052], [1.312, 0.044, 0.040, 0.043]]

var kit: SkinKit = SkinKit.new()
var rig: HumanRig
var part: HumanParts
var look: Dictionary
var torso: Array = []
var skin: Color
var girth: float
var child: bool


func _init(l: Dictionary) -> void:
	look = l
	child = l.get("age", "adult") == "child"
	girth = l.get("girth", 1.0)
	skin = Art.c(l.get("skin", "skin_c"))


func tint(key: String, other: String) -> Color:
	var id: String = look.get(key, other)
	return Art.c(id if id != "" else other)


func head_scale() -> float:
	return 1.42 if child else 1.04


func build() -> HumanRig:
	var broad: float = float(look.get("shoulders", 1.0)) * lerpf(1.10, 0.98, look.get("curve", 0.5)) * lerpf(1.0, girth, 0.5) * (0.92 if child else 1.0)
	rig = HumanRig.make({"shoulder_x": 0.136 * broad, "hip_x": 0.080 * lerpf(1.0, girth, 0.5)})
	part = HumanParts.new(kit, rig)
	_measure(broad)
	_head()
	_mark("head")
	_clothes()
	_mark("clothes")
	for s: int in 2:
		_legs(s)
	_mark("legs")
	for s: int in 2:
		_sleeve(s)
	_mark("arms")
	if look.get("apron", "") != "":
		_apron()
	if look.get("belt", "") != "":
		_belt()
	if look.get("scarf", "") != "":
		_scarf()
	PersonProps.new(self).add(look.get("prop", ""))
	if look.get("badge", "") == "fish":
		PersonProps.new(self).fish_badge()
	_mark("extras")
	return rig


func _mark(part_name: String) -> void:
	if OS.has_environment("COUNT_TRIS"):
		print("  ", part_name, " ends at ", kit.triangles())


func _measure(broad: float) -> void:
	var curve: float = look.get("curve", 0.5) * (0.3 if child else 1.0)
	var belly: float = look.get("belly", 0.0)
	var cloth: float = 0.004 if look.get("top", "shirt") in ["shirt", "dress"] else 0.011
	for i: int in STRAIGHT.size():
		var q: Array = [STRAIGHT[i][0]]
		var up: float = smoothstep(1.10, 1.20, q[0])
		for c: int in range(1, 4):
			q.append(lerpf(STRAIGHT[i][c], CURVED[i][c], curve) * lerpf(girth, 1.0 if c > 1 else broad, up) + cloth)
		q[2] += belly * exp(-pow((float(q[0]) - 0.99) / 0.10, 2.0))
		torso.append(q)


func _head() -> void:
	kit.gloss = 0.08
	kit.weigh = func(p: Vector3) -> PackedFloat32Array:
		var a: float = smoothstep(1.30, 1.37, p.y)
		return PackedFloat32Array([HumanRig.NECK, 1.0 - a, HumanRig.HEAD, a])
	var n: float = lerpf(1.18, 1.0, look.get("curve", 0.5)) * lerpf(1.0, girth, 0.4)
	kit.loft([HumanParts.ring([1.275, 0.052 * n, 0.046, 0.052, 0.006], 9), HumanParts.ring([1.320, 0.041 * n, 0.038 * n, 0.043 * n, 0.006], 9), HumanParts.ring([1.40, 0.043 * n, 0.032, 0.052, 0.002], 9)], [skin, skin, skin.darkened(0.2)])
	kit.weigh = Callable()
	kit.bone = HumanRig.HEAD
	var at: Vector3 = rig.rest[HumanRig.HEAD]
	var k: float = head_scale()
	kit.xf = Transform3D(Basis.from_scale(Vector3.ONE * k), at - at * k)
	var age: String = look.get("age", "adult")
	var brow: Color = tint("beard_colour", look.get("hair_colour", "hair")).darkened(0.15)
	var head: HumanHead = HumanHead.new(kit, at, {
		"skin": skin, "lip": skin.lerp(Art.c("lip"), 0.55 if look.get("curve", 0.5) > 0.4 else 0.25), "iris": tint("iris", "wood_dark"), "hair": tint("hair_colour", "hair"), "brow_colour": brow,
		"segments": 20, "width": lerpf(1.0, girth, 0.35), "jaw": lerpf(1.14, 0.98, look.get("curve", 0.5)) * lerpf(1.0, girth, 0.5) * (1.06 if child else 1.0),
		"eye": look.get("eye", 1.26 if child else (0.98 if age == "older" else 1.06)), "eye_open": look.get("eye_open", 0.80 if age == "older" else 0.98), "lash": lerpf(0.55, 1.0, look.get("curve", 0.5)),
		"brow": look.get("brow", lerpf(1.35, 0.95, look.get("curve", 0.5))), "nose": look.get("nose", 0.6 if child else lerpf(1.35, 1.05, look.get("curve", 0.5))),
		"blush": look.get("blush", 1.0), "smile": look.get("smile", 0.8), "mouth": 1.05, "lips": lerpf(0.75, 1.1, look.get("curve", 0.5)), "simple": true})
	head.build()
	for s: float in [-1.0, 1.0]:
		kit.ball(at + Vector3(s * 0.088 * lerpf(1.0, girth, 0.35), 0.108, 0.012), Vector3(0.010, 0.029, 0.018), skin, 6, 4, Basis.from_euler(Vector3(-0.18, s * 0.45, s * -0.1)))
	head.eyes(HumanRig.EYES, HumanRig.GAZE, HumanRig.BROWS)
	head.mouth(HumanRig.MOUTH)
	if age == "older":
		_lines(head)
	PersonHair.new(self, head).build()
	kit.xf = Transform3D.IDENTITY
	kit.gloss = 0.0


func _lines(head: HumanHead) -> void:
	## Smile lines and a crease under each eye.
	kit.bone = HumanRig.HEAD
	var c: Color = skin.darkened(0.30)
	for s: float in [-1.0, 1.0]:
		for path: Array in [[[0.0165, 0.083], [0.0225, 0.072], [0.0255, 0.060]], [[0.024, 0.1035], [0.034, 0.1015], [0.044, 0.105]]]:
			var rows: Array = []
			for i: int in 3:
				var w: float = 0.0010 if i == 1 else 0.0002
				var x: float = path[i][0]
				var y: float = path[i][1]
				var a: Vector3 = head.on_face(s * (x - w), y - w, 0.0014)
				var b: Vector3 = head.on_face(s * (x + w), y + w, 0.0014)
				rows.append(PackedVector3Array([a, b]))
			# Drawn both ways round, since the lines run in different directions.
			kit.loft(rows, [c], false)
			rows.reverse()
			kit.loft(rows, [c], false)


func _clothes() -> void:
	var top: Color = tint("top_colour", "slate")
	var trim: Color = tint("trim", look.get("top_colour", "slate"))
	var under: Color = tint("trousers", "ink")
	var kind: String = look.get("top", "shirt")
	var cols: Array = []
	for q: Array in torso:
		cols.append(top if q[0] > 0.93 or kind != "shirt" else under)
	part.torso(torso, cols, 16)
	var s: Callable = func(y: float, w: float, d: float) -> Array:
		var st: Array = HumanParts.station_at(torso, maxf(y, 0.80))
		return [y, float(st[1]) + w, float(st[2]) + d, float(st[3]) + d]
	var dark: Color = top.darkened(0.14)
	var edge: Color = trim if look.has("trim") else top.darkened(0.10)
	match kind:
		"jacket", "jumper":
			part.skirt([s.call(0.95, 0.004, 0.004), s.call(0.88, 0.012, 0.012), s.call(0.811, 0.018, 0.018), s.call(0.809, 0.021, 0.021), s.call(0.785, 0.020, 0.020)], [top, top, dark, edge, edge], 16, 0.35, under.darkened(0.2), 0.0, 0.03 if kind == "jacket" else 0.0)
		"tunic":
			part.skirt([s.call(0.99, 0.004, 0.004), s.call(0.90, 0.016, 0.016), s.call(0.702, 0.045, 0.045), s.call(0.700, 0.047, 0.047), s.call(0.675, 0.048, 0.048)], [top, top, dark, edge, edge], 18, 0.6, under.darkened(0.2), 0.02, 0.04)
		"coat":
			part.skirt([s.call(0.99, 0.004, 0.004), s.call(0.88, 0.020, 0.020), s.call(0.70, 0.044, 0.044), s.call(0.442, 0.064, 0.074), s.call(0.440, 0.067, 0.077), s.call(0.41, 0.066, 0.076)], [top, top, top, dark, edge, edge], 18, 0.62, top.darkened(0.45), 0.02, 0.10)
		"dress":
			part.skirt([s.call(0.99, 0.002, 0.002), s.call(0.90, 0.018, 0.018), s.call(0.70, 0.052, 0.052), s.call(0.262, 0.092, 0.098), s.call(0.260, 0.095, 0.101), s.call(0.23, 0.095, 0.101)], [top, top, top, dark, edge, edge], 18, 0.55, top.darkened(0.45), 0.035)
	if kind in ["coat", "jacket"]:
		# A buttoned front with a turned collar.
		part.strap(torso, [[90, 1.215], [90, 1.16], [90, 1.10], [90, 1.03], [90, 0.96], [90, 0.90]], 0.022, 0.005, edge, false, 0.009)
		kit.gloss = 0.8
		kit.weigh = part.weigh_torso
		for y: float in [1.16, 1.09, 1.02]:
			kit.ball(HumanParts.around(HumanParts.station_at(torso, y), deg_to_rad(112.0), 0.004), Vector3(0.008, 0.008, 0.005), Art.c("brass"), 5, 3)
		kit.weigh = Callable()
		kit.gloss = 0.0
	if look.get("scarf", "") == "":
		_collar(top.lightened(0.10) if kind != "jumper" else edge, 0.012 if kind == "jumper" else 0.004)


func _collar(col: Color, thick: float) -> void:
	kit.weigh = part.weigh_torso
	var rows: Array = []
	for q: Array in [[1.262, 0.030], [1.292, 0.022], [1.312, 0.018], [1.300, 0.004]]:
		var st: Array = HumanParts.station_at(torso, 1.300)
		var row: PackedVector3Array = HumanParts.ring([q[0], st[1], st[2], st[3], 0.006], 14, float(q[1]) + thick)
		for j: int in row.size():
			row[j].y -= 0.030 * pow(maxf(sin(TAU * j / 14.0), 0.0), 3.0)
		rows.append(row)
	kit.loft(rows, [col, col, col, col.darkened(0.35)])
	kit.weigh = Callable()


func _legs(s: int) -> void:
	var c: Color = tint("trousers", "ink")
	var boot: Color = tint("boots", "leather")
	var g: float = lerpf(1.0, girth, 0.7)
	var tall: bool = look.get("tall_boots", false)
	if look.get("top", "") == "dress":
		part.leg(s, [[0.46, 0.055, 0.060], [0.30, 0.048, 0.054, 0.0, 0.008], [0.20, 0.038, 0.044, 0.0, 0.006], [0.12, 0.034, 0.040, 0.0, 0.003]], [c], 8)
	elif tall:
		part.leg(s, [[0.90, 0.056 * g, 0.074 * g], [0.84, 0.076 * g, 0.090 * g], [0.70, 0.080 * g, 0.086 * g], [0.52, 0.066 * g, 0.070 * g], [0.40, 0.058 * g, 0.064 * g]], [c, c, c, c, c.darkened(0.2)], 9)
		part.leg(s, [[0.405, 0.066 * g, 0.072 * g], [0.425, 0.073 * g, 0.080 * g], [0.400, 0.074 * g, 0.081 * g], [0.30, 0.062 * g, 0.070 * g, 0.0, 0.006], [0.18, 0.048, 0.056, 0.0, 0.006], [0.09, 0.043, 0.053, 0.0, 0.004]], [boot.darkened(0.3), boot.lightened(0.1), boot.lightened(0.1), boot, boot, boot], 9)
	else:
		part.leg(s, [[0.90, 0.056 * g, 0.074 * g], [0.84, 0.076 * g, 0.090 * g], [0.70, 0.080 * g, 0.086 * g], [0.48, 0.063 * g, 0.068 * g], [0.30, 0.060 * g, 0.066 * g, 0.0, 0.006], [0.155, 0.058 * g, 0.064 * g, 0.0, 0.004], [0.140, 0.050, 0.056, 0.0, 0.004]], [c, c, c, c.darkened(0.1), c, c, c.darkened(0.3)], 8)
		part.leg(s, [[0.170, 0.044, 0.050, 0.0, 0.006], [0.085, 0.042, 0.051, 0.0, 0.004]], [boot], 8)
	part.shoe(s, boot, boot.darkened(0.45), 0.98, 0.014, true)


func _sleeve(s: int) -> void:
	var top: Color = tint("top_colour", "slate")
	var kind: String = look.get("sleeves", "long")
	if kind == "one_rolled":
		kind = "rolled" if s == 1 else "long"
	var thick: float = lerpf(1.0, girth, 0.6) * (1.10 if look.get("top", "") in ["coat", "jumper", "jacket"] else 1.0) * lerpf(1.08, 0.94, look.get("curve", 0.5))
	var hand_col: Color = tint("gloves", "leather") if look.get("gloves", "") != "" else skin
	var w: Array = [[-0.062, 0.022, 0.030, -0.004], [-0.028, 0.044, 0.050, -0.003], [0.012, 0.050, 0.055], [0.110, 0.0455, 0.048]]
	var cuff: Color = tint("trim", "cream") if look.has("trim") else top.darkened(0.14)
	match kind:
		"short": w.append_array([[0.150, 0.048, 0.050], [0.153, 0.036, 0.038]])
		"rolled": w.append_array([[0.180, 0.0445, 0.047], [0.205, 0.0440, 0.046], [0.209, 0.0490, 0.051], [0.240, 0.0480, 0.050], [0.244, 0.0370, 0.039]])
		_: w.append_array([[0.225, 0.0420, 0.045], [0.330, 0.0370, 0.040], [0.400, 0.0350, 0.038], [0.405, 0.0400, 0.043], [0.437, 0.0395, 0.042], [0.440, 0.0270, 0.029]])
	var cols: Array = []
	for i: int in w.size():
		w[i][1] = float(w[i][1]) * thick
		w[i][2] = float(w[i][2]) * thick
		cols.append(cuff if (kind == "long" or kind == "") and i >= w.size() - 3 or kind == "rolled" and i >= w.size() - 3 else top)
	part.arm(s, w, cols, 9)
	if kind != "long":
		part.arm(s, [[0.130, 0.036 * thick, 0.038 * thick], [0.235, 0.0360 * thick, 0.0375 * thick], [0.300, 0.0335 * thick, 0.0345 * thick], [0.440, 0.0235, 0.0250]], [skin], 8)
	part.hand(s, hand_col, hand_col, 2, lerpf(1.10, 0.96, look.get("curve", 0.5)) * (0.9 if child else 1.0))


func _apron() -> void:
	## A bib and a long front panel that follow the clothes underneath.
	var c: Color = tint("apron", "linen")
	var long: float = {"dress": 0.36, "tunic": 0.50}.get(look.get("top", "shirt"), 0.52)
	var lift: float = {"dress": 0.020, "tunic": 0.024, "coat": 0.03, "jacket": 0.024, "jumper": 0.024}.get(look.get("top", "shirt"), 0.010)
	var rows: Array = []
	for q: Array in [[long, 74.0, 0.082], [0.70, 74.0, 0.056], [0.88, 76.0, 0.020], [0.985, 74.0, 0.008], [1.01, 34.0, 0.006], [1.09, 30.0, 0.007], [1.17, 26.0, 0.004]]:
		var st: Array = HumanParts.station_at(torso, maxf(q[0], 0.80))
		var hang: Array = [q[0], float(st[1]) + q[2], float(st[2]) + q[2], st[3]]
		var row: PackedVector3Array = []
		for j: int in 9:
			row.append(HumanParts.around(hang, deg_to_rad(90.0 + (j / 4.0 - 1.0) * q[1]), lift))
		rows.append(row)
	var skirt: Callable = part.weigh_skirt(0.55)
	var body: Callable = part.weigh_torso
	kit.weigh = func(p: Vector3) -> PackedFloat32Array: return skirt.call(p) if p.y < 0.86 else body.call(p)
	kit.loft(rows, [c.darkened(0.08), c, c, c, c, c, c], false)
	kit.weigh = Callable()
	part.strap(torso, [[64, 1.165], [58, 1.215], [48, 1.262]], 0.020, 0.004, c.darkened(0.1), false, 0.010)
	part.strap(torso, [[132, 1.262], [122, 1.215], [116, 1.165]], 0.020, 0.004, c.darkened(0.1), false, 0.010)


func _belt() -> void:
	var loop: Array = []
	for i: int in 12:
		loop.append([i * 30.0, 0.975])
	part.strap(torso, loop, 0.038, 0.007, tint("belt", "leather"), true, 0.010)
	kit.gloss = 0.8
	kit.weigh = part.weigh_torso
	kit.slab(HumanParts.around(HumanParts.station_at(torso, 0.975), deg_to_rad(90.0), 0.018), Basis.IDENTITY, Vector3(0.040, 0.044, 0.010), Art.c("brass"), 0.3)
	kit.weigh = Callable()
	kit.gloss = 0.0


func _scarf() -> void:
	var c: Color = tint("scarf", "cream")
	kit.weigh = part.weigh_torso
	var rows: Array = []
	for q: Array in [[1.232, 0.020], [1.246, 0.040], [1.285, 0.036], [1.322, 0.016], [1.314, 0.000]]:
		var st: Array = HumanParts.station_at(torso, 1.285)
		var row: PackedVector3Array = HumanParts.ring([q[0], st[1], st[2], st[3], 0.004], 14, q[1])
		for j: int in row.size():
			var a: float = TAU * j / 14.0
			row[j].y -= 0.034 * pow(maxf(sin(a), 0.0), 2.0) - 0.005 * sin(a * 5.0)
		rows.append(row)
	kit.loft(rows, [c.darkened(0.15), c, c, c, c.darkened(0.35)])
	# The loose end hangs down the chest. Venn's carries a pattern of knots.
	var knots: bool = look.get("scarf_knots", false)
	var end: Vector3 = HumanParts.around(HumanParts.station_at(torso, 1.215), deg_to_rad(72.0), 0.024)
	var pts: PackedVector3Array = []
	var radii: Array = []
	var count: int = 9 if knots else 5
	for i: int in count:
		var y: float = lerpf(1.225, 0.90 if knots else 1.02, float(i) / (count - 1))
		pts.append(HumanParts.around(HumanParts.station_at(torso, y), deg_to_rad(72.0), 0.024))
		radii.append(0.034 if knots and i in [2, 4, 5] else 0.024)
	pts[0] = end
	kit.tube(pts, radii, 6, [c, c.darkened(0.06)], true, true, 0.45, Vector3(1, 0, 0))
	kit.weigh = Callable()
