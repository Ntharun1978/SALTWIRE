class_name Dressing
extends Node3D
## Base for an island's scenery. Everything is placed from the island's block in data/dressing_*.json with the
## shared kits, so a new island needs only a block, and a subclass for its one-off landmarks.
## Only house bodies, stall counters and big boats are solid. The rest stands clear of the routes.

var region: Region
var spec: Dictionary
var forest: Forest
var weather: Array[Weather] = []
var restored: bool = false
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
	Events.quest_completed.connect(func(_id: String) -> void: _heal())
	_heal.call_deferred()
	forest = Forest.new()
	r.keep_far(forest)
	forest.plant_grove(r.terrain.cover.trees, spec.get("species", ["broadleaf"]))
	for t: Dictionary in r.terrain.cover.trees:
		r.solids.pillar(t["at"] - Vector3.UP, 6.0, float(spec.get("trunk_m", 0.4)) * float(t["size"]))
	for w: Dictionary in spec.get("weather", []):
		var n: Weather = Weather.make(w, weather.size() + 60)
		n.home = r.terrain
		add_child(n)
		weather.append(n)
	_shafts()
	add_child(SmallLife.make(self))


func _heal() -> void:
	## Once the island's guardian is free, the island shows it: the `restored` block in the data changes its light
	## and plants, and on_restored() does what only this island has.
	if restored or App.world == null or App.world.sky == null or not QuestBook.has_grant("world_%s_restored" % region.id):
		return
	restored = true
	var after: Dictionary = spec.get("restored", {})
	for g: GroundCover in App.world.sky.plants:
		if g.terrain == region.terrain:
			g.bloom(after)
	for w: Dictionary in after.get("weather", []):
		var n: Weather = Weather.make(w, weather.size() + 60)
		n.home = region.terrain
		add_child(n)
		weather.append(n)
	on_restored()


func on_restored() -> void:
	pass


func kit(group: String) -> MeshKit:
	## One mesh, and so one draw call, for each group name. "cloth" moves in the wind. Names that end in "fine"
	## hold small detail: no shadow, and not drawn from far away.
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
			if id.ends_with("fine"):
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.visibility_range_end = 190.0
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


func _shafts() -> void:
	## Beams of sun at places named in the data: [east, north, width, length].
	var rows: Array = spec.get("shafts", [])
	if rows.is_empty():
		return
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var n: PackedVector3Array = []
	var down: Vector3 = Basis.from_euler(Vector3(deg_to_rad(float(spec.get("air", {}).get("sun_pitch", SeaSky.SUN_PITCH))), deg_to_rad(SeaSky.SUN_YAW), 0)) * Vector3.FORWARD
	for q: Array in rows:
		var foot: Vector3 = region.on_ground(q[0], q[1], -0.5)
		var top: Vector3 = foot - down * float(q[3])
		for turn: float in [0.0, PI / 3.0, -PI / 3.0]:
			var side: Vector3 = Vector3.UP.cross(down).normalized().rotated(down, turn) * float(q[2]) / 2.0
			for c: Array in [[top - side * 0.6, 0, 0], [top + side * 0.6, 1, 0], [foot + side, 1, 1], [top - side * 0.6, 0, 0], [foot + side, 1, 1], [foot - side, 0, 1]]:
				v.append(c[0])
				uv.append(Vector2(c[1], c[2]))
				n.append(side.cross(down).normalized())
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var i: MeshInstance3D = MeshInstance3D.new()
	i.mesh = m
	i.material_override = Art.shader("shaft")
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)


func water_disc(centre: Vector3, r: float) -> void:
	## A still round pool with a pale edge.
	_water([[centre, r]], [])


func water_fall(top: Vector3, foot: Vector3, wide: float) -> void:
	_water([], [[top, foot, wide]])


func _water(discs: Array, falls: Array) -> void:
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var n: PackedVector3Array = []
	for d: Array in discs:
		for i: int in 40:
			var a: Vector3 = Vector3(cos(TAU * i / 40.0), 0, sin(TAU * i / 40.0))
			var b: Vector3 = Vector3(cos(TAU * (i + 1) / 40.0), 0, sin(TAU * (i + 1) / 40.0))
			var r: float = d[1]
			for q: Array in [[Vector3.ZERO, 0.0], [a * r * 0.86, 0.0], [b * r * 0.86, 0.0], [a * r * 0.86, 0.0], [a * r, 1.0], [b * r, 1.0], [a * r * 0.86, 0.0], [b * r, 1.0], [b * r * 0.86, 0.0]]:
				v.append(Vector3(d[0]) + q[0])
				uv.append(Vector2(q[0].x, q[0].z))
				uv2.append(Vector2(q[1], 0.0))
				n.append(Vector3.UP)
	for f: Array in falls:
		var top: Vector3 = f[0]
		var foot: Vector3 = f[1]
		var out: Vector3 = Geo.flat(foot - top)
		var side: Vector3 = Vector3(-out.z, 0, out.x).normalized() * float(f[2]) / 2.0
		var last: Vector3 = top
		for s: int in 6:
			var u: float = (s + 1) / 6.0
			var p: Vector3 = Vector3(lerpf(top.x, foot.x, sqrt(u)), lerpf(top.y, foot.y, u), lerpf(top.z, foot.z, sqrt(u)))
			var long: float = top.y - foot.y
			for q: Array in [[last - side, 0.0, u - 1.0 / 6.0], [last + side, 1.0, u - 1.0 / 6.0], [p + side, 1.0, u], [last - side, 0.0, u - 1.0 / 6.0], [p + side, 1.0, u], [p - side, 0.0, u]]:
				v.append(q[0])
				uv.append(Vector2(q[1] * float(f[2]), q[2] * long))
				uv2.append(Vector2(smoothstep(0.75, 1.0, q[2]) * 0.9, 1.0))
				n.append(out.normalized())
			last = p
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var i: MeshInstance3D = MeshInstance3D.new()
	i.mesh = m
	var mat: ShaderMaterial = Art.shader("pool")
	mat.set_shader_parameter("body", Art.sky("sea_mid"))
	mat.set_shader_parameter("light_tone", Art.sky("sea_shallow"))
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)


func houses() -> void:
	## [east, north, facing, width, depth, floors, wall, roof, accent, hipped, group]
	for h: Array in spec.get("houses", []):
		var k: MeshKit = kit(h[10])
		var yaw: float = deg_to_rad(h[2])
		var at: Vector3 = footing(h[0], h[1], maxf(h[3], h[4]) * 0.5)
		var fine: MeshKit = kit(h[10] + "_fine")
		k.at(at, yaw)
		fine.at(at, yaw)
		TownKit.house(k, fine, h[3], h[4], int(h[5]), Art.c(h[6]), Art.mat(h[7], Art.TILE), Art.c(h[8]), int(h[9]) == 1)
		if int(h[5]) > 1 and k.rng.randf() < 0.6:
			TownKit.balcony(fine, Vector3(0, 2.95, h[4] / 2.0), 2.4)
		k.pop()
		fine.pop()
		region.solids.solid(at + Vector3.UP * 1.45 * float(h[5]), Vector3(h[3], 2.9 * float(h[5]) + 1.0, h[4]), Basis(Vector3.UP, yaw), false)


func stalls(k: MeshKit, fine: MeshKit, cloth: MeshKit) -> void:
	for s: Array in spec.get("stalls", []):
		var at: Vector3 = deck(s[0], s[1])
		var yaw: float = deg_to_rad(s[2])
		PropKit.stall(k, fine, cloth, at, yaw, s[3], Art.c(s[4]), int(s[5]))
		region.solids.solid(at + Basis(Vector3.UP, yaw) * Vector3(0, 0.5, 0.3), Vector3(s[3], 1.0, 1.0), Basis(Vector3.UP, yaw), false)


func harbour_props(k: MeshKit, fine: MeshKit, cloth: MeshKit) -> void:
	for n: Array in spec.get("nets", []):
		PropKit.net_rack(fine, deck(n[0], n[1]), deg_to_rad(n[2]), n[3])
	for c: Array in spec.get("clutter", []):
		PropKit.heap(k, deck(c[0], c[1]))
	for l: Array in spec.get("lamps", []):
		PropKit.lamp_post(k, deck(l[0], l[1]), deg_to_rad(l[2]), l[3])
	for b: Array in spec.get("bunting", []):
		PropKit.bunting(fine, cloth, region.enu(b[0], b[1], b[2]), region.enu(b[3], b[4], b[5]), 0.055, spec["flags"])
	for q: Array in spec.get("bollards", []):
		PropKit.bollard(fine, deck(q[0], q[1]))
	for q: Array in spec.get("tubs", []):
		PropKit.flower_tub(fine, deck(q[0], q[1]))
	for q: Array in spec.get("piles", []):
		PropKit.pile(k, region.enu(q[0], q[1], -3.4), region.enu(q[0], q[1], q[2]))
	for b: Array in spec.get("boats", []):
		var at: Vector3 = region.enu(b[0], b[1], 0.0)
		var yaw: float = deg_to_rad(b[2])
		PropKit.rowboat(fine, at, yaw, Art.c(b[3]), b[4])
		if float(b[4]) > 5.0:
			PropKit.mast(fine, cloth, at, yaw, Art.c("blossom"))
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


func cliff_rocks(species: String, step: int, sizes: Vector2, sink: float = 0.4) -> void:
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
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 1.15, s)), at - out * s * 0.35 - Vector3.UP * s * sink))
	forest.plant(species, spots, 1, 260.0)
