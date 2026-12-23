class_name RegionDeep
extends Region
## Lantern Deep: a black reef with rooms inside it. Everything here can be stood on, climbed or opened.
## Looks that nobody can touch are in deep_dress.gd.

const PLATFORMS: Array[float] = [90.0, 210.0, 330.0]

var night_gate: ShutterGate
var side_door: ShutterGate
var eel_gate: ShutterGate
var wall_gate: ShutterGate
var sea_gate: ShutterGate
var mirror_wall: ShutterGate
var knock_lamp: ShutterLamp
var lift: Node3D
var eel: LocksmithEel
var light: InwardLight
var dress: DeepDress


func _init() -> void:
	area = "deep"


func ring_spec() -> Dictionary:
	return {"SHADE_BEAM": ["shade", "ring", ""], "BLACK_MIRROR": ["shade", "ring", ""]}


func site(id: String) -> Vector3:
	return Terrain.site(id, "deep")


func berth() -> Dictionary:
	return {"pos": site("BERTH"), "yaw": deg_to_rad(-45), "step": site("BERTH_STEP")}


func _layout() -> void:
	for n: Node in terrain.get_children():
		if n is MeshInstance3D:
			n.material_override = Art.shader("reef_ground")
	for foot: Array in ReefTower.FEET:
		solids.pillar(on_ground(foot[0], foot[1]) - Vector3.UP * 2.0, 14.0, foot[2])
	_build_dock()
	_build_gates()
	_build_tide_cave()
	_build_rooms()
	_build_eel_pool()
	_build_lift()
	_build_vaults()
	_build_mirrors()
	eel = LocksmithEel.new()
	eel.region = self
	eel.setup("MD", site("EEL_MID"))
	eel.world = App.world
	add_child(eel)
	light = InwardLight.new()
	light.region = self
	light.setup("GD", pt("GD_ARENA"))
	light.world = App.world
	add_child(light)


func _dress() -> void:
	dress = DeepDress.new()
	dress.region = self
	add_child(dress)
	dress.build()
	dress.village = DeepVillage.build(self)


func _build_dock() -> void:
	solids.plank(site("PIER_A"), site("PIER_B"), 4.2, Art.c("wood"), 0.4)
	solids.plank(enu(138, 146, 1.98), site("PIER_A") + Vector3.UP * 0.01, 4.2, Art.c("wood"), 0.4)
	for i: int in 4:
		var t: float = 0.1 + i * 0.28
		var mid: Vector3 = site("PIER_A").lerp(site("PIER_B"), t)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = mid + Geo.to_world(0.707, -0.707) * s * 2.1
			solids.kit.cyl(p + Vector3.DOWN * 4.0, p + Vector3.UP * 0.9, 0.16, 0.13, Art.c("wood_dark"), 7)


func gate(id: Vector3, wide: float, tall: float, face: Vector3) -> ShutterGate:
	var g: ShutterGate = ShutterGate.make(wide, tall, face)
	add_child(g)
	g.global_position = id
	return g


func _build_gates() -> void:
	night_gate = gate(pt("NIGHT_GATE"), 6.6, 5.0, Geo.to_world(11, 13))
	side_door = gate(enu(-54.8, 29.6, 12), 5.0, 4.0, Geo.to_world(0.16, 1))
	eel_gate = gate(enu(-46.6, -12.6, 14), 7.6, 4.4, Geo.to_world(-0.2, 1))
	wall_gate = gate(enu(-10.1, -28.0, 3), 5.4, 4.4, Geo.to_world(-0.4, 1))
	sea_gate = gate(enu(23.5, 0, 0.4), 13.2, 7.0, Geo.to_world(1, 0))
	mirror_wall = gate(enu(-117.4, 90.4, 3), 7.4, 4.6, Geo.to_world(0.08, 1))
	knock_lamp = ShutterLamp.make()
	add_child(knock_lamp)
	knock_lamp.global_position = pt("KNOCK_LAMP")
	knock_lamp.rotation.y = atan2(11, -13)


func _build_tide_cave() -> void:
	## The catwalk runs above, the tide floor below. Marked shelves stay dry.
	var wood: Color = Art.c("wood")
	var stops: Array[Vector3] = [site("CAT_A"), site("CAT_B"), site("CAT_C"), site("CAT_D"), site("CAT_E")]
	for i: int in 4:
		solids.plank(stops[i], stops[i + 1], 2.5, wood)
	for i: int in [1, 2, 3]:
		solids.block(stops[i] - Vector3.UP * 0.22, Vector3(4.6, 0.4, 3.8), Art.c("wood_dark"), 0.0, true, wood)
	for at: Vector3 in shelves():
		solids.block(at - Vector3.UP * 1.05, Vector3(3.6, 2.1, 2.8), Art.mat("reef", Art.ROCK), 0.0, true, Art.c("nacre").darkened(0.12))
	var foot: Vector3 = pt("SAFE_LADDER")
	solids.block(foot + Geo.to_world(0, -0.9) - Vector3.UP * 1.05, Vector3(5.0, 2.1, 3.6), Art.mat("reef", Art.ROCK), 0.0, true, Art.c("nacre").darkened(0.12))
	add_child(Ladder.make(foot, site("CAT_C").y - foot.y, Geo.to_world(0, -1)))
	solids.block(enu(-29.4, 41, 11.7), Vector3(3.4, 0.6, 3.6), Art.c("wood_dark"), 0.0, true, wood)
	add_child(Ladder.make(site("TIDE_EXIT"), 10.8, Geo.to_world(1, 0)))


func booth_line() -> Vector3:
	## From Omi's window towards the keeper's booth.
	return Geo.flat(pt("KEEPER_BOOTH") - pt("OMI_WINDOW")).normalized()


func shelves() -> Array[Vector3]:
	return [enu(27, 39.2, 2.8), enu(14.5, 39.0, 2.8), enu(-3, 39.0, 2.8), enu(-18.5, 39.0, 2.8)]


func kitchens() -> Array[Vector3]:
	## The three window pools in the palm hall, at water level.
	return [enu(-54, 52, 11.72), enu(-62, 42, 11.72), enu(-60, 32, 11.72)]


func _build_rooms() -> void:
	for at: Vector3 in kitchens():
		solids.pillar(at - Vector3.UP * 0.4, 0.38, 4.1)
	# The wall of switches and Una's steps.
	solids.block(enu(-23, -37.0, 6.6), Vector3(29, 8.4, 0.8), Art.mat("reef", Art.ROCK), 0.0, false)
	# Omi's hut. Its one window looks up at the keeper's booth.
	var face: Vector3 = booth_line()
	solids.block(pt("OMI_WINDOW") - face * 2.05 + Vector3.UP * 1.3, Vector3(4.2, 3.4, 4.0), Art.c("shutter").lightened(0.1), atan2(face.x, face.z), false)
	# The keeper's booth stands on the lookout.
	solids.block(pt("KEEPER_BOOTH") + Geo.to_world(-1.5, 1.5, 1.5), Vector3(3.2, 3.0, 3.2), Art.mat("reef_light", Art.ROCK), 0.4, false)


func platform(i: int) -> Vector3:
	var a: float = deg_to_rad(PLATFORMS[i])
	return site("EEL_MID") + Geo.to_world(cos(a), sin(a)) * float(Data.file("fights_r1")["MD"]["platform_out"])


func _build_eel_pool() -> void:
	## Three hexagonal platforms in a ring of water, and a plank at each door.
	var r: float = Data.file("fights_r1")["MD"]["platform_r"]
	for i: int in 3:
		var at: Vector3 = platform(i)
		var a: float = deg_to_rad(PLATFORMS[i])
		for j: int in 3:
			solids.solid(at - Vector3.UP * 0.9, Vector3(r * sqrt(3.0), 1.8, r), Basis(Vector3.UP, a + j * PI / 3.0))
	solids.plank(enu(-60.2, 18.2, 14.01), enu(-61.4, 11.6, 14.01), 2.6, Art.c("wood"))
	solids.plank(enu(-47.4, -10.6, 14.01), enu(-51.8, -6.8, 14.01), 2.6, Art.c("wood"))


func _build_lift() -> void:
	solids.plank(site("LIFT_TOP") + Geo.to_world(-0.6, 0.7, 0.01), enu(-42.3, -19.9, 14.0), 3.0, Art.c("brass_dark"))
	lift = Node3D.new()
	add_child(lift)
	lift.global_position = pt("GLASS_LIFT") + Vector3.UP * 0.06


func _build_vaults() -> void:
	## Real ceilings, so the caves are dark, the rain stays out and the camera stays in.
	var k: MeshKit = MeshKit.new(17)
	k.jitter = 0.09
	CaveKit.vault(k, {"t": "path", "p": [[68.4, 63.8], [61.8, 57.0]], "w": 2.9}, 13.4, 14.6, 23.5, 2.6)
	CaveKit.vault(k, {"t": "circle", "c": [54, 50], "r": 8.4}, 14.5, 18.8, 23.8, 7.0, [[53, 51, 1.7]])
	CaveKit.vault(k, {"t": "rect", "r": [40, 39, 45, 52.6]}, 15.0, 15.6, 24.4, 3.0)
	var holes: Array = [[8, 42, 3.2]]
	for e: float in light_wells():
		holes.append([e, 50, 1.7])
	CaveKit.vault(k, {"t": "rect", "r": [-29, 38, 38, 54]}, 16.4, 20.4, 24.6, 7.0, holes)
	CaveKit.vault(k, {"t": "rect", "r": [-39, 38.4, -31, 50]}, 17.2, 17.8, 24.4, 3.0)
	CaveKit.vault(k, {"t": "circle", "c": [-50, 42], "r": 12.4}, 17.6, 21.8, 25.0, 9.0, [[-49, 43, 2.4]])
	CaveKit.vault(k, {"t": "path", "p": [[-55, 29.6], [-59.4, 21.6]], "w": 2.2}, 17.0, 18.4, 24.4, 2.2)
	CaveKit.vault(k, {"t": "circle", "c": [-62, 0], "r": 16}, 20.4, 23.6, 25.4, 6.0, [[-62, 0, 12.2]])
	CaveKit.vault(k, {"t": "path", "p": [[-37.6, -25.2], [-35, -28.7]], "w": 3.0}, 8.4, 9.6, 23.0, 2.6)
	CaveKit.vault(k, {"t": "rect", "r": [-37, -37, -9, -27]}, 9.6, 12.2, 23.6, 5.0, [[-27, -31, 1.9], [-13, -31, 1.9]])
	CaveKit.vault(k, {"t": "path", "p": [[-10.2, -28.0], [-8.6, -24.4]], "w": 2.4}, 8.4, 9.8, 23.0, 2.2)
	CaveKit.vault(k, {"t": "path", "p": [[-117.3, 91.5], [-118, 80]], "w": 3.4}, 8.0, 9.0, 16.4, 3.0)
	CaveKit.vault(k, {"t": "circle", "c": [-118, 74], "r": 6.2}, 8.4, 10.8, 17.4, 5.0, [[-119, 73, 1.5]])
	var n: MeshInstance3D = k.node()
	add_child(n)
	n.global_position = Data.origin(area)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var s: CollisionShape3D = CollisionShape3D.new()
	var shape: ConcavePolygonShape3D = n.mesh.create_trimesh_shape()
	shape.backface_collision = true
	s.shape = shape
	body.add_child(s)
	n.add_child(body)


func _build_mirrors() -> void:
	## Each Scanner camp has one standing mirror. It hides Iri, and it takes a returned pulse.
	for camp: Dictionary in Data.file("fights_r1")["camps"]:
		if camp["region"] != "D" or not camp["creatures"].any(func(c: Array) -> bool: return c[0] == "scanner"):
			continue
		var at: Vector3 = on_ground(camp["at"][0] - 3.5, camp["at"][1] + 4.5)
		solids.block(at + Vector3.UP * 1.2, Vector3(2.8, 3.0, 0.3), Art.c("brass_dark"), 0.7, false)
		solids.kit.at(at + Vector3.UP * 1.35, 0.7)
		for s: float in [-1.0, 1.0]:
			solids.kit.box(Vector3(0, 0, 0.17 * s), Vector3(2.4, 2.4, 0.05), Art.c("nacre"))
			solids.kit.box(Vector3(1.3 * s, -0.5, 0), Vector3(0.2, 2.6, 0.7), Art.c("reef_dark"))
		solids.kit.pop()
		var r: ThreadRing = ThreadRing.make("MIRROR_" + camp["id"], "signal", [], "ring")
		add_child(r)
		r.global_position = on_ground(camp["at"][0] - 5.4, camp["at"][1] + 3.0)
		rings[r.ring_id] = r


func light_wells() -> Array[float]:
	## Where the moving pools of light cross the catwalk, in metres east.
	return [33.0, 13.0, -6.0, -22.5]


