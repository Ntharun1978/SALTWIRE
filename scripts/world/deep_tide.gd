class_name DeepTide
extends Node3D
## The two ways through the tide cave. Pools of light sweep across the catwalk. Below, the marks on the wall
## rise for three seconds, then a wave carries Iri to the foot of the safe ladder. Neither can kill or trap her.

enum Wave {CALM, RISE, EAST, WEST}

const WEST_END: float = -29.0
const EAST_END: float = 34.0

var world: Node
var region: RegionDeep
var tune: Dictionary = Data.file("fights_r1")["deep"]
var wave: Wave = Wave.CALM
var clock: float = 0.0
## The crest, in metres east.
var crest: float = WEST_END
var riding: bool = false
var carried: int = 0
## One entry for each well: where its pool is now and whether it is lit.
var pools: Array[Dictionary] = []
var _time: float = 0.0
var _water: MeshInstance3D
var _front: Node3D
var _marks: Array[Node3D] = []


func _ready() -> void:
	_water = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(70, 17.6)
	_water.mesh = plane
	var mat: ShaderMaterial = Art.own("tide_pool")
	mat.set_shader_parameter("tint", Art.c("slate"))
	mat.set_shader_parameter("body", 0.55)
	_water.material_override = mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	_front = Node3D.new()
	var k: MeshKit = MeshKit.new(6)
	var rows: Array[PackedVector3Array] = []
	for i: int in 15:
		var z: float = -8.4 + i * 1.2
		var h: float = 1.0 + 0.16 * sin(i * 1.7)
		rows.append(PackedVector3Array([Vector3(-3.6, 0.0, z), Vector3(-2.0, 0.55 * h, z), Vector3(-0.5, 1.2 * h, z), Vector3(0.35, 1.42 * h, z), Vector3(0.85, 1.2 * h, z), Vector3(0.7, 0.8 * h, z), Vector3(0.5, 0.0, z)]))
	k.grid(rows, [Art.c("slate")], false)
	for i: int in 26:
		k.ball(Vector3(0.45 + 0.4 * sin(i * 2.1), 1.36 + 0.14 * sin(i * 1.3), -8.2 + i * 0.64), Vector3(0.36, 0.2, 0.42), Art.c("spark"), 6, 4)
	_front.add_child(k.node(null, false))
	add_child(_front)
	for e: float in [-24.0, -10.0, 6.0, 20.0, 32.0]:
		_marks.append(_gauge(e))
	for i: int in region.light_wells().size():
		_make_pool(i)
	_lay()


func _gauge(e: float) -> Node3D:
	## A row of notches on the south wall and a float that climbs them.
	var post: MeshKit = MeshKit.new(3)
	post.box(Vector3(0, 1.1, 0), Vector3(0.5, 2.4, 0.16), Art.c("reef_light"))
	for i: int in 6:
		post.box(Vector3(0, 0.25 + i * 0.3, 0.1), Vector3(0.44 if i % 2 else 0.28, 0.05, 0.05), Art.c("nacre"))
	var n: MeshInstance3D = post.node()
	add_child(n)
	n.global_position = region.enu(e, 38.6, 1.2)
	n.rotation.y = PI
	var k: MeshKit = MeshKit.new(4)
	k.jitter = 0.0
	k.box(Vector3(0, 0, 0.2), Vector3(0.8, 0.14, 0.14), Art.c("spark"))
	k.ball(Vector3(0, 0, 0.24), Vector3(0.17, 0.17, 0.17), Art.c("coral").lightened(0.2), 9, 6)
	var bob: MeshInstance3D = k.node(null, false)
	n.add_child(bob)
	return bob


func _make_pool(i: int) -> void:
	var spot: SpotLight3D = SpotLight3D.new()
	spot.light_color = Art.c("coldbeam")
	spot.spot_range = 30.0
	spot.spot_angle = 13.0
	spot.spot_attenuation = 0.5
	spot.light_energy = 5.0
	add_child(spot)
	var beam: MeshInstance3D = CaveKit.shaft(Vector3.ZERO, Vector3.DOWN * 12.0, 0.7, tune["pool_r_m"], Art.c("coldbeam"), 0.5)
	beam.material_override.set_shader_parameter("fall", 0.3)
	add_child(beam)
	pools.append({"at": Vector3.ZERO, "lit": 0.0, "spot": spot, "beam": beam, "e": region.light_wells()[i], "shift": i * 0.31})


func _physics_process(delta: float) -> void:
	_time += delta
	for p: Dictionary in pools:
		_sweep(p, delta)
	_tide(delta)
	_lay()


# Pools of light

func catwalk_y(e: float) -> float:
	var stops: Array[Vector3] = [region.site("CAT_A"), region.site("CAT_B"), region.site("CAT_C"), region.site("CAT_D"), region.site("CAT_E")]
	var x: float = region.enu(e, 0, 0).x
	for i: int in 4:
		if x <= stops[i].x and x >= stops[i + 1].x:
			return lerpf(stops[i].y, stops[i + 1].y, inverse_lerp(stops[i].x, stops[i + 1].x, x))
	return stops[0].y


func _sweep(p: Dictionary, delta: float) -> void:
	## South to north across the catwalk, then dark for a moment.
	var move: float = tune["pool_move_s"]
	var whole: float = move + float(tune["pool_rest_s"])
	var t: float = fposmod(_time / whole + float(p["shift"]), 1.0) * whole / move
	var lit: float = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.92, 1.0, t))
	var at: Vector3 = region.enu(p["e"], lerpf(43.0, 53.4, clampf(t, 0.0, 1.0)), catwalk_y(p["e"]))
	p["at"] = at
	p["lit"] = lit
	var top: Vector3 = region.enu(p["e"], 50, 22.5)
	p["spot"].global_position = top
	p["spot"].look_at(at, Vector3.FORWARD)
	p["spot"].light_energy = 5.0 * lit
	p["spot"].visible = lit > 0.01
	CaveKit.aim(p["beam"], to_local(top), to_local(at))
	p["beam"].scale = Vector3(1, top.distance_to(at) / 12.0, 1)
	p["beam"].material_override.set_shader_parameter("power", 0.5 * lit)
	if in_light(p, world.player.global_position):
		world.player.combat.hurt_field(delta)


func in_light(p: Dictionary, at: Vector3) -> bool:
	return p["lit"] > 0.5 and Geo.flat_distance(at, p["at"]) < float(tune["pool_r_m"]) and absf(at.y - p["at"].y) < 1.6 and not ShadeCorridor.covers(get_tree(), at)


# The tide

func below(at: Vector3) -> bool:
	## On the tide floor, where the wave runs. Shelves and the ladder foot are above it.
	var p: Vector3 = Geo.from_world(at - Data.origin(region.area))
	return p.x > WEST_END and p.x < EAST_END and p.y > 37.0 and p.y < 55.0 and p.z < 1.2 + float(tune["tide_height_m"])


func in_cave() -> bool:
	var p: Vector3 = Geo.from_world(world.player.global_position - Data.origin(region.area))
	return p.x > WEST_END and p.x < EAST_END + 4.0 and p.y > 37.0 and p.y < 55.0 and p.z < 7.0


func _tide(delta: float) -> void:
	clock += delta
	match wave:
		Wave.CALM:
			if not in_cave():
				clock = 0.0
			elif clock >= float(tune["tide_calm_s"]):
				_next(Wave.RISE)
				Audio.play("tide_rise", world.player.global_position)
		Wave.RISE:
			if clock >= float(tune["tide_rise_s"]):
				_next(Wave.EAST)
				Events.shake.emit(0.15)
		Wave.EAST, Wave.WEST:
			# It runs in to the east wall, turns, and runs back, always towards the ladder from where it catches her.
			var t: float = clampf(clock / float(tune["tide_run_s"]), 0.0, 1.0)
			var before: float = crest
			crest = lerpf(WEST_END, EAST_END, t if wave == Wave.EAST else 1.0 - t)
			_try_carry(before)
			if t >= 1.0:
				_next(Wave.WEST if wave == Wave.EAST else Wave.CALM)


func _next(to: Wave) -> void:
	wave = to
	clock = 0.0


func _try_carry(before: float) -> void:
	var p: Player = world.player
	var e: float = Geo.from_world(p.global_position - Data.origin(region.area)).x
	var foot: float = Geo.from_world(region.pt("SAFE_LADDER") - Data.origin(region.area)).x
	var passed: bool = e >= minf(before, crest) - 0.3 and e <= maxf(before, crest) + 0.3
	var right_way: bool = e < foot if wave == Wave.EAST else e >= foot
	if riding or not passed or not right_way or not below(p.global_position) or p.state in [Player.State.TALK, Player.State.CLIMB, Player.State.DOWN, Player.State.MANTLE]:
		return
	_carry(p)


func _carry(p: Player) -> void:
	riding = true
	carried += 1
	Audio.play("bridge_cross", p.global_position, 0.6)
	var a: Vector3 = p.global_position
	var b: Vector3 = region.pt("SAFE_LADDER") + Geo.to_world(0, -1.3, 0.1)
	await p.ride([a, a.lerp(b, 0.15) + Vector3.UP * 1.0, a.lerp(b, 0.8) + Vector3.UP * 1.2, b + Vector3.UP * 0.5, b] as Array[Vector3], tune["tide_ride_s"])
	riding = false
	Dialogue.request("D1_TIDE")


func _lay() -> void:
	var height: float = tune["tide_height_m"]
	var up: float = 0.0
	match wave:
		Wave.RISE: up = clampf(clock / float(tune["tide_rise_s"]), 0.0, 1.0)
		Wave.EAST: up = 1.0
		Wave.WEST: up = 1.0 - 0.8 * clampf(clock / float(tune["tide_run_s"]), 0.0, 1.0)
		Wave.CALM: up = 0.2 * (1.0 - smoothstep(0.0, 1.6, clock))
	for b: Node3D in _marks:
		b.position.y = 0.2 + height * up
	_water.visible = up > 0.01
	_water.global_position = region.enu(2.5, 46, 1.12 + 0.42 * up)
	_front.visible = wave in [Wave.EAST, Wave.WEST]
	_front.global_position = region.enu(crest, 46, 1.15)
	_front.rotation.y = 0.0 if wave == Wave.EAST else PI
