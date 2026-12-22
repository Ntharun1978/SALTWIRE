class_name BandStage
extends Node3D
## The old bandstand: springy canvas walls, two wool screens, a floor weight and the ram that lives there.

const WALL_R: float = 13.5
## Middle of the way in from the pad and of the way out to the stairs, in degrees from east.
const DOORS: Array[float] = [162.3, -28.9]
const DOOR_HALF: float = 11.5
const SCREEN_A: float = 66.7
const SCREEN_B: float = -113.3

var region: RegionFold
var centre: Vector3
var ram: Bellram
var first: WoolScreen
var second: WoolScreen
var gust: GustLane
var loose_ring: ThreadRing
var weight_ring: ThreadRing
var _panels: Array[Node3D] = []
var _bulge: PackedFloat32Array = []
var _tie: LinkStrip


static func dir(deg: float) -> Vector3:
	return Geo.to_world(cos(deg_to_rad(deg)), sin(deg_to_rad(deg)))


func _ready() -> void:
	centre = region.pt("MC_ARENA")
	_make_walls()
	first = _screen(SCREEN_A)
	second = _screen(SCREEN_B)
	_make_weight()
	gust = GustLane.make(5.2, 17.0, func() -> bool: return ram.half == 2 and ram.is_lockable())
	add_child(gust)
	gust.global_position = centre + dir(SCREEN_B) * 8.6
	gust.rotation.y = Geo.yaw_to(Vector3.ZERO, dir(SCREEN_B - 90.0))
	gust.add_sock(Vector3(-3.4, 0, 8.6), 3.2)
	gust.add_sock(Vector3(-3.4, 0, -7.6), 3.2)
	ram = Bellram.new()
	ram.stage = self
	ram.setup("MC", centre)
	ram.world = App.world
	add_child(ram)


func _screen(deg: float) -> WoolScreen:
	var s: WoolScreen = WoolScreen.new()
	add_child(s)
	s.global_position = centre + dir(deg) * 11.4
	s.rotation.y = Geo.yaw_to(s.global_position, centre)
	return s


func _make_walls() -> void:
	## Low enough to look over, too high to jump. The two doors have only a ribbon.
	var arcs: Array = [[DOORS[0] - DOOR_HALF, DOORS[1] + DOOR_HALF, 8], [DOORS[1] - DOOR_HALF, DOORS[0] + DOOR_HALF - 360.0, 7]]
	for arc: Array in arcs:
		for i: int in int(arc[2]):
			var a: Vector3 = centre + dir(lerpf(arc[0], arc[1], float(i) / arc[2])) * WALL_R
			var b: Vector3 = centre + dir(lerpf(arc[0], arc[1], float(i + 1) / arc[2])) * WALL_R
			_panel(a, b, i)
	for door: float in DOORS:
		var a: Vector3 = centre + dir(door - DOOR_HALF) * WALL_R
		var b: Vector3 = centre + dir(door + DOOR_HALF) * WALL_R
		for p: Vector3 in [a, b]:
			region.solids.kit.cyl(p, p + Vector3.UP * 5.2, 0.16, 0.12, Art.c("fold_plum"), 8)
			region.solids.kit.ball(p + Vector3.UP * 5.3, Vector3.ONE * 0.24, Art.c("brass"), 8, 5)
			region.solids.pillar(p, 5.0, 0.2)
		for i: int in 9:
			var t: float = (i + 0.5) / 9.0
			var at: Vector3 = a.lerp(b, t) + Vector3.UP * (5.0 - 0.7 * sin(t * PI))
			region.solids.kit.at(at, Geo.yaw_to(a, b) + PI / 2.0)
			region.solids.kit.tri(Vector3(-0.26, 0, 0), Vector3(0, -0.62, 0), Vector3(0.26, 0, 0), Art.c("fold_sky") if i % 2 else Art.c("cream"))
			region.solids.kit.tri(Vector3(0.26, 0, 0), Vector3(0, -0.62, 0), Vector3(-0.26, 0, 0), Art.c("fold_sky") if i % 2 else Art.c("cream"))
			region.solids.kit.pop()


func _panel(a: Vector3, b: Vector3, i: int) -> void:
	var mid: Vector3 = (a + b) / 2.0
	var wide: float = a.distance_to(b)
	var n: Node3D = Node3D.new()
	add_child(n)
	n.global_position = mid
	n.rotation.y = Geo.yaw_to(mid, centre)
	var k: MeshKit = MeshKit.new(30 + i)
	var cols: int = 6
	for c: int in cols:
		var u0: float = float(c) / cols
		var u1: float = float(c + 1) / cols
		var col: Color = Art.c("fold_canvas") if i % 2 == 0 else Art.c("fold_sky_pale")
		var row: Callable = func(u: float, y: float) -> Vector3: return Vector3((0.5 - u) * wide, y, 0.16 * sin(u * PI) + 0.05 * sin(y * 3.0))
		k.sheet(row.call(u0, 0.12), row.call(u1, 0.12), row.call(u1, 1.35), row.call(u0, 1.35), col)
		k.sheet(row.call(u0, 1.35), row.call(u1, 1.35), row.call(u1, 1.78), row.call(u0, 1.78), Art.c("fold_plum") if i % 2 == 0 else Art.c("fold_sky_deep"))
	n.add_child(k.node())
	region.solids.kit.cyl(a, a + Vector3.UP * 2.0, 0.12, 0.1, Art.c("wood"), 7)
	region.solids.kit.cyl(b, b + Vector3.UP * 2.0, 0.12, 0.1, Art.c("wood"), 7)
	region.solids.solid(mid + Vector3.UP * 0.9, Vector3(wide, 1.8, 0.3), Basis(Vector3.UP, n.rotation.y), false)
	_panels.append(n)
	_bulge.append(0.0)


func _make_weight() -> void:
	## A cast weight in the floor. The loose screen can be tied to it.
	var at: Vector3 = centre + dir(SCREEN_A + 42.0) * 8.4
	var k: MeshKit = MeshKit.new(3)
	k.lathe([Vector2(0.0, 0.42), Vector2(0.5, 0.42), Vector2(0.72, 0.2), Vector2(0.78, 0.0)], 10, [Art.c("slate"), Art.c("slate"), Art.c("slate_dark")])
	var m: MeshInstance3D = k.node()
	add_child(m)
	m.global_position = at
	loose_ring = ThreadRing.make("SCREEN_RING", "rope", ["WEIGHT_RING"], "bell")
	weight_ring = ThreadRing.make("WEIGHT_RING", "rope", ["SCREEN_RING"], "bell")
	for r: ThreadRing in [loose_ring, weight_ring]:
		r.enabled = func() -> bool: return ram.half == 2 and ram.is_lockable() and first.free and not first.tied
		add_child(r)
	loose_ring.global_position = centre + dir(SCREEN_A + 14.5) * 10.6
	weight_ring.global_position = at
	_tie = LinkStrip.new(0.16)
	add_child(_tie)
	_tie.visible = false
	Events.thread_linked.connect(func(from: String, _to: String, _kind: String) -> void:
		if from in ["SCREEN_RING", "WEIGHT_RING"]:
			tie_down())


func tie_down() -> void:
	first.tied = true
	_tie.visible = true
	_tie.lay(LinkStrip.arc(loose_ring.anchor(), weight_ring.global_position + Vector3.UP * 0.4, 0.05, 12), false)
	_tie.set_reveal(1.0)
	Audio.play("bridge_cross", loose_ring.global_position)


func set_loose(on: bool) -> void:
	first.set_free(on)
	_tie.visible = false


func snap_tie() -> void:
	if first.free:
		first.tied = false
		_tie.visible = false


func strike_canvas(at: Vector3) -> void:
	for i: int in _panels.size():
		if Geo.flat_distance(_panels[i].global_position, at) < 3.6:
			_bulge[i] = 1.0


func _process(delta: float) -> void:
	for i: int in _panels.size():
		if _bulge[i] > 0.0:
			_bulge[i] = move_toward(_bulge[i], 0.0, delta * 0.9)
			_panels[i].scale.z = 1.0 + 7.0 * _bulge[i] * absf(cos(_bulge[i] * 9.0))
	# The rings only show while there is something to tie.
	for r: ThreadRing in [loose_ring, weight_ring]:
		r.visible = r.enabled.call()


func rim_hit(from: Vector3, run: Vector3) -> float:
	## Distance along a run to the canvas.
	var r: float = WALL_R - 1.0
	var o: Vector3 = Geo.flat(from - centre)
	var b: float = o.dot(run)
	return maxf(-b + sqrt(maxf(b * b - o.length_squared() + r * r, 0.0)), 0.0)
