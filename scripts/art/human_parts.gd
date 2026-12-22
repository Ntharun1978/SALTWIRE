class_name HumanParts
extends RefCounted
## Limbs, hands, boots and clothes that fit any HumanRig. All parts go into one SkinKit.

var kit: SkinKit
var rig: HumanRig
var f: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO]


func _init(k: SkinKit, r: HumanRig) -> void:
	kit = k
	rig = r
	for s: int in 2:
		f[s] = Vector3(sin(HumanRig.ARM_SLOPE) * (-1.0 if s == 0 else 1.0), -cos(HumanRig.ARM_SLOPE), 0)


static func side(s: int) -> float:
	return -1.0 if s == 0 else 1.0


# Weights

func weigh_torso(p: Vector3) -> PackedFloat32Array:
	var r: PackedVector3Array = rig.rest
	var a: float = smoothstep(r[HumanRig.HIPS].y + 0.02, r[HumanRig.SPINE].y + 0.05, p.y)
	var b: float = smoothstep(r[HumanRig.SPINE].y + 0.06, r[HumanRig.CHEST].y + 0.05, p.y)
	var c: float = smoothstep(r[HumanRig.NECK].y - 0.03, r[HumanRig.NECK].y + 0.03, p.y)
	var sx: float = rig.dims["shoulder_x"]
	var out: float = smoothstep(sx * 0.62, sx * 1.10, absf(p.x)) * smoothstep(r[HumanRig.CHEST].y + 0.02, r[HumanRig.CHEST].y + 0.13, p.y) * 0.65
	if c > 0.0:
		return PackedFloat32Array([HumanRig.CHEST, 1.0 - c, HumanRig.NECK, c])
	if out > 0.0:
		return PackedFloat32Array([HumanRig.CHEST, 1.0 - out, HumanRig.COLLAR_L if p.x < 0.0 else HumanRig.COLLAR_R, out])
	return PackedFloat32Array([HumanRig.HIPS, 1.0 - a, HumanRig.SPINE, a * (1.0 - b), HumanRig.CHEST, a * b])


func weigh_arm(s: int) -> Callable:
	var o: int = HumanRig.COLLAR_L if s == 0 else HumanRig.COLLAR_R
	var at: Vector3 = rig.rest[o + 1]
	var u: float = rig.dims["upper"]
	var w: float = u + float(rig.dims["fore"])
	return func(p: Vector3) -> PackedFloat32Array:
		var t: float = (p - at).dot(f[s])
		var a: float = smoothstep(-0.055, 0.035, t)
		var b: float = smoothstep(u - 0.035, u + 0.035, t)
		var c: float = smoothstep(w - 0.018, w + 0.012, t)
		if c > 0.0:
			return PackedFloat32Array([o + 2, 1.0 - c, o + 3, c])
		if b > 0.0:
			return PackedFloat32Array([o + 1, 1.0 - b, o + 2, b])
		return PackedFloat32Array([o, 1.0 - a, o + 1, a])


func weigh_leg(s: int) -> Callable:
	var g: int = HumanRig.THIGH_L if s == 0 else HumanRig.THIGH_R
	var r: PackedVector3Array = rig.rest
	return func(p: Vector3) -> PackedFloat32Array:
		var a: float = smoothstep(r[g].y + 0.06, r[g].y - 0.07, p.y)
		var b: float = smoothstep(r[g + 1].y + 0.045, r[g + 1].y - 0.045, p.y)
		var c: float = smoothstep(r[g + 2].y + 0.045, r[g + 2].y - 0.005, p.y)
		if c > 0.0:
			return PackedFloat32Array([g + 1, 1.0 - c, g + 2, c])
		if b > 0.0:
			return PackedFloat32Array([g, 1.0 - b, g + 1, b])
		return PackedFloat32Array([HumanRig.HIPS, 1.0 - a, g, a])


func weigh_skirt(share: float) -> Callable:
	## Cloth below the waist follows the nearest thigh in part.
	var r: PackedVector3Array = rig.rest
	return func(p: Vector3) -> PackedFloat32Array:
		var down: float = smoothstep(r[HumanRig.HIPS].y + 0.02, r[HumanRig.HIPS].y - 0.16, p.y) * share
		var right: float = smoothstep(-0.07, 0.07, p.x)
		return PackedFloat32Array([HumanRig.HIPS, 1.0 - down, HumanRig.THIGH_L, down * (1.0 - right), HumanRig.THIGH_R, down * right])


# Limbs

func along(s: int, t: float) -> Vector3:
	return rig.rest[HumanRig.ARM_L if s == 0 else HumanRig.ARM_R] + f[s] * t


func arm(s: int, stations: Array, cols: Array, seg: int = 12, tip: bool = false) -> void:
	## Stations are [distance from the shoulder, half width, half depth, offset y, offset z].
	kit.weigh = weigh_arm(s)
	var x: Vector3 = Vector3(cos(HumanRig.ARM_SLOPE) * side(s), sin(HumanRig.ARM_SLOPE), 0)
	var rows: Array = []
	for q: Array in stations:
		var c: Vector3 = along(s, q[0]) + x * (q[3] if q.size() > 3 else 0.0) + Vector3(0, 0, q[4] if q.size() > 4 else 0.0)
		rows.append(SkinKit.oval(c, x * q[1] * side(s), Vector3(0, 0, q[2]) , seg))
	if tip:
		rows.append(PackedVector3Array([along(s, float(stations[-1][0]) + 0.01)]))
	kit.loft(rows, cols)
	kit.weigh = Callable()


func leg(s: int, stations: Array, cols: Array, seg: int = 12) -> void:
	## Stations are [height, half width, half depth, offset x (outwards), offset z], from top to bottom.
	kit.weigh = weigh_leg(s)
	var at: Vector3 = rig.rest[HumanRig.THIGH_L if s == 0 else HumanRig.THIGH_R]
	var rows: Array = []
	for q: Array in stations:
		var c: Vector3 = Vector3(at.x + side(s) * (q[3] if q.size() > 3 else 0.0), q[0], at.z + (q[4] if q.size() > 4 else 0.0))
		rows.append(SkinKit.oval(c, Vector3(q[1], 0, 0), Vector3(0, 0, q[2]), seg))
	kit.loft(rows, cols)
	kit.weigh = Callable()


func hand(s: int, skin: Color, palm: Color, fingers: int = 4, size: float = 1.0) -> void:
	## A palm, four jointed fingers and a thumb. `palm` may be a glove colour.
	var o: int = HumanRig.HAND_L if s == 0 else HumanRig.HAND_R
	var at: Vector3 = rig.rest[o]
	var d: Vector3 = f[s]
	var thumb: Vector3 = Vector3(0, 0, -1)
	var inward: Vector3 = Vector3(-cos(HumanRig.ARM_SLOPE) * side(s), -sin(HumanRig.ARM_SLOPE), 0)
	kit.bone = o
	var rows: Array = []
	var plain: bool = fingers < 4
	for q: Array in [[-0.012, 0.0235, 0.0185, 0.0], [0.010, 0.0270, 0.0175, 0.0], [0.035, 0.0365, 0.0165, -0.002], [0.062, 0.0400, 0.0150, -0.001], [0.082, 0.0385, 0.0125, 0.0], [0.088, 0.030, 0.007, 0.0]]:
		if plain and q[0] in [0.010, 0.082]:
			continue
		var c: Vector3 = at + (d * q[0] + thumb * q[3]) * size
		rows.append(SkinKit.oval(c, -inward * q[2] * size, (-thumb if s == 1 else thumb) * q[1] * size, 8 if plain else 10, 0.8))
	kit.loft(rows, [palm], true, false, true)
	var lengths: Array = [0.068, 0.076, 0.071, 0.056]
	var spread: float = 0.0185 * 4.0 / fingers
	for i: int in fingers:
		var across: Vector3 = thumb * ((fingers - 1) / 2.0 - i) * spread * size
		var l: float = (lengths[i] if fingers == 4 else 0.070) * size
		var r: float = (0.0088 if fingers == 4 else 0.0125) * size
		var root: Vector3 = at + d * 0.078 * size + across
		var lean: Vector3 = (d + across * 1.2).normalized()
		var weights: Callable = func(p: Vector3) -> PackedFloat32Array:
			var t: float = (p - at).dot(d) / size
			var a: float = smoothstep(0.074, 0.092, t)
			var b: float = smoothstep(0.108, 0.126, t)
			return PackedFloat32Array([o, 1.0 - a, o + 1, a * (1.0 - b), o + 2, a * b])
		kit.weigh = weights
		kit.tube(PackedVector3Array([root - lean * 0.006, root + lean * l * 0.34, root + lean * l * 0.66 + inward * 0.002, root + lean * l + inward * 0.006]), [r, r * 1.02, r * 0.97, r * 0.68], 5, [palm if palm == skin else skin], false, true, 0.95)
		kit.weigh = Callable()
	# Thumb, held a little across the palm.
	var tr: Vector3 = at + (d * 0.012 + thumb * 0.024 + inward * 0.006) * size
	kit.tube(PackedVector3Array([tr, tr + (d * 0.024 + thumb * 0.019 + inward * 0.008) * size, tr + (d * 0.047 + thumb * 0.026 + inward * 0.013) * size, tr + (d * 0.068 + thumb * 0.024 + inward * 0.016) * size]), [0.0135 * size, 0.0120 * size, 0.0102 * size, 0.0068 * size], 5 if plain else 6, [palm, palm, skin, skin], true, true)


func shoe(s: int, col: Color, sole: Color, length: float = 1.0, heel: float = 0.014, plain: bool = false) -> void:
	## A rounded boot foot with a sole. The shaft is a leg loft above it.
	var g: int = HumanRig.FOOT_L if s == 0 else HumanRig.FOOT_R
	var at: Vector3 = Vector3(rig.rest[g].x, 0, rig.rest[g].z)
	var k: float = side(s)
	var bend: float = rig.rest[g + 1].z
	kit.weigh = func(p: Vector3) -> PackedFloat32Array:
		var a: float = smoothstep(bend + 0.022, bend - 0.018, p.z)
		return PackedFloat32Array([g, 1.0 - a, g + 1, a])
	# [z, half width, top height, offset out]
	var cut: Array = [[0.062, 0.018, 0.055, 0.0], [0.055, 0.033, 0.088, 0.0], [0.030, 0.0385, 0.112, 0.0], [-0.005, 0.0385, 0.118, 0.0], [-0.045, 0.0400, 0.094, 0.001], [-0.085, 0.0445, 0.073, 0.003], [-0.125, 0.0475, 0.062, 0.004], [-0.160, 0.0430, 0.053, 0.002], [-0.186, 0.0290, 0.043, -0.003], [-0.197, 0.013, 0.032, -0.005]]
	var top: Array = []
	var low: Array = []
	var round_seg: int = 8 if plain else 10
	for q: Array in cut:
		if plain and q[0] in [0.055, -0.005, -0.125]:
			continue
		var z: float = q[0] * length if q[0] < 0.0 else q[0]
		var row: PackedVector3Array = []
		var under: PackedVector3Array = []
		var x: float = at.x + k * q[3]
		for j: int in round_seg:
			var a: float = TAU * (j + 0.5) / round_seg
			var c: float = cos(a)
			var u: float = sin(a)
			var y: float = heel + (float(q[2]) - heel) * pow(maxf(u, 0.0), 0.72)
			row.append(Vector3(x + c * q[1] * lerpf(1.0, 0.86, maxf(u, 0.0)), y, at.z + z))
			under.append(Vector3(x + signf(c) * pow(absf(c), 0.7) * (float(q[1]) + 0.004), heel * (0.5 + 0.62 * signf(u) * pow(absf(u), 0.5)), at.z + z * 1.02))
		top.append(row)
		if low.size() * 2 <= top.size() or q == cut[-1]:
			low.append(under)
	# Rows run from heel to toe, so the direction along each row is reversed.
	top.reverse()
	low.reverse()
	kit.loft(top, [col], true, true, true)
	kit.loft(low, [sole], true, true, true)
	kit.weigh = Callable()


# Torso

func torso(stations: Array, cols: Array, seg: int = 20) -> void:
	## Stations are [height, half width, front, back] from low to high.
	kit.weigh = weigh_torso
	var rows: Array = []
	for q: Array in stations:
		rows.append(ring(q, seg))
	kit.loft(rows, cols)
	kit.weigh = Callable()


static func ring(q: Array, seg: int, grow: float = 0.0, square: float = 0.92) -> PackedVector3Array:
	var row: PackedVector3Array = []
	for j: int in seg:
		var a: float = TAU * j / seg
		row.append(around(q, a, grow, square))
	return row


static func around(q: Array, a: float, grow: float = 0.0, square: float = 0.92) -> Vector3:
	## A point on a torso station. Angle 0 is the right side, a quarter turn is the front.
	var c: float = signf(cos(a)) * pow(absf(cos(a)), square)
	var s: float = signf(sin(a)) * pow(absf(sin(a)), square)
	var z: float = -s * (float(q[2]) + grow) if s > 0.0 else -s * (float(q[3]) + grow)
	return Vector3(c * (float(q[1]) + grow), q[0], z + (q[4] if q.size() > 4 else 0.0))


static func station_at(stations: Array, y: float) -> Array:
	## The torso cut at any height.
	for i: int in stations.size() - 1:
		if y <= float(stations[i + 1][0]) or i == stations.size() - 2:
			var t: float = clampf((y - float(stations[i][0])) / (float(stations[i + 1][0]) - float(stations[i][0])), 0.0, 1.0)
			var out: Array = [y]
			for c: int in range(1, 4):
				out.append(lerpf(stations[i][c], stations[i + 1][c], t))
			return out
	return stations[0]


func strap(stations: Array, path: Array, width: float, thick: float, col: Color, closed: bool = false, lift: float = 0.004) -> void:
	## A band over the torso. The path holds [angle in degrees, height] pairs.
	var pts: PackedVector3Array = []
	var outs: PackedVector3Array = []
	for q: Array in path:
		var st: Array = station_at(stations, q[1])
		var a: float = deg_to_rad(q[0])
		var p: Vector3 = around(st, a, lift)
		var e: float = 0.05
		var t: Vector3 = around(st, a + e, lift) - around(st, a - e, lift)
		var u: Vector3 = around(station_at(stations, float(q[1]) + 0.02), a, lift) - around(station_at(stations, float(q[1]) - 0.02), a, lift)
		pts.append(p)
		outs.append(t.cross(u).normalized())
	kit.weigh = weigh_torso
	kit.band(pts, outs, width, thick, col, closed)
	kit.weigh = Callable()


func skirt(stations: Array, cols: Array, seg: int, share: float, inner: Color, wave: float = 0.0, split: float = 0.0) -> void:
	## Hanging cloth from top to bottom, with an inside face. Stations run from high to low.
	## `split` lifts the hem at the front into an open notch.
	kit.weigh = weigh_skirt(share)
	var rows: Array = []
	for i: int in stations.size():
		var row: PackedVector3Array = ring(stations[i], seg)
		var low: float = float(i) / (stations.size() - 1)
		for j: int in seg:
			var a: float = TAU * j / seg
			var k: float = 1.0 + wave * low * sin(a * 7.0)
			var up: float = split * low * exp(-pow(wrapf(a - PI / 2.0, -PI, PI) / 0.42, 2.0))
			row[j] = Vector3(row[j].x * k, row[j].y + up, row[j].z * k)
		rows.append(row)
	rows.reverse()
	var out: Array = cols.duplicate()
	out.reverse()
	kit.loft(rows, out)
	var back: Array = []
	for i: int in [rows.size() - 1, 0]:
		var row: PackedVector3Array = []
		for p: Vector3 in rows[i]:
			row.append(Vector3(p.x * 0.975, p.y, p.z * 0.975))
		back.append(row)
	kit.loft(back, [inner])
	kit.weigh = Callable()
