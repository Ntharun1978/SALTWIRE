class_name LightYard
extends Node3D
## The round floor of the Inward Light: four shutter screens with a beam collector beside each, two wall lamps,
## the beam itself and every mark on the ground.

const TALL: float = 3.0
const ANGLES: Array[float] = [45.0, 135.0, 225.0, 315.0]
const LAMPS: Array[Vector2] = [Vector2(2.5, 14.6), Vector2(2.5, -14.6)]

var boss: InwardLight
var lamps: Array[ShutterLamp] = []
var palms: Array[ThreadRing] = []
var dishes: Array[ThreadRing] = []
var standing: Array[bool] = [true, true, true, true]
## The collector that holds light, or -1.
var charged: int = -1
var _screens: Array[StaticBody3D] = []
var _up: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _bowls: Array[ShaderMaterial] = []
var _fan: FloorMark
var _spot: FloorMark
var _lane: FloorMark
var _drops: Array[FloorMark] = []
var _arrows: MeshInstance3D
var _beam: MeshInstance3D
var _pool: SpotLight3D


func _ready() -> void:
	top_level = true
	global_position = Vector3.ZERO
	for i: int in 4:
		_make_screen(i)
	for i: int in 2:
		var l: ShutterLamp = ShutterLamp.make(3.6, 1.7)
		add_child(l)
		l.global_position = boss.arena_centre + Geo.to_world(LAMPS[i].x, LAMPS[i].y, 0)
		var into: Vector3 = Geo.flat(boss.arena_centre - l.global_position)
		l.rotation.y = atan2(into.x, into.z)
		l.show_sign(ShutterLamp.Sign.BARRED, false)
		l.snap()
		lamps.append(l)
		var r: ThreadRing = ThreadRing.make("LIGHT_PALM_%d" % i, "signal", [], "bell")
		r.enabled = func() -> bool: return boss.is_waiting_for_light()
		add_child(r)
		r.global_position = l.global_position + into.normalized() * 1.6
		palms.append(r)
	_fan = FloorMark.make("fan", Vector2.ONE * float(boss.tune["beam_reach"]) * 1.45)
	_fan.param("arc", deg_to_rad(float(boss.tune["beam_arc_deg"])) / 2.0)
	_spot = FloorMark.make("circle", Vector2.ONE * float(boss.tune["claw_r"]) * 2.0)
	var lane: Vector2 = Vector2(boss.tune["scuttle_w"], boss.tune["scuttle_len"])
	_lane = FloorMark.make("lane", lane)
	for m: FloorMark in [_fan, _spot, _lane]:
		add_child(m)
	for i: int in 3:
		var d: FloorMark = FloorMark.make("circle", Vector2.ONE * float(boss.tune["glass_r"]) * 2.0)
		_drops.append(d)
		add_child(d)
	_make_arrows()
	_beam = CaveKit.shaft(Vector3.ZERO, Vector3.DOWN * 20.0, 0.7, 4.4, Art.c("coldbeam"), 1.0)
	_beam.material_override.set_shader_parameter("fall", 0.15)
	_beam.visible = false
	add_child(_beam)
	_pool = SpotLight3D.new()
	_pool.light_color = Art.c("coldbeam")
	_pool.spot_range = 24.0
	_pool.spot_angle = 15.0
	_pool.light_energy = 0.0
	add_child(_pool)


func at_angle(deg: float, out: float) -> Vector3:
	return boss.arena_centre + Geo.to_world(cos(deg_to_rad(deg)), sin(deg_to_rad(deg)), 0) * out


func screen_at(i: int) -> Vector3:
	return at_angle(ANGLES[i], float(boss.tune["screen_out"]))


func _make_screen(i: int) -> void:
	## A folding shutter in three leaves, with a brass foot.
	var b: StaticBody3D = StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var k: MeshKit = MeshKit.new(40 + i)
	k.grade = 0.12
	for j: int in 3:
		var turn: Basis = Basis(Vector3.UP, (j - 1) * 0.22)
		var at: Vector3 = Vector3((j - 1) * 1.42, TALL / 2.0, 0.16 * absf(j - 1))
		var s: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(1.5, TALL, 0.3)
		s.shape = box
		s.transform = Transform3D(turn, at)
		b.add_child(s)
		k.push(Transform3D(turn, at))
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(0.68 * side, 0, 0), Vector3(0.12, TALL, 0.2), Art.mat("brass_dark", Art.BRASS))
			k.box(Vector3(0, (TALL / 2.0 - 0.08) * side, 0), Vector3(1.4, 0.16, 0.2), Art.mat("brass", Art.BRASS))
		for q: int in 8:
			k.push(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, -1.2 + q * 0.34, 0)))
			k.box(Vector3.ZERO, Vector3(1.26, 0.36, 0.06), Art.c("shutter").lightened(0.05 * (q % 2)))
			k.pop()
		k.pop()
	k.lathe_at(Vector3(0, 0, 0.1), [Vector2(1.3, 0.0), Vector2(1.2, 0.18), Vector2(0.5, 0.26)], 9, Art.c("reef_dark"))
	b.add_child(k.node())
	add_child(b)
	b.global_position = screen_at(i)
	b.rotation.y = Geo.yaw_to(screen_at(i), boss.arena_centre)
	_screens.append(b)
	# The collector stands on the side that faces the nearer lamp.
	var turn_to: float = 24.0 if i in [0, 2] else -24.0
	var spot: Vector3 = at_angle(ANGLES[i] + turn_to, float(boss.tune["screen_out"]) + 0.9)
	var d: Node3D = Node3D.new()
	add_child(d)
	d.global_position = spot
	d.rotation.y = Geo.yaw_to(spot, boss.arena_centre)
	var c: MeshKit = MeshKit.new(i)
	c.cyl(Vector3.ZERO, Vector3(0, 1.2, 0), 0.13, 0.09, Art.mat("brass_dark", Art.BRASS), 7)
	c.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.35), Vector3(0, 1.55, 0)))
	c.lathe([Vector2(0.12, -0.1), Vector2(0.62, 0.16), Vector2(0.78, 0.42), Vector2(0.7, 0.42), Vector2(0.5, 0.2), Vector2(0.0, 0.08)], 12, [Art.mat("brass", Art.BRASS)], false)
	c.pop()
	d.add_child(c.node())
	var l: MeshKit = MeshKit.new()
	l.ball(Vector3(0, 1.68, -0.3), Vector3.ONE * 0.26, Art.c("coldbeam"), 9, 6, false)
	var glass: ShaderMaterial = Art.own("lampglass")
	glass.set_shader_parameter("power", 0.1)
	d.add_child(l.node(glass, false))
	_bowls.append(glass)
	var r: ThreadRing = ThreadRing.make("LIGHT_DISH_%d" % i, "signal", ["LIGHT_PALM_0", "LIGHT_PALM_1"], "ring")
	r.is_source = true
	r.enabled = func() -> bool: return charged == i
	add_child(r)
	r.global_position = spot + Geo.flat(spot - boss.arena_centre).normalized() * 0.9
	dishes.append(r)


func _make_arrows() -> void:
	## Three chevrons that show which way the beam will turn.
	var k: MeshKit = MeshKit.new()
	k.jitter = 0.0
	for i: int in 3:
		var a: float = deg_to_rad(22.0 + i * 9.0)
		for s: float in [-1.0, 1.0]:
			var p: Callable = func(da: float, r: float) -> Vector3: return Vector3(sin(a + da), 0, -cos(a + da)) * r
			k.sheet(p.call(0.09, 7.2), p.call(0.02, 7.2), p.call(-0.06, 7.2 + s * 0.9), p.call(0.01, 7.2 + s * 0.9), Art.c("spark"))
	var glass: ShaderMaterial = Art.own("lampglass")
	glass.set_shader_parameter("power", 0.7)
	_arrows = k.node(glass, false)
	_arrows.visible = false
	add_child(_arrows)


# Screens

func hides(at: Vector3) -> int:
	## The standing screen that covers a point from the light, or -1.
	var p: Vector3 = Geo.from_world(at - boss.arena_centre)
	var out: float = Vector2(p.x, p.y).length()
	if out < float(boss.tune["screen_out"]) + 0.2:
		return -1
	var a: float = rad_to_deg(atan2(p.y, p.x))
	for i: int in 4:
		if standing[i] and absf(wrapf(a - ANGLES[i], -180.0, 180.0)) <= float(boss.tune["hide_deg"]):
			return i
	return -1


func count() -> int:
	return standing.count(true)


func raise_all() -> void:
	standing = [true, true, true, true]


func slam(i: int) -> void:
	## Breaks one screen. When too few would be left, the claw drags up a new one instead.
	if standing[i] and count() > int(boss.tune["min_screens"]):
		standing[i] = false
		Burst.at(self, screen_at(i) + Vector3.UP, "heavy")
		return
	for j: int in [(i + 2) % 4, (i + 1) % 4, (i + 3) % 4]:
		if not standing[j]:
			standing[j] = true
			Burst.at(self, screen_at(j), "dust")
			return


# Light

func collect(i: int) -> void:
	charged = i


func clear_light() -> void:
	charged = -1
	for l: ShutterLamp in lamps:
		l.show_sign(ShutterLamp.Sign.BARRED, false)


func beam(from: Vector3, deg: float, on: bool) -> void:
	_beam.visible = on
	_pool.light_energy = 5.0 if on else 0.0
	if not on:
		return
	var to: Vector3 = at_angle(deg, 15.5) + Vector3.UP * 0.6
	_beam.global_transform = Transform3D.IDENTITY
	CaveKit.aim(_beam, from, to)
	_beam.scale = Vector3(1, from.distance_to(to) / 20.0, 1)
	_pool.look_at_from_position(from, to)


# Marks

func clear() -> void:
	for m: FloorMark in _drops + [_fan, _spot, _lane]:
		m.visible = false
	_arrows.visible = false
	beam(Vector3.ZERO, 0.0, false)


func fan(deg: float, turn: float, t: float, arrows: bool) -> void:
	var yaw: float = Geo.yaw_to(boss.arena_centre, at_angle(deg, 5.0))
	_fan.show_at(boss.arena_centre, yaw, t)
	_arrows.visible = arrows
	if arrows:
		_arrows.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(-turn, 1, 1)), boss.arena_centre + Vector3.UP * 0.16)


func spot(at: Vector3, t: float) -> void:
	_spot.show_at(Vector3(at.x, boss.arena_centre.y, at.z), 0.0, t)


func lane(to: Vector3, t: float) -> void:
	var d: Vector3 = to.normalized()
	_lane.show_at(boss.arena_centre + d * float(boss.tune["scuttle_len"]) / 2.0, atan2(-d.x, -d.z), t)


func drop(i: int, at: Vector3, t: float) -> void:
	_drops[i].show_at(Vector3(at.x, boss.arena_centre.y, at.z), 0.0, t)
	_drops[i].visible = t < 1.0


func _physics_process(delta: float) -> void:
	for r: ThreadRing in palms + dishes:
		r.visible = r.enabled.call()
	for i: int in 4:
		_up[i] = move_toward(_up[i], 1.0 if standing[i] else 0.0, delta * (1.2 if standing[i] else 6.0))
		_screens[i].global_position.y = boss.arena_centre.y - (TALL + 0.5) * (1.0 - smoothstep(0.0, 1.0, _up[i]))
		_screens[i].visible = _up[i] > 0.02
		_bowls[i].set_shader_parameter("power", 1.5 if charged == i else 0.1)
