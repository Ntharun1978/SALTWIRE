class_name EelCourse
extends RefCounted
## The shape of the Eel's pool: three platforms, the outer channel, the three gaps, and routes through them.

const WATER: float = -0.55
const GAPS: Array[float] = [30.0, 150.0, 270.0]

var region: RegionDeep
var centre: Vector3
var lane: float
var platform_r: float
var path: Curve3D = Curve3D.new()
## Asked for every point of the body on every frame, so they are looked up once.
var _pads: Array[Vector3] = []


func _init(where: RegionDeep, middle: Vector3, tune: Dictionary) -> void:
	region = where
	centre = middle
	lane = tune["lane_ring"]
	platform_r = tune["platform_r"]
	for i: int in 3:
		_pads.append(region.platform(i))


func spot(deg: float, out: float, up: float = WATER) -> Vector3:
	return centre + Geo.to_world(cos(deg_to_rad(deg)), sin(deg_to_rad(deg)), 0) * out + Vector3.UP * up


func platform_at(at: Vector3) -> int:
	## The platform nearest to a point.
	var best: int = 0
	for i: int in 3:
		if Geo.flat_distance(at, _pads[i]) < Geo.flat_distance(at, _pads[best]):
			best = i
	return best


func on_platform(at: Vector3, pad: float = 0.0) -> bool:
	return Geo.flat_distance(at, _pads[platform_at(at)]) < platform_r - 0.4 + pad


func bed(at: Vector3) -> float:
	return centre.y + (0.36 if on_platform(at) else WATER - 0.35)


func angle(at: Vector3) -> float:
	var p: Vector3 = Geo.from_world(at - centre)
	return rad_to_deg(atan2(p.y, p.x))


func route(head: Vector3, to: Vector3) -> void:
	## Along the outer channel, and through the nearest gap when the middle is involved.
	var pts: Array[Vector3] = [head]
	var inner: bool = Geo.flat_distance(head, centre) < 6.0
	var goes_in: bool = Geo.flat_distance(to, centre) < 6.0
	var a: float = angle(head)
	var b: float = angle(to)
	if inner and not goes_in:
		a = _gap_near(b)
		pts.append(spot(a, 0.8))
	elif goes_in and not inner:
		b = _gap_near(a)
	elif inner and goes_in:
		a = _gap_near(b)
		b = a + 0.5
	pts.append(spot(a, lane))
	var turn: float = wrapf(b - a, -180.0, 180.0)
	var n: int = int(absf(turn) / 14.0)
	for i: int in range(1, n + 1):
		pts.append(spot(a + turn * i / float(n + 1), lane))
	if goes_in:
		pts.append(spot(b, lane))
	pts.append(to)
	for i: int in range(pts.size() - 1, 0, -1):
		if pts[i].distance_to(pts[i - 1]) < 0.4:
			pts.remove_at(i - 1)
	path = Curve3D.new()
	for i: int in pts.size():
		var before: Vector3 = pts[maxi(i - 1, 0)]
		var after: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		path.add_point(pts[i], (before - after) / 7.0, (after - before) / 7.0)


func _gap_near(deg: float) -> float:
	var best: float = 30.0
	for g: float in GAPS:
		if absf(wrapf(g - deg, -180.0, 180.0)) < absf(wrapf(best - deg, -180.0, 180.0)):
			best = g
	return best


func ground_spot(at: Vector3, r: float) -> Vector3:
	## A point on the nearest platform, or the water beside it.
	var c: Vector3 = _pads[platform_at(at)]
	var off: Vector3 = Geo.flat(at - c).limit_length(r)
	return Vector3(c.x + off.x, centre.y, c.z + off.z)


func channel_near(at: Vector3) -> Vector3:
	## The closest open water to a point on a platform.
	var c: Vector3 = _pads[platform_at(at)]
	var out: Vector3 = Geo.flat(at - c)
	out = out.normalized() if out.length() > 0.2 else Geo.flat(c - centre).normalized()
	var w: Vector3 = c + out * (platform_r + 1.0)
	return Vector3(w.x, centre.y + WATER, w.z)
