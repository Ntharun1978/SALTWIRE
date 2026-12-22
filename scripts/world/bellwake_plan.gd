class_name BellwakePlan
## Where every boat of the town lies. The same plan feeds the near boats, the far town, the lamps and the collision.
## Boats lie in rings around the square, like a town that grew outwards from one rope.

enum Kind {ROW, CABIN, HOUSE, SMACK, TALL, BARGE}

## Length, width, house height, house length, house width.
const SIZE: Array = [
	[4.8, 1.8, 0.0, 0.0, 0.0], [8.6, 3.2, 1.9, 3.6, 2.3], [12.4, 4.6, 4.0, 7.6, 3.7],
	[10.6, 3.3, 1.3, 3.0, 2.0], [13.0, 5.2, 7.0, 8.2, 4.3], [13.0, 4.8, 1.7, 7.0, 3.6],
]
const DECK_UP: float = 0.5

static var _boats: Array[Dictionary] = []


static func spec() -> Dictionary:
	return Data.file("feel_r1")["bellwake"]


static func boats() -> Array[Dictionary]:
	## Each is {kind, at (east, north), yaw, tint}. `yaw` points the bow.
	if _boats.is_empty():
		_lay()
	return _boats


static func world_of(b: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, b["yaw"]), Data.origin("bellwake") + Geo.to_world(b["at"].x, b["at"].y))


static func edge(angle: float) -> float:
	## The town's outline is uneven, with two arms that hold the harbour.
	return float(spec()["radius"]) * (1.0 + 0.07 * sin(angle * 3.0 + 0.8) + 0.05 * sin(angle * 7.0) + 0.04 * sin(angle * 2.0 - 1.0))


static func _lay() -> void:
	var s: Dictionary = spec()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1204
	var c: Vector2 = Vector2(s["centre"][0], s["centre"][1])
	_streets(rng)
	var r: float = s["ring_from"]
	while r < float(s["radius"]) * 1.16:
		var a: float = rng.randf() * TAU
		var end: float = a + TAU
		while a < end:
			var kind: Kind = _pick(rng, r / float(s["radius"]))
			var length: float = SIZE[kind][0]
			a += (length * 0.5 + 0.5) / r
			if r < edge(a):
				var at: Vector2 = c + Vector2(cos(a), sin(a)) * (r + rng.randf_range(-0.5, 0.5))
				# Bows follow the ring. Half of them lie the other way round.
				var along: Vector2 = Vector2(-sin(a), cos(a)) * (1.0 if rng.randf() < 0.5 else -1.0)
				_try(kind, at, atan2(-along.x, along.y) + rng.randf_range(-0.09, 0.09), rng)
			a += (length * 0.5 + 0.5) / r
		r += float(s["ring_step"])


static func _streets(rng: RandomNumberGenerator) -> void:
	## House boats turn their doors to the streets and the harbour, so people walk between lit windows.
	for side: float in [-1.0, 1.0]:
		for i: int in 8:
			var kind: Kind = [Kind.HOUSE, Kind.TALL, Kind.CABIN, Kind.TALL][(i + int(side)) % 4]
			_try(kind, Vector2(side * (3.9 + float(SIZE[kind][0]) / 2.0), -2.0 + i * 5.7), side * PI / 2.0, rng)
		for i: int in 11:
			var kind: Kind = [Kind.SMACK, Kind.HOUSE, Kind.CABIN, Kind.BARGE][i % 4]
			_try(kind, Vector2(side * (14.0 + float(SIZE[kind][0]) / 2.0 + absf(i - 5.0) * 0.5), -66.0 - i * 5.4), side * PI / 2.0 + rng.randf_range(-0.12, 0.12), rng)
	for i: int in 9:
		_try([Kind.TALL, Kind.HOUSE, Kind.CABIN][i % 3], Vector2(-34.8 - float(SIZE[[Kind.TALL, Kind.HOUSE, Kind.CABIN][i % 3]][0]) / 2.0, -11.0 + i * 5.8), -PI / 2.0, rng)


static func _pick(rng: RandomNumberGenerator, out: float) -> Kind:
	## Taller houses near the square, fishing boats and dinghies at the rim.
	var weights: Array = [0.10, 0.18, 0.28, 0.08, 0.28, 0.08] if out < 0.62 else ([0.14, 0.26, 0.24, 0.16, 0.08, 0.12] if out < 0.88 else [0.26, 0.30, 0.05, 0.30, 0.0, 0.09])
	var roll: float = rng.randf()
	for i: int in weights.size():
		roll -= weights[i]
		if roll <= 0.0:
			return i as Kind
	return Kind.CABIN


static func _try(kind: Kind, at: Vector2, yaw: float, rng: RandomNumberGenerator) -> void:
	var half: Vector2 = Vector2(SIZE[kind][1], SIZE[kind][0]) / 2.0
	for d: Array in spec()["decks"] + spec()["keep_clear"]:
		var rect: Rect2 = Rect2(d[0], d[1], d[2] - d[0], d[3] - d[1])
		if _cross(at, yaw, half, rect.get_center(), 0.0, rect.size / 2.0 - Vector2.ONE * 0.3):
			return
	for b: Dictionary in _boats:
		var gap: float = b["at"].distance_to(at)
		var other: Vector2 = Vector2(SIZE[b["kind"]][1], SIZE[b["kind"]][0]) / 2.0
		if gap < half.y + other.y and _cross(at, yaw, half * 0.96, b["at"], b["yaw"], other * 0.96):
			return
	var tints: Array[Color] = [Color(1, 1, 1), Color(0.80, 0.92, 1.0), Color(1.0, 0.88, 0.92), Color(0.86, 1.0, 0.95), Color(0.90, 0.84, 1.0), Color(0.74, 0.76, 0.86)]
	var tint: Color = tints[rng.randi() % tints.size()] * rng.randf_range(0.86, 1.08)
	_boats.append({"kind": kind, "at": at, "yaw": yaw, "tint": Color(tint, 1.0)})


static func _cross(a: Vector2, a_yaw: float, a_half: Vector2, b: Vector2, b_yaw: float, b_half: Vector2) -> bool:
	## Whether two turned rectangles overlap (separating axes).
	var ax: Array[Vector2] = [Vector2.RIGHT.rotated(a_yaw), Vector2.UP.rotated(a_yaw)]
	var bx: Array[Vector2] = [Vector2.RIGHT.rotated(b_yaw), Vector2.UP.rotated(b_yaw)]
	for axis: Vector2 in ax + bx:
		var reach: float = absf(ax[0].dot(axis)) * a_half.x + absf(ax[1].dot(axis)) * a_half.y + absf(bx[0].dot(axis)) * b_half.x + absf(bx[1].dot(axis)) * b_half.y
		if absf((b - a).dot(axis)) > reach:
			return false
	return true
