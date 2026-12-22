class_name Dressing
extends Node3D
## Base for an island's scenery. Everything is placed from the island's block in data/dressing_*.json with the
## shared kits, so a new island needs only a block, and a subclass for its one-off landmarks.
## Only house bodies, stall counters and big boats are solid. The rest stands clear of the routes.

var region: Region
var spec: Dictionary
var forest: Forest
var _groups: Dictionary = {}


static func block(area: String) -> Dictionary:
	## The scenery data of one island, or an empty block.
	for id: String in Data.files:
		if id.begins_with("dressing_") and Data.files[id].has(area):
			return Data.files[id][area]
	return {}


static func plant(species: String) -> Dictionary:
	for id: String in Data.files:
		if id.begins_with("dressing_") and Data.files[id].get("plants", {}).has(species):
			return Data.files[id]["plants"][species]
	push_error("No plant recipe " + species)
	return {}


static func tint(m: ShaderMaterial, spec_block: Dictionary) -> void:
	## Renames ground colours for one island: {"turf": "ash"} paints its turf with the ash colour.
	for id: String in spec_block.get("ground", {}):
		m.set_shader_parameter(id, Art.c(spec_block["ground"][id]))


func begin(r: Region) -> void:
	region = r
	spec = block(r.area)
	r.add_child(self)
	forest = Forest.new()
	add_child(forest)
	forest.plant_grove(r.terrain.cover.trees, spec.get("species", ["broadleaf"]))


func kit(group: String) -> MeshKit:
	## One mesh, and so one draw call, for each group name. "cloth" moves in the wind.
	if not _groups.has(group):
		var k: MeshKit = MeshKit.new(hash(group) % 997)
		k.grade = 0.0 if group.begins_with("cloth") else 0.13
		_groups[group] = k
	return _groups[group]


func finish() -> void:
	for id: String in _groups:
		if _groups[id].triangles() > 0:
			var n: MeshInstance3D = _groups[id].node(Art.shader("cloth") if id.begins_with("cloth") else null)
			n.name = id
			add_child(n)
	_groups.clear()


func deck(e: float, n: float) -> Vector3:
	## A point on the floor there: a built deck named in the data, or the ground.
	for d: Array in spec.get("decks", []):
		if e >= d[0] and e <= d[2] and n >= d[1] and n <= d[3]:
			return region.enu(e, n, d[4])
	return region.on_ground(e, n)


func footing(e: float, n: float, reach: float) -> Vector3:
	## The mean ground height under a building: it cuts in uphill and stands on its stone foot downhill.
	var sum: float = 0.0
	for d: Vector2 in [Vector2.ZERO, Vector2(reach, 0), Vector2(-reach, 0), Vector2(0, reach), Vector2(0, -reach)]:
		sum += region.on_ground(e + d.x, n + d.y).y
	var p: Vector3 = region.enu(e, n, 0)
	return Vector3(p.x, sum / 5.0 + 0.15, p.z)


func houses() -> void:
	## [east, north, facing, width, depth, floors, wall, roof, accent, hipped, group]
	for h: Array in spec.get("houses", []):
		var k: MeshKit = kit(h[10])
		var yaw: float = deg_to_rad(h[2])
		var at: Vector3 = footing(h[0], h[1], maxf(h[3], h[4]) * 0.5)
		k.at(at, yaw)
		TownKit.house(k, h[3], h[4], int(h[5]), Art.c(h[6]), Art.mat(h[7], Art.TILE), Art.c(h[8]), int(h[9]) == 1)
		if int(h[5]) > 1 and k.rng.randf() < 0.6:
			TownKit.balcony(k, Vector3(0, 2.95, h[4] / 2.0), 2.4)
		k.pop()
		region.solids.solid(at + Vector3.UP * 1.45 * float(h[5]), Vector3(h[3], 2.9 * float(h[5]) + 1.0, h[4]), Basis(Vector3.UP, yaw), false)


func stalls(k: MeshKit, cloth: MeshKit) -> void:
	for s: Array in spec.get("stalls", []):
		var at: Vector3 = deck(s[0], s[1])
		var yaw: float = deg_to_rad(s[2])
		PropKit.stall(k, cloth, at, yaw, s[3], Art.c(s[4]), int(s[5]))
		region.solids.solid(at + Basis(Vector3.UP, yaw) * Vector3(0, 0.5, 0.3), Vector3(s[3], 1.0, 1.0), Basis(Vector3.UP, yaw), false)


func harbour_props(k: MeshKit, cloth: MeshKit) -> void:
	for n: Array in spec.get("nets", []):
		PropKit.net_rack(k, deck(n[0], n[1]), deg_to_rad(n[2]), n[3])
	for c: Array in spec.get("clutter", []):
		PropKit.heap(k, deck(c[0], c[1]))
	for l: Array in spec.get("lamps", []):
		PropKit.lamp_post(k, deck(l[0], l[1]), deg_to_rad(l[2]), l[3])
	for b: Array in spec.get("bunting", []):
		PropKit.bunting(k, cloth, region.enu(b[0], b[1], b[2]), region.enu(b[3], b[4], b[5]), 0.055, spec["flags"])
	for q: Array in spec.get("bollards", []):
		PropKit.bollard(k, deck(q[0], q[1]))
	for q: Array in spec.get("tubs", []):
		PropKit.flower_tub(k, deck(q[0], q[1]))
	for q: Array in spec.get("piles", []):
		PropKit.pile(k, region.enu(q[0], q[1], -3.4), region.enu(q[0], q[1], q[2]))
	for b: Array in spec.get("boats", []):
		var at: Vector3 = region.enu(b[0], b[1], 0.0)
		var yaw: float = deg_to_rad(b[2])
		PropKit.rowboat(k, at, yaw, Art.c(b[3]), b[4])
		if float(b[4]) > 5.0:
			PropKit.mast(k, cloth, at, yaw, Art.c("blossom"))
			region.solids.solid(at + Vector3.UP * 0.2, Vector3(2.0, 1.4, b[4]), Basis(Vector3.UP, yaw), false)


func shore_rocks(species: String, tries: int, chance: float, low: float, high: float, sizes: Vector2) -> void:
	## Boulders scattered where the ground lies between two heights, never on a route.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(species) + tries
	var t: Terrain = region.terrain
	var spots: Array[Transform3D] = []
	for i: int in tries:
		var at: Vector3 = t.centre + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * (t.half - 6.0)
		at.y = t.height_at(at)
		if at.y < low or at.y > high or rng.randf() > chance or t.cover.route_distance(at) < 3.0 or near_dock(at):
			continue
		var s: float = rng.randf_range(sizes.x, sizes.y)
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 0.95), s)), at))
	forest.plant(species, spots, 1, 240.0, sizes.y > 1.0)


func near_dock(at: Vector3) -> bool:
	return Geo.flat_distance(at, region.berth()["pos"]) < 17.0


func cliff_rocks(species: String, step: int, sizes: Vector2) -> void:
	## Breaks up steep faces with half-buried stone, so a cliff reads as rock and not as a slope.
	var t: Terrain = region.terrain
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 311
	var spots: Array[Transform3D] = []
	for j: int in range(2, t.count - 2, step):
		for i: int in range(2, t.count - 2, step):
			var k: int = j * t.count + i
			var dx: float = t.heights[k + 1] - t.heights[k - 1]
			var dz: float = t.heights[k + t.count] - t.heights[k - t.count]
			var slope: float = sqrt(dx * dx + dz * dz) / (2.0 * t.cell)
			if slope < 0.95 or t.heights[k] < 0.6 or t.cover.route[k] < 1.8 or rng.randf() > 0.62:
				continue
			var at: Vector3 = Vector3(t.centre.x - t.half + i * t.cell, t.heights[k], t.centre.z - t.half + j * t.cell)
			var s: float = rng.randf_range(sizes.x, sizes.y)
			var out: Vector3 = Vector3(-dx, 0, -dz).normalized()
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 1.15, s)), at - out * s * 0.35 - Vector3.UP * s * 0.4))
	forest.plant(species, spots, 1, 260.0)
