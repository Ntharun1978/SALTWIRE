class_name RainrootDressing
extends Dressing
## Rainroot's scenery: the mangrove forest and its village, the canopy walk, the arena pool, the aqueduct, the
## cistern floor and the upside-down tree.

var tree: UpsideTree


static func build(r: Region) -> RainrootDressing:
	var d: RainrootDressing = RainrootDressing.new()
	d.begin(r)
	d.shore_rocks("boulder", 1500, 0.35, -1.0, 1.2, Vector2(0.5, 2.0))
	d.shore_rocks("reeds", 1800, 0.5, 0.5, 1.4, Vector2(0.9, 1.3))
	d.cliff_rocks("boulder", 2, Vector2(1.2, 2.6))
	var bamboo: Array[Transform3D] = []
	for q: Array in d.spec["bamboo"]:
		bamboo.append(Transform3D(Basis(Vector3.UP, q[0]), r.on_ground(q[0], q[1])))
	d.forest.plant("bamboo", bamboo)
	d.houses()
	d.harbour_props(d.kit("village"), d.kit("village_fine"), d.kit("cloth"))
	d._canopy_walk()
	d._arena(d.kit("arena"))
	d._aqueduct(d.kit("aqueduct"))
	d._cistern(d.kit("cistern"))
	d._landmark(d.kit("crown"))
	d.finish()
	return d


func _canopy_walk() -> void:
	var k: MeshKit = kit("canopy")
	var stops: Array[Vector3] = [Terrain.site("CANOPY_A"), Terrain.site("CANOPY_B"), Terrain.site("CANOPY_C"), Terrain.site("CANOPY_D")]
	for i: int in 3:
		var dir: Vector3 = (stops[i + 1] - stops[i]).normalized()
		PropKit.rope_rail(k, stops[i] + dir * 2.4, stops[i + 1] - dir * (2.4 if i < 2 else 0.4), 1.7)
		# Each landing hangs from the branches above it.
		for q: Vector2 in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]:
			var foot: Vector3 = stops[i] + Vector3(q.x, 0, q.y).rotated(Vector3.UP, 0.62)
			k.beam(foot, foot + Vector3(-q.x * 0.35, 8.5, -q.y * 0.35), 0.06, 0.06, Art.c("rope"))
			k.box(foot + Vector3.UP * 0.1, Vector3(0.24, 0.3, 0.24), Art.c("wood_dark"))
	# The gate's posts and beam, with the drum that lifts it.
	k.push(Transform3D(Basis(Vector3.UP, 0.12), Terrain.site("GATE")))
	for z: float in [-4.5, 4.5]:
		k.box(Vector3(0, 1.8, z), Vector3(1.3, 7.6, 1.1), Art.mat("stone_warm", Art.BLOCK))
		k.box(Vector3(0, 5.8, z), Vector3(1.6, 0.4, 1.4), Art.c("stone"))
	k.beam(Vector3(0, 6.3, -5.4), Vector3(0, 6.3, 5.4), 0.7, 0.6, Art.mat("bark_light", Art.BARK))
	k.pop()


func _arena(k: MeshKit) -> void:
	var c: Vector3 = region.pt("MA_ARENA")
	water_disc(Vector3(c.x, 7.84, c.z), 10.9)
	for i: int in 30:
		if k.rng.randf() < 0.14:
			continue
		k.push(Transform3D(Basis(Vector3.UP, -TAU * i / 30.0), Vector3(c.x, 7.86, c.z)))
		k.box(Vector3(11.4, 0, 0), Vector3(k.rng.randf_range(0.9, 1.3), 0.42, 2.2), Art.c("stone_warm").lightened(k.rng.randf_range(-0.05, 0.12)))
		k.pop()


func _aqueduct(k: MeshKit) -> void:
	var a: Vector3 = Terrain.site("AQUEDUCT_START")
	var b: Vector3 = Terrain.site("AQUEDUCT_END")
	var dir: Vector3 = Geo.flat(b - a).normalized()
	var span: float = Geo.flat_distance(a, b) / 4.0
	for i: int in 4:
		var mid: Vector3 = a + dir * span * (i + 0.5)
		var low: float = minf(region.terrain.height_at(mid - dir * span * 0.5), region.terrain.height_at(mid + dir * span * 0.5))
		var tall: float = clampf(a.y - 1.0 - low + 0.6, 5.2, 13.0)
		k.push(Transform3D(Basis(Vector3.UP, atan2(-dir.z, dir.x)), Vector3(mid.x, a.y - 1.0 - tall, mid.z)))
		ArchKit.arch(k, span, tall, 2.2, Art.c("stone_warm"))
		k.pop()
	# Low kerbs hold a run of water along one side, and it spills where the stone is broken.
	var side: Vector3 = Vector3(-dir.z, 0, dir.x)
	for i: int in 16:
		var p: Vector3 = a.lerp(b, (i + 0.5) / 16.0)
		for s: float in [-1.0, 1.0]:
			if k.rng.randf() < 0.85:
				k.push(Transform3D(Basis(Vector3.UP, atan2(-dir.z, dir.x)), p + side * s * 1.5 + Vector3.UP * 0.1))
				k.box(Vector3.ZERO, Vector3(2.0, 0.36, 0.36), Art.c("stone").lightened(0.05 * (i % 2)))
				k.pop()
	for u: float in [0.02, 0.52]:
		var top: Vector3 = a.lerp(b, u) + side * 1.6 + Vector3.UP * 0.05
		var foot: Vector3 = top + side * 1.8
		foot.y = region.terrain.height_at(foot)
		water_fall(top, foot, 1.3)
		water_disc(foot + Vector3.UP * 0.12, 2.0)


func _cistern(k: MeshKit) -> void:
	## A round floor of old stone. The rim stays below two metres, so the camera is free in the fight.
	var c: Vector3 = region.pt("GA_ARENA")
	var rings: Array = [[0.0, 3.4, "stone"], [3.4, 8.6, "stone_warm"], [8.6, 13.6, "stone"]]
	for q: Array in rings:
		for i: int in 36:
			var a: Vector3 = Vector3(cos(TAU * i / 36.0), 0, -sin(TAU * i / 36.0))
			var b: Vector3 = Vector3(cos(TAU * (i + 1) / 36.0), 0, -sin(TAU * (i + 1) / 36.0))
			var up: Vector3 = c + Vector3.UP * 0.05
			k.quad(up + a * float(q[1]), up + b * float(q[1]), up + b * float(q[0]), up + a * float(q[0]), Art.mat(q[2], Art.PAVING))
		if q[0] > 0.0:
			for i: int in 28:
				k.push(Transform3D(Basis(Vector3.UP, TAU * i / 28.0), c + Vector3.UP * 0.03))
				k.box(Vector3(q[0], 0, 0), Vector3(0.34, 0.09, TAU * float(q[0]) / 28.0 * 0.95), Art.mat("brass_dark", Art.BRASS))
				k.pop()
	for i: int in 40:
		k.push(Transform3D(Basis(Vector3.UP, TAU * i / 40.0), c))
		if k.rng.randf() < 0.86:
			k.box(Vector3(14.3, 0.05, 0), Vector3(1.2, 0.34, 2.1), Art.c("stone_dark").lightened(k.rng.randf_range(0.0, 0.12)))
		k.pop()
	for i: int in 9:
		var a: float = TAU * i / 9.0 + 0.2
		var at: Vector3 = c + Vector3(cos(a), 0, -sin(a)) * 18.0
		if Geo.flat_distance(at, region.pt("GA_PAD")) < 7.0 or Geo.flat_distance(at, region.pt("CROWN_RING_1")) < 6.0:
			continue
		k.at(Vector3(at.x, region.terrain.height_at(at), at.z), -a)
		k.box(Vector3(0, 0.6, 0), Vector3(1.3, 1.4, 1.3), Art.mat("stone_warm", Art.BLOCK), Art.c("moss"), 0.94)
		k.box(Vector3(0.1, 1.42, 0), Vector3(1.0, 0.3, 1.1), Art.c("stone_dark"), Art.c("moss"))
		k.pop()


func _landmark(k: MeshKit) -> void:
	var foot: Vector3 = Terrain.site("TREE")
	foot.y = region.terrain.height_at(foot)
	tree = UpsideTree.make(foot)
	add_child(tree)
	region.solids.pillar(foot - Vector3.UP * 2.0, 14.0, 7.0)
	# Living struts from the trunk to the two landings.
	var bark: Color = Art.mat("bark_light", Art.BARK)
	for q: Array in [["DISC_CROWN_NEST", 16.0, 1.3], ["CROWN_RING_2", 12.0, 1.1], ["CROWN_RING_2", 5.0, 0.7]]:
		var to: Vector3 = region.pt(q[0]) + Vector3.DOWN * 1.0
		var out: Vector3 = Geo.flat(to - foot).normalized()
		var from: Vector3 = Vector3(foot.x, to.y - float(q[1]), foot.z) + out * 2.5
		var pts: PackedVector3Array = []
		var rad: Array[float] = []
		for i: int in 8:
			var u: float = i / 7.0
			pts.append(from.lerp(to, u) + Vector3.DOWN * 5.0 * u * (1.0 - u))
			rad.append(lerpf(float(q[2]), float(q[2]) * 0.35, u))
		k.tube(pts, rad, 7, [bark], true, true)
	var rain: Weather = Weather.make({"tint": "glow", "power": 0.9, "box": [46, 70, 46], "drift": [0, 9.0, 0], "stretch": [0.10, 2.4]}, 91)
	rain.follows = false
	add_child(rain)
	rain.global_position = foot + Vector3.UP * 38.0
	weather.append(rain)


func rain_falls() -> void:
	## The guardian is free: the rain that climbed comes down again.
	for w: Weather in weather:
		if w.material_override.get_shader_parameter("wander") == 0.0:
			w.turn(-1.0)
