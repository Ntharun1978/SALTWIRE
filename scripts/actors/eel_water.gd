class_name EelWater
extends Node3D
## The pool the Eel swims in, and everything it draws on it: ripples, arrows, lanes, circles and jets.

var _boss: Boss
var _ripple: FloorMark
var _rings: Array[FloorMark] = []
var _lane: FloorMark
var _circles: Array[FloorMark] = []
var _arrow: MeshInstance3D
var _jets: Array[MeshInstance3D] = []
var _jet_time: Array[float] = [9.0, 9.0, 9.0, 9.0]
var _next_splash: int = 3


func build(boss: Boss) -> void:
	_boss = boss
	top_level = true
	global_position = Vector3.ZERO
	var pool: MeshInstance3D = CaveKit.pool(17.6, Art.c("slate_dark"), 0.62)
	add_child(pool)
	pool.global_position = boss.arena_centre + Vector3.UP * LocksmithEel.WATER
	for i: int in 3:
		var m: FloorMark = FloorMark.make("ring", Vector2.ONE * 6.4)
		_rings.append(m)
		add_child(m)
	_ripple = FloorMark.make("circle", Vector2.ONE * 3.4)
	add_child(_ripple)
	_lane = FloorMark.make("lane", Vector2.ONE)
	add_child(_lane)
	for i: int in 3:
		var c: FloorMark = FloorMark.make("circle", Vector2.ONE)
		_circles.append(c)
		add_child(c)
	var k: MeshKit = MeshKit.new()
	k.jitter = 0.0
	for i: int in 3:
		var z: float = 0.9 - i * 0.85
		for s: float in [-1.0, 1.0]:
			k.sheet(Vector3(0, 0, z - 0.7), Vector3(0, 0, z - 0.25), Vector3(0.8 * s, 0, z + 0.35), Vector3(0.8 * s, 0, z - 0.1), Art.c("spark"))
	_arrow = k.node(Art.own("lampglass"), false)
	_arrow.visible = false
	add_child(_arrow)
	for i: int in 4:
		var j: MeshKit = MeshKit.new(i)
		j.lathe([Vector2(1.7, 0.0), Vector2(1.0, 0.35), Vector2(0.62, 1.3), Vector2(0.5, 2.4), Vector2(0.75, 3.1), Vector2(0.2, 3.5), Vector2(0.0, 3.4)], 11, [Art.c("slate"), Art.c("mist"), Art.c("spark"), Art.c("spark")], false)
		for d: int in 9:
			var a: float = d * 2.4
			j.ball(Vector3(cos(a) * 1.1, 1.2 + (d % 4) * 0.7, sin(a) * 1.1), Vector3.ONE * 0.13, Art.c("spark"), 5, 3)
		var n: MeshInstance3D = j.node(null, false)
		n.visible = false
		add_child(n)
		_jets.append(n)


func clear() -> void:
	for m: FloorMark in _rings + _circles + [_ripple, _lane]:
		m.visible = false
	_arrow.visible = false


func ripple(at: Vector3, t: float) -> void:
	## Rings widen from the spot where the Eel will leave the water.
	var y: Vector3 = Vector3(at.x, _boss.arena_centre.y + LocksmithEel.WATER + 0.04, at.z)
	_ripple.show_at(y, 0.0, t)
	for i: int in 3:
		var u: float = fposmod(t * 2.2 + i / 3.0, 1.0)
		_rings[i].show_at(y)
		_rings[i].param("radius", u * (0.35 + 0.6 * t))
		_rings[i].param("width", 0.07 * (1.0 - u * 0.5))


func arrow(at: Vector3, to: Vector3) -> void:
	## A chevron on the water: the next exit.
	_arrow.visible = true
	_arrow.global_position = Vector3(at.x, _boss.arena_centre.y + LocksmithEel.WATER + 0.12, at.z)
	_arrow.rotation.y = Geo.yaw_to(at, to)
	_arrow.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.012))


func lane(from: Vector3, to: Vector3, wide: float, t: float) -> void:
	var d: Vector3 = Geo.flat(to - from)
	var size: Vector2 = Vector2(wide, maxf(d.length(), 1.0))
	(_lane.mesh as PlaneMesh).size = size
	_lane.param("size", size)
	_lane.show_at(Vector3((from.x + to.x) / 2.0, _boss.arena_centre.y + 0.02, (from.z + to.z) / 2.0), atan2(-d.x, -d.z), t)


func circle(i: int, at: Vector3, r: float, t: float) -> void:
	(_circles[i].mesh as PlaneMesh).size = Vector2.ONE * r * 2.0
	_circles[i].param("size", Vector2.ONE * r * 2.0)
	_circles[i].show_at(Vector3(at.x, _boss.arena_centre.y + 0.02, at.z), 0.0, t)


func has_jet(i: int) -> bool:
	return _jet_time[i] < 2.0


func jet(i: int, at: Vector3) -> void:
	_jet_time[i] = 0.0
	_jets[i].global_position = Vector3(at.x, _boss.arena_centre.y - 0.1, at.z)
	_jets[i].visible = true


func splash(at: Vector3) -> void:
	jet(_next_splash, Vector3(at.x, at.y, at.z))
	_jets[_next_splash].global_position.y = _boss.arena_centre.y + LocksmithEel.WATER - 0.1
	Audio.play("eel_breach", at)
	Burst.at(self, Vector3(at.x, _boss.arena_centre.y + LocksmithEel.WATER, at.z), "splash")


func _process(delta: float) -> void:
	for i: int in 4:
		_jet_time[i] += delta
		if _jet_time[i] < 0.7:
			var t: float = _jet_time[i] / 0.7
			_jets[i].scale = Vector3(1.0 + 0.4 * t, maxf(sin(t * PI) * 1.1, 0.02), 1.0 + 0.4 * t)
		else:
			_jets[i].visible = false
