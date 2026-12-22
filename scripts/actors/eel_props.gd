class_name EelProps
extends Node3D
## What stands on the Eel's platforms: brass rails, the shutters that lock one of them, the lamp that has to be
## asked, and the rings for its key and its jaw.

const TALL: float = 2.3

var eel: LocksmithEel
var lamp: ShutterLamp
var key_ring: ThreadRing
var palm_ring: ThreadRing
var jaw_ring: ThreadRing
var latches: Array[ThreadRing] = []
var knocks: Array[Node3D] = []
## Seconds since the charge began, or -1.
var spark: float = -1.0
var _cage: StaticBody3D
var _cage_up: float = 0.0
var _where: int = -1
var _sent: bool = false
var _orb: MeshInstance3D


func _ready() -> void:
	top_level = true
	global_position = Vector3.ZERO
	_rails()
	_make_cage()
	lamp = ShutterLamp.make(3.4, 1.5)
	lamp.wait_s = eel.tune["wait_s"]
	lamp.open_s = eel.tune["palm_s"]
	add_child(lamp)
	lamp.rushed.connect(func() -> void: Events.toast.emit(Data.text("lamp_rushed")))
	key_ring = _ring("EEL_KEY", ["EEL_PALM"], true, func() -> bool: return eel.is_sparking())
	palm_ring = _ring("EEL_PALM", [], false, func() -> bool: return eel.locked >= 0)
	jaw_ring = _ring("EEL_JAW", ["EEL_LATCH"], true, func() -> bool: return eel.state == Boss.State.EXPOSED)
	for i: int in 3:
		var l: ThreadRing = _ring("EEL_LATCH", [], false, func() -> bool: return eel.state == Boss.State.EXPOSED and eel.course.platform_at(eel.head) == i)
		l.global_position = eel.region.platform(i)
		latches.append(l)
		knocks.append(_knock_post(i))
	_orb = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = 0.3
	s.height = 0.6
	_orb.mesh = s
	_orb.material_override = LinkStrip.new(0.2).material_override
	_orb.visible = false
	add_child(_orb)
	lock_platform(-1)


func _ring(id: String, to: Array, source: bool, when: Callable) -> ThreadRing:
	var r: ThreadRing = ThreadRing.make(id, "signal" if id in ["EEL_KEY", "EEL_PALM"] else "rope", to, "bell" if id in ["EEL_KEY", "EEL_PALM"] else "leaf")
	r.is_source = source
	r.enabled = when
	add_child(r)
	return r


func _rails() -> void:
	## A low curb and short posts, strong enough to stop a padlock.
	var r: float = float(eel.tune["platform_r"])
	var k: MeshKit = MeshKit.new(3)
	for i: int in 3:
		var c: Vector3 = eel.region.platform(i)
		k.push(Transform3D(Basis(Vector3.UP, deg_to_rad(eel.region.PLATFORMS[i]) + PI / 6.0), c))
		k.lathe([Vector2(r + 0.35, -1.4), Vector2(r + 0.1, -0.5), Vector2(r, -0.04), Vector2(r - 0.5, 0.0), Vector2(r - 0.9, 0.0), Vector2(0.0, 0.0)], 6, [Art.c("reef_dark"), Art.c("reef"), Art.c("nacre").darkened(0.2), Art.mat("reef_light", Art.PAVING), Art.mat("reef_light", Art.PAVING)], false)
		_inlay(k)
		for j: int in 6:
			var a: Vector3 = Vector3(cos(TAU * j / 6.0), 0, -sin(TAU * j / 6.0)) * (r - 0.22)
			var b: Vector3 = Vector3(cos(TAU * (j + 1) / 6.0), 0, -sin(TAU * (j + 1) / 6.0)) * (r - 0.22)
			k.cyl(a, a + Vector3.UP * 0.5, 0.12, 0.09, Art.c("brass_dark"), 6)
			k.ball(a + Vector3.UP * 0.56, Vector3.ONE * 0.13, Art.c("brass"), 7, 4)
			for side: Array in [[0.0, 0.36], [0.64, 1.0]]:
				k.cyl(a.lerp(b, side[0]) + Vector3.UP * 0.38, a.lerp(b, side[1]) + Vector3.UP * 0.38, 0.05, 0.05, Art.c("brass"), 6)
			k.cyl(a.lerp(b, 0.36) + Vector3.UP * 0.38, a.lerp(b, 0.36), 0.05, 0.05, Art.c("brass"), 6)
			k.cyl(a.lerp(b, 0.64) + Vector3.UP * 0.38, a.lerp(b, 0.64), 0.05, 0.05, Art.c("brass"), 6)
		k.pop()
	add_child(k.node())


func _inlay(k: MeshKit) -> void:
	## A brass keyhole in a ring of tiles, so each platform reads as a lock seen from above.
	k.ring(Vector3(0, 0.02, 0), Vector3.UP, 2.9, 0.07, Art.mat("brass", Art.BRASS), 30, 4)
	for i: int in 12:
		k.push(Transform3D(Basis(Vector3.UP, i * PI / 6.0), Vector3.ZERO))
		k.box(Vector3(0, 0.005, 3.6), Vector3(0.9, 0.03, 0.62), Art.c("tile") if i % 2 else Art.c("nacre").darkened(0.12))
		k.pop()
	k.cyl(Vector3(0, 0.0, -0.4), Vector3(0, 0.025, -0.4), 0.72, 0.72, Art.c("reef_dark"), 18)
	k.box(Vector3(0, 0.012, 0.7), Vector3(0.62, 0.026, 1.6), Art.c("reef_dark"), null, 1.0)


func _make_cage() -> void:
	_cage = StaticBody3D.new()
	_cage.collision_layer = 1
	_cage.collision_mask = 0
	var r: float = float(eel.tune["platform_r"]) * 0.8
	var k: MeshKit = MeshKit.new(8)
	for j: int in 6:
		var turn: Basis = Basis(Vector3.UP, j * PI / 3.0)
		var at: Vector3 = turn * Vector3(0, TALL / 2.0, r)
		var s: CollisionShape3D = CollisionShape3D.new()
		var b: BoxShape3D = BoxShape3D.new()
		b.size = Vector3(5.1, TALL, 0.3)
		s.shape = b
		s.transform = Transform3D(turn, at)
		_cage.add_child(s)
		k.push(Transform3D(turn, Vector3.ZERO))
		for i: int in 6:
			k.box(Vector3(0, 0.2 + i * 0.36, r), Vector3(4.9, 0.32, 0.12), Art.c("shutter") if i % 2 else Art.c("shutter").darkened(0.1))
		k.beam(Vector3(-2.3, 0.3, r + 0.12), Vector3(2.3, 2.0, r + 0.12), 0.26, 0.1, Art.c("coral"))
		k.cyl(Vector3(2.66, 0, r), Vector3(2.66, TALL + 0.3, r), 0.16, 0.13, Art.c("brass_dark"), 6)
		k.pop()
	_cage.add_child(k.node())
	add_child(_cage)


func _knock_post(i: int) -> Node3D:
	## A knocker on a post, only there while another platform is locked.
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(i)
	k.cyl(Vector3.ZERO, Vector3(0, 1.1, 0), 0.13, 0.1, Art.c("reef_dark"), 7)
	k.box(Vector3(0, 1.3, 0), Vector3(0.6, 0.6, 0.16), Art.c("shutter"))
	k.ring(Vector3(0, 1.22, 0.13), Vector3.BACK, 0.16, 0.035, Art.c("brass"), 14, 5)
	k.ball(Vector3(0, 1.06, 0.14), Vector3.ONE * 0.06, Art.c("brass"), 6, 4)
	n.add_child(k.node())
	add_child(n)
	var use: Interactable = Interactable.make("step_knock", 2.8, func() -> void: lamp.knock(), func() -> bool: return eel.locked >= 0 and lamp.shown != ShutterLamp.Sign.PALM and not lamp.waiting)
	use.in_combat = true
	use.priority = 4
	n.add_child(use)
	return n


func lock_platform(i: int) -> void:
	_where = i
	lamp.visible = i >= 0
	lamp.show_sign(ShutterLamp.Sign.BARRED, i >= 0)
	for j: int in 3:
		knocks[j].visible = i >= 0 and j != i
	palm_ring.visible = i >= 0
	if i < 0:
		return
	var c: Vector3 = eel.region.platform(i)
	_cage.global_position = c - Vector3.UP * (TALL + 0.6)
	_cage.rotation.y = deg_to_rad(eel.region.PLATFORMS[i]) + PI / 2.0
	_cage_up = 0.0
	var inward: Vector3 = Geo.flat(eel.arena_centre - c).normalized()
	lamp.global_position = c + inward * 2.6
	lamp.rotation.y = atan2(inward.x, inward.z)
	palm_ring.global_position = c + inward * 3.6 + Vector3.UP * 1.3
	for j: int in 3:
		var from: Vector3 = eel.region.platform(j)
		var to: Vector3 = Geo.flat(c - from).normalized()
		knocks[j].global_position = from + to * 1.7
		knocks[j].rotation.y = atan2(-to.x, -to.z)


func run_charge(delta: float) -> bool:
	## The charge at the key grows, then runs along the link. True when nothing more will come.
	spark += delta
	var length: float = float(eel.tune["spark_s"]) + eel.signal_bonus()
	var tool: ThreadTool = eel.world.player.thread
	_orb.visible = true
	_orb.scale = Vector3.ONE * lerpf(0.3, 1.1, clampf(spark / length, 0.0, 1.0))
	if eel.auto_pair() and spark > 1.0 and lamp.shown == ShutterLamp.Sign.PALM and tool.link_from("EEL_KEY") == null and Geo.flat_distance(key_ring.global_position, eel.world.player.global_position) < 6.0:
		tool.origin = key_ring
		tool.target = palm_ring
		tool.commit()
	var link: SignalLink = tool.link_from("EEL_KEY")
	if spark >= length and not _sent:
		_sent = true
		if link != null:
			link.send()
	return spark >= length + (1.6 if link != null else 0.25)


func stop_charge() -> void:
	spark = -1.0
	_sent = false
	_orb.visible = false


func _physics_process(delta: float) -> void:
	_cage_up = move_toward(_cage_up, 1.0 if _where >= 0 else 0.0, delta * 1.1)
	var ground: float = eel.region.platform(maxi(_where, 0)).y
	_cage.global_position.y = ground - (TALL + 0.7) * (1.0 - smoothstep(0.0, 1.0, _cage_up))
	_cage.visible = _cage_up > 0.02
	key_ring.global_position = Vector3(eel.head.x, eel.arena_centre.y, eel.head.z)
	jaw_ring.global_position = Vector3(eel.head.x, eel.arena_centre.y, eel.head.z)
	for r: ThreadRing in latches + [key_ring, palm_ring, jaw_ring]:
		r.visible = r.enabled.call()
	_orb.global_position = eel.model.key_point() + Vector3.UP * 0.7
