extends Node
## Samples walkable ground: rays find every level, a capsule finds room to stand, sweeps find walls between neighbours.
## The islands are sampled with their gates shut and again with them open. What only the open ones allow carries a rule.

const TOP_M: float = 62.0
const LOW_M: float = -0.6
const MAX_STEP: float = 0.85
const EIGHT: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]
const G: Dictionary = WayMap.Ground

var spec: Dictionary = Data.file("ways")
var space: PhysicsDirectSpaceState3D
var region: Region
var map: WayMap
var flat_ok: float = cos(deg_to_rad(42.5))
## Fine squares before merging.
var at: PackedVector3Array = []
var cell_of: PackedInt32Array = []
var over: Array[PackedInt32Array] = []
var kind: PackedByteArray = []
## Eight links per square: 0 none, 1 always, n + 2 behind rule n.
var link: Array[PackedInt32Array] = []
## Ways that only the open gates allow and no gate accounts for.
var strays: PackedVector3Array = []
var _capsule: PhysicsShapeQueryParameters3D
var _ray: PhysicsRayQueryParameters3D


func bake(only: PackedStringArray) -> void:
	SaveStore.dir = "user://bake"
	Settings.path = "user://bake.cfg"
	SaveStore.new_game(1)
	QuestBook.complete("Q_00")
	QuestBook.set_puzzle("bell_reply", true)
	SaveStore.state["scene_queue"].clear()
	App.enter_world()
	App.world.nav.set_process(false)
	_probes()
	if "pictures" in only:
		for id: String in App.world.regions:
			_picture(App.world.regions[id])
		return
	for id: String in App.world.regions:
		region = App.world.regions[id]
		if only.is_empty() or region.area in only:
			await _island()
			_picture(region)
	if only.is_empty() or "sea" in only:
		await _sea()


func _probes() -> void:
	var c: CapsuleShape3D = CapsuleShape3D.new()
	c.radius = 0.3
	c.height = 1.3
	_capsule = PhysicsShapeQueryParameters3D.new()
	_capsule.shape = c
	_capsule.collision_mask = 1
	_ray = PhysicsRayQueryParameters3D.new()
	_ray.collision_mask = 1


func _wait(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame


func _island() -> void:
	var t0: int = Time.get_ticks_msec()
	var post: Vector3 = Data.point(region.area, spec["seeds"][region.area][0])
	App.world.player.place(post + Vector3.UP * 0.2, 0.0)
	App.world.player.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(5)
	space = get_viewport().world_3d.direct_space_state
	var half: float = region.terrain.half
	_grid(region.area, 1.0, Vector2(region.terrain.centre.x - half, region.terrain.centre.z - half), int(half * 2.0), int(half * 2.0))
	_find_levels()
	_join(false)
	_open_gates()
	await _wait(230)
	_find_levels()
	_join(true)
	_classify()
	var rides: Array[Dictionary] = _rides()
	var keep: PackedByteArray = _reached(rides)
	_finish(keep, rides, 8)
	if not strays.is_empty():
		print("  %d links have no gate, such as %s" % [strays.size(), strays.slice(0, 6)])
	print("%s: %d fine squares, %d kept, %d in the map, %d links, %d rides, %.1f s" % [region.area, at.size(), keep.count(1), map.spots.size(), map.link_to.size(), map.ride_from.size(), (Time.get_ticks_msec() - t0) / 1000.0])


func _grid(area: String, cell: float, corner: Vector2, wide: int, deep: int) -> void:
	map = WayMap.new()
	map.area = area
	map.cell = cell
	map.corner = corner
	map.wide = wide
	map.deep = deep
	at.clear()
	cell_of.clear()
	kind.clear()
	link.clear()
	over.clear()
	over.resize(wide * deep)
	strays.clear()


func _open_gates() -> void:
	match region.id:
		"A": region.get("gate").global_position.y -= 8.0
		"B":
			for g: Node3D in region.get("_gates").values():
				g.global_position.y -= 9.0
		"C":
			for g: FoldGate in [region.get("sound_gate"), region.get("organ_gate")]:
				g.set_open(true)
			region.get("stair").lower()
		"D":
			for g: Node in region.find_children("*", "ShutterGate", true, false):
				(g as ShutterGate).set_open(true, true)


# Levels

func _cast(from: Vector3, to: Vector3) -> Dictionary:
	_ray.from = from
	_ray.to = to
	return space.intersect_ray(_ray)


func _fits(p: Vector3) -> bool:
	_capsule.transform.origin = p + Vector3.UP * 0.96
	_capsule.motion = Vector3.ZERO
	return space.intersect_shape(_capsule, 1).is_empty()


func _find_levels() -> void:
	for j: int in map.deep:
		for i: int in map.wide:
			var mid: Vector3 = Vector3(map.corner.x + (i + 0.5) * map.cell, 0, map.corner.y + (j + 0.5) * map.cell)
			for shift: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
				var y: float = TOP_M
				for level: int in 6:
					var hit: Dictionary = _cast(Vector3(mid.x + shift.x, y, mid.z + shift.y), Vector3(mid.x + shift.x, LOW_M, mid.z + shift.y))
					if hit.is_empty():
						break
					y = hit["position"].y - 0.25
					if hit["normal"].y >= flat_ok:
						_add_level(j * map.wide + i, hit["position"])


func _add_level(c: int, p: Vector3) -> void:
	for n: int in over[c]:
		if absf(at[n].y - p.y) < 1.2:
			return
	if not _fits(p):
		return
	over[c].append(at.size())
	at.append(p)
	cell_of.append(c)
	kind.append(G.OPEN)
	link.append(PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0]))


# Links

func _join(open: bool) -> void:
	for a: int in at.size():
		for d: int in 4:
			var i: int = cell_of[a] % map.wide + EIGHT[d].x
			var j: int = cell_of[a] / map.wide + EIGHT[d].y
			if i < 0 or i >= map.wide or j >= map.deep:
				continue
			for b: int in over[j * map.wide + i]:
				if link[a][d] != 0 or absf(at[a].y - at[b].y) > MAX_STEP * 1.45 or not _walk_between(at[a], at[b]):
					continue
				var mark: int = 1 if not open else _rule_at((at[a] + at[b]) / 2.0)
				link[a][d] = mark
				link[b][d + 4] = mark
				_ends(a, d, b)


var _to: Dictionary = {}


func _ends(a: int, d: int, b: int) -> void:
	_to[a * 8 + d] = b
	_to[b * 8 + d + 4] = a


func _walk_between(a: Vector3, b: Vector3) -> bool:
	## Ground all the way, no step higher than a short hop, and no wall.
	var top: float = maxf(a.y, b.y)
	var last: float = a.y
	for t: float in [0.25, 0.5, 0.75, 1.0]:
		var y: float = b.y
		if t < 1.0:
			var p: Vector3 = a.lerp(b, t)
			var hit: Dictionary = _cast(Vector3(p.x, top + 0.7, p.z), Vector3(p.x, minf(a.y, b.y) - 0.5, p.z))
			if hit.is_empty() or hit["normal"].y < flat_ok:
				return false
			y = hit["position"].y
		if absf(y - last) > MAX_STEP:
			return false
		last = y
	for n: int in 2:
		# Once low over the ground, once lifted for a short step.
		var lift: float = 0.96 if n == 0 else 0.96 + absf(a.y - b.y)
		_capsule.transform.origin = Vector3(a.x, a.y + lift if n == 0 else top + 0.96, a.z)
		_capsule.motion = Vector3(b.x - a.x, b.y - a.y if n == 0 else 0.0, b.z - a.z)
		if space.cast_motion(_capsule)[0] >= 0.999:
			return true
	return false


func _rule_at(p: Vector3) -> int:
	var best: String = "?"
	for g: Dictionary in spec["gates"].get(region.area, []):
		if place(g["at"]).distance_to(p) < float(g["r"]):
			best = g["when"]
	if best == "?":
		strays.append(Geo.from_world(p - Data.origin(region.area)).snappedf(0.1))
		return 0
	if not best in map.rules:
		map.rules.append(best)
	return map.rules.find(best) + 2


func place(v: Variant) -> Vector3:
	if v is Array:
		return region.enu(v[0], v[1], v[2]) if v.size() > 2 else region.on_ground(v[0], v[1])
	return Data.point(region.area, v) if Data.has_point(region.area, v) else Terrain.site(v, region.area)


# Kinds of ground

func _classify() -> void:
	var roads: Array = _roads()
	var river: bool = region.area == "kiln"
	for n: int in at.size():
		var p: Vector3 = at[n]
		var up: float = p.y - region.terrain.height_at(p)
		var e: Vector2 = Vector2(p.x - Data.origin(region.area).x, Data.origin(region.area).z - p.z)
		var k: int = G.OPEN
		if up > 0.12:
			k = G.ROAD
		for r: Array in roads:
			if k != G.ROAD and e.distance_to(Geometry2D.get_closest_point_to_segment(e, r[0], r[1])) < r[2]:
				k = G.ROAD
		var full: bool = true
		for d: int in 8:
			full = full and link[n][d] == 1
		if not full:
			k = G.EDGE
		if p.y < -0.05:
			k = G.WADE
		if river:
			for g: HotGlass in get_tree().get_nodes_in_group("hot_glass"):
				if g.holds(p) and not g.is_river:
					k = G.HOT
			if region.get("glass").river_gap(p) < 0.4 and up < 0.42:
				_shut(n, spec["hazards"]["kiln_river"])
		elif region.area == "deep":
			var h: Array = spec["hazards"]["deep_tide"]
			if e.x > h[0] and e.x < h[2] and e.y > h[1] and e.y < h[3] and p.y < h[4]:
				k = G.TIDE
		kind[n] = k


func _shut(n: int, rule: String) -> void:
	if not rule in map.rules:
		map.rules.append(rule)
	for d: int in 8:
		if link[n][d] != 0:
			link[n][d] = map.rules.find(rule) + 2
			link[_to[n * 8 + d]][(d + 4) % 8] = link[n][d]


func _roads() -> Array:
	var out: Array = []
	var trails: Array = Dressing.block(region.area).get("paths", []) if region.area != "bellwake" else []
	for f: Dictionary in region.terrain.features():
		if f["t"] == "path" and f["p"][0].size() > 2 and f["p"].all(func(q: Array) -> bool: return q[2] > 0.0) and f["p"].size() < 13:
			trails = trails + [f]
	for t: Dictionary in trails:
		for i: int in t["p"].size() - 1:
			out.append([Vector2(t["p"][i][0], t["p"][i][1]), Vector2(t["p"][i + 1][0], t["p"][i + 1][1]), float(t["w"])])
	return out


# Ladders and rides

func _fine_near(p: Vector3, reach: float = 3.0) -> int:
	var best: int = -1
	var best_d: float = reach
	for n: int in at.size():
		var d: float = Geo.flat_distance(at[n], p) + absf(at[n].y - p.y) * 1.5
		if d < best_d:
			best = n
			best_d = d
	return best


func _rides() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for l: Node in region.find_children("*", "Ladder", true, false):
		var ladder: Ladder = l
		var when: String = ""
		for o: Dictionary in spec["ladders"].get(region.area, []):
			if place(o["at"]).distance_to(ladder.bottom()) < float(o["r"]):
				when = o["when"]
		out.append({"a": ladder.bottom() + ladder.out * 0.6, "b": ladder.exit_top(), "kind": "ladder", "when": when, "both": true})
	for r: Dictionary in spec["rides"].get(region.area, []):
		out.append({"a": place(r["from"]), "b": place(r["to"]), "kind": r["kind"], "when": r["when"], "both": r.get("both", false)})
	for r: Dictionary in out:
		r["na"] = _fine_near(r["a"])
		r["nb"] = _fine_near(r["b"])
		if r["na"] < 0 or r["nb"] < 0:
			print("  no ground at an end of the %s from %s to %s (%d %d)" % [r["kind"], Geo.from_world(r["a"] - Data.origin(region.area)), Geo.from_world(r["b"] - Data.origin(region.area)), r["na"], r["nb"]])
	return out.filter(func(r: Dictionary) -> bool: return r["na"] >= 0 and r["nb"] >= 0)


func _reached(rides: Array[Dictionary]) -> PackedByteArray:
	var seen: PackedByteArray = []
	seen.resize(at.size())
	var todo: Array[int] = []
	for s: String in spec["seeds"][region.area]:
		var n: int = _fine_near(place(s))
		if n < 0:
			print("  seed %s has no ground" % s)
		else:
			todo.append(n)
	while not todo.is_empty():
		var n: int = todo.pop_back()
		if seen[n] == 1:
			continue
		seen[n] = 1
		for d: int in 8:
			if link[n][d] != 0:
				todo.append(_to[n * 8 + d])
		for r: Dictionary in rides:
			if r["na"] == n:
				todo.append(r["nb"])
			elif r["nb"] == n:
				todo.append(r["na"])
	return seen


# The corner map

func _picture(r: Region) -> void:
	## Red is land against sea, with the coast at one half. Green is where paths run. Blue is height.
	var m: WayMap = load("res://data/ways_%s.res" % r.area)
	var img: Image = Image.create_empty(m.wide / 2, m.deep / 2, false, Image.FORMAT_RGB8)
	region = r
	var roads: Array = _roads()
	for j: int in m.deep / 2:
		for i: int in m.wide / 2:
			var p: Vector3 = Vector3(m.corner.x + i * 2 + 1, 0, m.corner.y + j * 2 + 1)
			var h: float = r.terrain.height_at(p)
			var deck: float = 0.0
			for c: int in [j * 2 * m.wide + i * 2, j * 2 * m.wide + i * 2 + 1, (j * 2 + 1) * m.wide + i * 2, (j * 2 + 1) * m.wide + i * 2 + 1]:
				for k: int in range(m.cell_start[c], m.cell_start[c + 1]):
					var spot: Vector3 = m.spots[m.cell_node[k]]
					if spot.y > r.terrain.height_at(spot) + 0.35:
						deck += 0.25
			var e: Vector2 = Vector2(p.x - Data.origin(r.area).x, Data.origin(r.area).z - p.z)
			var gap: float = INF
			for road: Array in roads:
				gap = minf(gap, e.distance_to(Geometry2D.get_closest_point_to_segment(e, road[0], road[1])) - road[2] * 0.6)
			var land: float = clampf(0.5 + (h - 0.05) / 3.0, 0.0, 1.0)
			img.set_pixel(i, j, Color(maxf(land, minf(deck, 1.0)), maxf(clampf(1.0 - gap / 2.4, 0.0, 1.0), minf(deck, 1.0)), clampf(h / 50.0, 0.0, 1.0)))
	img.save_png("res://assets/map/corner_%s.png" % r.area)
	print("%s: corner map %s" % [r.area, img.get_size()])


# The sea

func _sea() -> void:
	## Cells of four metres with room for the hull, and a berth of water kept from every coast.
	var t0: int = Time.get_ticks_msec()
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = -lo
	for id: String in App.world.regions:
		var o: Vector3 = Data.origin(Data.area_of(id))
		var out: float = float(Data.region(id)["waters"]) + 40.0
		lo = lo.min(Vector2(o.x, o.z) - Vector2.ONE * out)
		hi = hi.max(Vector2(o.x, o.z) + Vector2.ONE * out)
	lo = (lo / 64.0).floor() * 64.0
	_grid("sea", 4.0, lo, ceili((hi.x - lo.x) / 64.0) * 16, ceili((hi.y - lo.y) / 64.0) * 16)
	var hull: SphereShape3D = SphereShape3D.new()
	hull.radius = 2.4
	_capsule.shape = hull
	map.rules = PackedStringArray(["grant:northern_channel", "puzzle:bell_reply"])
	var rule: PackedByteArray = []
	SaveStore.state["claimed"].append("Q_40")
	for id: String in App.world.regions:
		var home: Vector3 = Data.origin(Data.area_of(id))
		App.world.player.place(home + Vector3.UP * 90.0, 0.0)
		await _wait(4)
		space = get_viewport().world_3d.direct_space_state
		for c: int in over.size():
			var p: Vector3 = Vector3(lo.x + (c % map.wide + 0.5) * 4.0, 0, lo.y + (c / map.wide + 0.5) * 4.0)
			if App.world.region_at(p) == id and _afloat(p):
				var need: int = _fog_rule(p)
				if need < 0:
					continue
				over[c].append(at.size())
				at.append(p)
				cell_of.append(c)
				kind.append(G.SEA)
				link.append(PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0]))
				rule.append(need)
	for a: int in at.size():
		for d: int in 4:
			var i: int = cell_of[a] % map.wide + EIGHT[d].x
			var j: int = cell_of[a] / map.wide + EIGHT[d].y
			if i < 0 or i >= map.wide or j >= map.deep or over[j * map.wide + i].is_empty():
				continue
			var b: int = over[j * map.wide + i][0]
			link[a][d] = maxi(rule[a], rule[b]) + 1
			link[b][d + 4] = link[a][d]
			_ends(a, d, b)
	for a: int in at.size():
		for d: int in 8:
			if link[a][d] == 0 and _land_beside(a):
				kind[a] = G.SHORE
	var all: PackedByteArray = []
	all.resize(at.size())
	all.fill(1)
	_finish(all, [], 16)
	print("sea: %d fine squares, %d in the map, %d links, %.1f s" % [at.size(), map.spots.size(), map.link_to.size(), (Time.get_ticks_msec() - t0) / 1000.0])


func _afloat(p: Vector3) -> bool:
	for shift: Vector3 in [Vector3.ZERO, Vector3(2.4, 0, 0), Vector3(-2.4, 0, 0), Vector3(0, 0, 2.4), Vector3(0, 0, -2.4)]:
		if App.world.ground_height(p + shift) > -0.7:
			return false
	_capsule.transform.origin = p + Vector3.UP * 1.9
	_capsule.motion = Vector3.ZERO
	return space.intersect_shape(_capsule, 1).is_empty()


func _fog_rule(p: Vector3) -> int:
	## 0 for open water, 1 while the northern channel is shut, 2 inside the veil of Bellwake, -1 outside the sea.
	if App.world.fog_return(p) != Vector3.ZERO:
		return -1
	SaveStore.state["puzzle"]["bell_reply"] = false
	SaveStore.state["claimed"].erase("Q_40")
	var early: bool = App.world.fog_return(p) == Vector3.ZERO
	SaveStore.state["claimed"].append("Q_40")
	var hidden: bool = App.world.fog_return(p) != Vector3.ZERO
	SaveStore.state["puzzle"]["bell_reply"] = true
	return 0 if early else 2 if hidden else 1


func _land_beside(a: int) -> bool:
	return App.world.ground_height(at[a]) > -3.0 or not range(8).all(func(k: int) -> bool: return App.world.ground_height(at[a] + Vector3(cos(k * PI / 4), 0, sin(k * PI / 4)) * 8.0) < -0.7)


# Merging and writing

func _finish(keep: PackedByteArray, rides: Array[Dictionary], biggest: int) -> void:
	var into: PackedInt32Array = []
	into.resize(at.size())
	into.fill(-1)
	var size: int = biggest
	while size > 1:
		for j: int in range(0, map.deep - size + 1, size):
			for i: int in range(0, map.wide - size + 1, size):
				for first: int in over[j * map.wide + i]:
					_merge(first, size, keep, into)
		size /= 2
	for n: int in at.size():
		if keep[n] == 1 and into[n] < 0:
			into[n] = map.spots.size()
			map.spots.append(at[n].snappedf(0.0625))
			map.ground.append(kind[n])
	_write_links(into)
	map.cell_start.append(0)
	for c: int in over.size():
		for n: int in over[c]:
			if into[n] >= 0:
				map.cell_node.append(into[n])
		map.cell_start.append(map.cell_node.size())
	for r: Dictionary in rides:
		if into[r["na"]] >= 0 and into[r["nb"]] >= 0:
			map.ride_from.append(into[r["na"]])
			map.ride_to.append(into[r["nb"]])
			map.ride_ends.append_array([r["a"], r["b"]])
			map.ride_kind.append(r["kind"])
			map.ride_rule.append(r["when"])
			map.ride_both.append(1 if r["both"] else 0)
	var why: int = ResourceSaver.save(map, "res://data/ways_%s.res" % map.area, ResourceSaver.FLAG_COMPRESS)
	if why != OK:
		push_error("Could not write the map of %s (%d)" % [map.area, why])
	_to.clear()


func _merge(first: int, size: int, keep: PackedByteArray, into: PackedInt32Array) -> void:
	## Joins a square of cells that is open on every side, of one kind and nearly flat.
	var mine: PackedInt32Array = []
	var row: int = first
	var sum: Vector3 = Vector3.ZERO
	for j: int in size:
		var n: int = row
		for i: int in size:
			if n < 0 or keep[n] == 0 or into[n] >= 0 or kind[n] != kind[first] or absf(at[n].y - at[first].y) > minf(0.5 * size, 2.0):
				return
			for d: int in 8:
				if link[n][d] != 1:
					return
			mine.append(n)
			sum += at[n]
			if i == 0:
				row = _to.get(n * 8 + 1, -1)
			n = _to.get(n * 8, -1)
	for n: int in mine:
		into[n] = map.spots.size()
	map.spots.append((sum / mine.size()).snappedf(0.0625))
	map.ground.append(kind[first])


func _write_links(into: PackedInt32Array) -> void:
	var sets: Array[Dictionary] = []
	for n: int in map.spots.size():
		sets.append({})
	for n: int in at.size():
		if into[n] < 0:
			continue
		for d: int in 8:
			var mark: int = link[n][d]
			if mark == 0:
				continue
			var b: int = into[_to[n * 8 + d]]
			if b < 0 or b == into[n]:
				continue
			var had: int = sets[into[n]].get(b, 99)
			sets[into[n]][b] = mini(had, mark)
	map.link_start.append(0)
	for n: int in sets.size():
		var near: Array = sets[n].keys()
		near.sort()
		for b: int in near:
			map.link_to.append(b - n)
			map.link_rule.append(int(sets[n][b]) - 1)
		map.link_start.append(map.link_to.size())
