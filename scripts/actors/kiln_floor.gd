class_name KilnFloor
extends Node3D
## The working floor of the annealing chamber: four stone baffles, four black panels and four cooling nozzles.

var region: RegionKiln
var tune: Dictionary
var panels: Array[ThreadRing] = []
var nozzles: Array[ThreadRing] = []
var heat: Array[float] = [0.0, 0.0, 0.0, 0.0]
var baffles: Array[AnimatableBody3D] = []
var _up: Array[bool] = [true, true, true, true]
var _shown: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _ghost: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _slabs: Array[ShaderMaterial] = []
var _outlines: Array[FloorMark] = []
var _spray: CPUParticles3D


static func make(r: RegionKiln, numbers: Dictionary) -> KilnFloor:
	var f: KilnFloor = KilnFloor.new()
	f.region = r
	f.tune = numbers
	return f


func _ready() -> void:
	var names: Array = [[], []]
	for i: int in 4:
		names[0].append("GB_PANEL_%d" % (i + 1))
		names[1].append("GB_NOZZLE_%d" % (i + 1))
	for i: int in 4:
		_panel(i, names)
		_nozzle(i, names)
		_baffle(i)
	_spray = Steam.make(26, 1.3, 3.6, 1.2)
	_spray.one_shot = true
	_spray.explosiveness = 0.7
	add_child(_spray)


static func ray(bearing: float) -> Vector3:
	## East is 0, north is 90 degrees.
	return Geo.to_world(cos(bearing), sin(bearing), 0.0)


func _panel(i: int, names: Array) -> void:
	var at: Vector3 = ray(TAU * i / 4.0) * float(tune["panel_r"])
	var k: MeshKit = MeshKit.new(4)
	k.box(Vector3(0, 0.02, 0), Vector3(2.9, 0.10, 2.9), Art.c("brass_dark"), null, 0.97)
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.68, 0.68]:
			k.box(Vector3(x, 0.07, z), Vector3(1.26, 0.10, 1.26), Art.c("basalt"), null, 0.95)
	var mat: ShaderMaterial = Art.own("glaze")
	var n: MeshInstance3D = k.node(mat)
	add_child(n)
	n.position = at
	n.rotation.y = TAU * i / 4.0
	_slabs.append(mat)
	var r: ThreadRing = ThreadRing.make(names[0][i], "signal", names[1], "drum")
	r.is_source = true
	r.enabled = is_hot.bind(i)
	add_child(r)
	r.position = at + Vector3.UP * 0.1
	panels.append(r)
	var o: FloorMark = FloorMark.make("ring", Vector2.ONE * 4.2)
	o.param("width", 0.03)
	add_child(o)
	_outlines.append(o)


func _nozzle(i: int, names: Array) -> void:
	var bearing: float = TAU * i / 4.0 + deg_to_rad(float(tune["nozzle_turn"]))
	var at: Vector3 = ray(bearing) * float(tune["nozzle_r"])
	var r: ThreadRing = ThreadRing.make(names[1][i], "signal", names[0], "drum")
	add_child(r)
	r.position = at
	nozzles.append(r)
	# A blue standpipe behind the ring, bent over like a shower.
	var k: MeshKit = MeshKit.new()
	var out: Vector3 = ray(bearing)
	var across: Vector3 = out.cross(Vector3.UP)
	k.tube(PackedVector3Array([out * 1.3, out * 1.3 + Vector3.UP * 2.2, out * 1.0 + Vector3.UP * 2.75, out * 0.45 + Vector3.UP * 2.75]), [0.11], 8, [Art.c("glass_blue")])
	k.push(Transform3D(Basis(across, -0.7), out * 0.45 + Vector3.UP * 2.75))
	k.lathe([Vector2(0.10, 0.12), Vector2(0.14, 0.0), Vector2(0.34, -0.16), Vector2(0.38, -0.24), Vector2(0.0, -0.22)], 12, [Art.c("brass_dark"), Art.c("brass"), Art.c("brass"), Art.c("brass"), Art.c("glass_light")])
	k.pop()
	k.ring(out * 1.3 + Vector3.UP * 1.1, Vector3.UP, 0.13, 0.05, Art.c("brass"), 10, 5)
	var n: MeshInstance3D = k.node()
	n.position = at
	add_child(n)


func _baffle(i: int) -> void:
	var bearing: float = TAU * (i + 0.5) / 4.0
	var b: AnimatableBody3D = AnimatableBody3D.new()
	b.sync_to_physics = false
	b.collision_layer = 1
	var s: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.8, 3.0, float(tune["baffle_w"]))
	s.shape = box
	s.position.y = 1.4
	b.add_child(s)
	var k: MeshKit = MeshKit.new(i + 3)
	var w: float = float(tune["baffle_w"])
	k.box(Vector3(0, 0.2, 0), Vector3(1.1, 0.5, w + 0.4), Art.mat("basalt", Art.BLOCK))
	k.box(Vector3(0, 1.6, 0), Vector3(0.72, 2.6, w), Art.mat("kiln_rock", Art.BLOCK), null, 0.94)
	k.box(Vector3(0, 2.95, 0), Vector3(0.95, 0.24, w + 0.1), Art.mat("basalt_light", Art.BLOCK))
	k.ring(Vector3(-0.40, 1.7, 0), Vector3.RIGHT, 0.55, 0.06, Art.mat("brass", Art.BRASS), 16, 5)
	b.add_child(k.node())
	add_child(b)
	b.position = ray(bearing) * float(tune["baffle_r"])
	b.rotation.y = bearing
	baffles.append(b)


func is_hot(i: int) -> bool:
	return heat[i] > 0.5


func reset() -> void:
	## Everything as it was before the first breath.
	heat.fill(0.0)
	_ghost.fill(0.0)
	_up.fill(true)


func retire() -> void:
	## Everybody's kiln now. The baffles sink and the rings go dark.
	_up.fill(false)
	for r: ThreadRing in panels + nozzles:
		r.visible = false


func cool() -> void:
	heat.fill(0.0)


func warm(i: int) -> void:
	if not is_hot(i):
		heat[i] = 1.0
		Audio.play("hot_glass", panels[i].global_position, 0.8)


func pretend(i: int) -> void:
	## The false flame has passed. Only an outline lights up.
	_ghost[i] = 1.0


func quench(i: int, nozzle: int) -> void:
	heat[i] = 0.0
	Audio.play("cold_shock", panels[i].global_position)
	for at: Vector3 in [panels[i].global_position, nozzles[nozzle].global_position + Vector3.UP * 1.4]:
		Burst.at(region, at, "splash")
	_spray.global_position = panels[i].global_position + Vector3.UP * 0.3
	_spray.restart()


func bearing_of(i: int, from: Vector3, baffle: bool) -> float:
	var n: Node3D = baffles[i] if baffle else panels[i]
	return Geo.yaw_to(from, n.global_position)


func keep_two(near: Vector3) -> void:
	## Second half: two baffles sink. The one closest to Iri always stays, and so does the one across from it.
	var best: int = 0
	for i: int in 4:
		if Geo.flat_distance(baffles[i].global_position, near) < Geo.flat_distance(baffles[best].global_position, near):
			best = i
	for i: int in 4:
		_up[i] = i == best or i == (best + 2) % 4


func covers(from: Vector3, to: Vector3) -> bool:
	## A standing baffle between the furnace and this spot.
	return shield(from, to) >= 0


func shield(from: Vector3, to: Vector3) -> int:
	for i: int in 4:
		if not _up[i] or baffles[i].position.y < -0.9:
			continue
		var side: Vector3 = baffles[i].global_basis.z * float(tune["baffle_w"]) * 0.5
		var a: Vector3 = baffles[i].global_position - side
		var b: Vector3 = baffles[i].global_position + side
		if Geometry2D.segment_intersects_segment(Vector2(from.x, from.z), Vector2(to.x, to.z), Vector2(a.x, a.z), Vector2(b.x, b.z)) != null:
			return i
	return -1


func _physics_process(delta: float) -> void:
	for i: int in 4:
		baffles[i].position.y = move_toward(baffles[i].position.y, 0.0 if _up[i] else -3.4, delta * 4.5)
		_shown[i] = move_toward(_shown[i], heat[i], delta * (3.0 if heat[i] > 0.5 else 1.2))
		_ghost[i] = move_toward(_ghost[i], 0.0, delta * 0.45)
		panels[i].lit = maxf(panels[i].lit, heat[i])
		_slabs[i].set_shader_parameter("heat", _shown[i])
		_slabs[i].set_shader_parameter("frost", _ghost[i])
		_outlines[i].visible = _ghost[i] > 0.05 or is_hot(i)
		if _outlines[i].visible:
			_outlines[i].show_at(panels[i].global_position)
			_outlines[i].param("radius", 0.94 if is_hot(i) else 0.7 + 0.24 * _ghost[i])
