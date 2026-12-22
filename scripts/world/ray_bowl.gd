class_name RayBowl
extends Node3D
## The amphitheatre stage: two cloth-covered receivers, the harmless echo shadows and the Chorus Ray.

const REACH: float = 13.5

var region: RegionFold
var centre: Vector3
var ray: ChorusRay
var receivers: Array[ThreadRing] = []
var charged: Array[bool] = [false, false]
var echoes: Array[MeshInstance3D] = []
var shadow: MeshInstance3D
var _covers: Array[Node3D] = []
var _bars: Array[Node3D] = []
var _swell: PackedFloat32Array = [0.0, 0.0]


func _ready() -> void:
	centre = region.pt("GC_ARENA")
	for i: int in 2:
		_make_receiver(i)
	shadow = _shadow(0.42)
	for i: int in 2:
		echoes.append(_shadow(0.26))
	ray = ChorusRay.new()
	ray.bowl = self
	ray.setup("GC", centre)
	ray.world = App.world
	add_child(ray)


func _make_receiver(i: int) -> void:
	var at: Vector3 = region.pt("RAY_WOOL_%d" % (i + 1))
	var back: Vector3 = Geo.flat(at - centre).normalized()
	var yaw: float = Geo.yaw_to(at, centre)
	var k: MeshKit = MeshKit.new(40 + i)
	var foot: Vector3 = back * 1.3
	k.push(Transform3D(Basis(Vector3.UP, yaw), foot))
	k.cyl(Vector3(0, 0, 0), Vector3(0, 1.7, 0), 0.2, 0.15, Art.c("fold_plum"), 8)
	k.box(Vector3(0, 0.12, 0), Vector3(1.5, 0.24, 1.5), Art.c("fold_paper"))
	k.push(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 2.3, 0.3)))
	FoldKit.horn(k, 1.3, 1.25, Art.c("fold_cream"), Art.c("fold_horn_in"), 0.0, 16)
	k.pop()
	k.pop()
	var base: MeshInstance3D = k.node()
	add_child(base)
	base.global_position = at
	region.solids.pillar(at + foot, 2.4, 0.5)
	region.solids.screen(at + foot + Vector3(0, 2.9, 0) - back * 0.7, 1.05)
	# The cloth over its mouth swells when it holds a pulse.
	var cover: Node3D = Node3D.new()
	add_child(cover)
	cover.global_position = at + foot + Basis(Vector3.UP, yaw) * Vector3(0, 2.74, -0.95)
	cover.rotation = Vector3(0.35, yaw, 0)
	var c: MeshKit = MeshKit.new(50 + i)
	c.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	c.lathe([Vector2(0.0, 0.36), Vector2(0.5, 0.3), Vector2(0.95, 0.14), Vector2(1.24, -0.04), Vector2(1.3, -0.2)], 18, [Art.c("fold_wool"), Art.c("fold_wool"), Art.c("fold_wool"), Art.c("fold_plum_pale"), Art.c("fold_plum")])
	c.pop()
	cover.add_child(c.node(Art.own("solid")))
	_covers.append(cover)
	var b: MeshKit = MeshKit.new(60 + i)
	FoldKit.bars(b, [true, true, true], Art.c("fold_cream"), Art.c("fold_cream"))
	var bars: Node3D = b.node()
	add_child(bars)
	bars.global_position = at + foot + Vector3.UP * 3.9
	bars.rotation.y = yaw
	_bars.append(bars)
	var r: ThreadRing = ThreadRing.make("RAY_WOOL_%d" % (i + 1), "signal", [], "bell")
	r.enabled = func() -> bool: return not charged[i]
	region.add_child(r)
	r.global_position = at
	receivers.append(r)


func _shadow(dark: float) -> MeshInstance3D:
	## A flat manta on the floor.
	var k: MeshKit = MeshKit.new()
	k.jitter = 0.0
	var c: Color = Color(0.1, 0.1, 0.2)
	var out: Array[Vector2] = [Vector2(0, -4.4), Vector2(1.6, -3.4), Vector2(4.5, -1.6), Vector2(7.2, 1.4), Vector2(4.2, 1.8), Vector2(1.8, 3.4), Vector2(0.3, 4.6), Vector2(0.15, 9.0)]
	for s: float in [-1.0, 1.0]:
		for i: int in out.size() - 1:
			var a: Vector3 = Vector3(out[i].x * s, 0, out[i].y)
			var b: Vector3 = Vector3(out[i + 1].x * s, 0, out[i + 1].y)
			if s < 0.0:
				k.tri(Vector3(0, 0, 1), a, b, c, false)
			else:
				k.tri(Vector3(0, 0, 1), b, a, c, false)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.08, 0.09, 0.2, dark)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n: MeshInstance3D = k.node(m, false)
	add_child(n)
	n.visible = false
	return n


func lay_shadow(n: MeshInstance3D, at: Vector3, yaw: float, size: float) -> void:
	n.visible = true
	n.global_position = floor_at(at) + Vector3.UP * 0.07
	n.rotation = Vector3(0, yaw, 0)
	n.scale = Vector3.ONE * size


func floor_at(at: Vector3) -> Vector3:
	var p: Vector3 = centre + Geo.flat(at - centre).limit_length(16.0)
	return Vector3(p.x, centre.y, p.z)


func set_charged(i: int, on: bool) -> void:
	charged[i] = on
	if on:
		_swell[i] = 1.0


func clear() -> void:
	set_charged(0, false)
	set_charged(1, false)


func both() -> bool:
	return charged[0] and charged[1]


func _process(delta: float) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	for i: int in 2:
		_swell[i] = move_toward(_swell[i], 0.55 if charged[i] else 0.0, delta * 1.2)
		_covers[i].scale = Vector3.ONE + Vector3(0.1, 0.1, 1.6) * (_swell[i] + (0.12 * sin(t * 7.0) if charged[i] else 0.0))
		_bars[i].scale = Vector3(1, maxf(_swell[i] * 1.6, 0.02), 1)
		_bars[i].visible = _swell[i] > 0.02
