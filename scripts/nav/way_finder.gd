class_name WayFinder
extends RefCounted
## Finds ways over the sampled ground. It runs on a worker thread and touches nothing in the scene:
## every question arrives as a dictionary, see Navigator.question().

const ISLANDS_KEPT: int = 2
const GATE_TOLL: float = 400.0

var _maps: Dictionary = {}
## Area to {star, gated, last}. A star is a graph of one island, so only a few are kept.
var _graphs: Dictionary = {}
var _clock: int = 0
var _way: PackedByteArray = []
## Ways from a dock to a goal do not depend on where Iri is, so they are remembered while the gates stay as they are.
var _inland: Dictionary = {}


func find(q: Dictionary) -> WayRoute:
	var began: int = Time.get_ticks_usec()
	var r: WayRoute = _find(q)
	r.goal = q["goal"]
	r.cost_ms = (Time.get_ticks_usec() - began) / 1000.0
	return r


func map_of(area: String) -> WayMap:
	if not _maps.has(area):
		var path: String = "res://data/ways_%s.res" % area
		_maps[area] = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) if ResourceLoader.exists(path) else null
	return _maps[area]


func _find(q: Dictionary) -> WayRoute:
	var ashore: bool = q["goal_area"] != "sea" and map_of(q["goal_area"]) != null and map_of(q["goal_area"]).node_near(q["goal"], 6.0) >= 0
	var out: WayRoute = WayRoute.new()
	var boat: Vector3 = q["boat"]
	if not q["afloat"]:
		if ashore and q["area"] == q["goal_area"]:
			return _leg(q["area"], q["from"], q["goal"], q["open"], q["swim"])
		if map_of(q["area"]) == null or not q["has_boat"]:
			return out
		# To the boat, or to the dock where it comes when it is called.
		var step: Vector3 = q["boat_step"]
		out = _leg(q["area"], q["from"], step, q["open"], q["swim"])
		if not out.whole:
			# Left out of reach, perhaps at sea. The skiff comes to the dock when it is called.
			boat = q["berths"][q["area"]]["pos"]
			out = _leg(q["area"], q["from"], q["dock_step"], q["open"], q["swim"])
		if not out.whole:
			return out
	var berth: Dictionary = q["berths"].get(q["goal_area"], {})
	if ashore and berth.is_empty():
		return out
	var sail: WayRoute = _leg("sea", boat, berth["pos"] if ashore else q["goal"], q["open"], 60.0)
	out.join(sail)
	if not sail.whole or not ashore:
		return out
	out.join(_from_dock(q["goal_area"], berth["step"], q["goal"], q["open"], q["gates"]))
	return out


func _from_dock(area: String, step: Vector3, goal: Vector3, open: Dictionary, gates: int) -> WayRoute:
	var key: Array = [area, goal.snappedf(0.5), gates]
	if not _inland.has(key):
		if _inland.size() > 40:
			_inland.clear()
		_inland[key] = _leg(area, step, goal, open, 8.0)
	return _inland[key]


# One stretch on one map

func _leg(area: String, from: Vector3, to: Vector3, open: Dictionary, reach: float) -> WayRoute:
	var out: WayRoute = WayRoute.new()
	var how: WayRoute.By = WayRoute.By.SAIL if area == "sea" else WayRoute.By.WALK
	var map: WayMap = map_of(area)
	out.goal = to
	if map == null:
		return out
	var a: int = map.node_near(from, reach, area != "sea")
	var b: int = map.node_near(to, 30.0 if area == "sea" else 6.0)
	if a < 0 or b < 0:
		return out
	var g: Dictionary = _graph(area, map)
	var star: AStar3D = g["star"]
	_set_gates(g, open, false)
	var path: PackedInt64Array = star.get_id_path(a, b)
	var cut: bool = path.is_empty()
	if cut:
		# Nothing leads there yet. Look past the closed gates, through as few as possible, and stop at the first one.
		_set_gates(g, open, true)
		_dread(map, g, open, GATE_TOLL)
		path = star.get_id_path(a, b)
		_dread(map, g, open, 1.0)
	if path.is_empty():
		return out
	out.add(from, how, area)
	_way = map.passable(open)
	_lay(out, map, path, from, to, open, how, area)
	return out


func _dread(map: WayMap, g: Dictionary, open: Dictionary, times: float) -> void:
	## Makes the squares behind closed gates dear, or cheap again.
	for e: Array in g["gated"]:
		if e[2] != "" and not open.get(e[2], false):
			var far: float = maxf(map.spots[e[0]].distance_to(map.spots[e[1]]), 1.0)
			(g["star"] as AStar3D).set_point_weight_scale(e[1], WayMap.toll(map.ground[e[1]]) * maxf(times / far, 1.0))


func _lay(out: WayRoute, map: WayMap, path: PackedInt64Array, from: Vector3, to: Vector3, open: Dictionary, how: WayRoute.By, area: String) -> void:
	## Turns squares into a line, one run at a time between rides.
	var run: PackedVector3Array = [from]
	var nodes: PackedInt32Array = [path[0]]
	if from.distance_to(map.spots[path[0]]) > map.cell * 3.0:
		run.append(map.spots[path[0]])
		nodes.append(path[0])
	for i: int in range(1, path.size()):
		var n: int = path[i]
		var rule: String = _rule_between(map, path[i - 1], n)
		if rule != "ride" and rule != "" and not open.get(rule, false):
			_smooth(out, map, run, nodes, how, area)
			return
		if rule == "ride":
			var r: int = _ride_between(map, path[i - 1], n)
			var back: int = 1 if map.ride_from[r] != path[i - 1] else 0
			run.append(map.ride_ends[r * 2 + back])
			nodes.append(path[i - 1])
			_smooth(out, map, run, nodes, how, area)
			if not open.get(map.ride_rule[r], map.ride_rule[r] == ""):
				return
			out.add(map.ride_ends[r * 2 + 1 - back], WayRoute.By.RIDE, area)
			run = PackedVector3Array([map.ride_ends[r * 2 + 1 - back]])
			nodes = PackedInt32Array([n])
			continue
		run.append(map.spots[n])
		nodes.append(n)
	run.append(to)
	nodes.append(path[-1])
	_smooth(out, map, run, nodes, how, area)
	out.whole = true


func _smooth(out: WayRoute, map: WayMap, run: PackedVector3Array, nodes: PackedInt32Array, how: WayRoute.By, area: String) -> void:
	## Leaves out every corner that a straight line can skip without costing more.
	var price: PackedFloat32Array = [0.0]
	for i: int in range(1, run.size()):
		var toll: float = (WayMap.toll(map.ground[nodes[i - 1]]) + WayMap.toll(map.ground[nodes[i]])) / 2.0
		price.append(price[-1] + Geo.flat_distance(run[i - 1], run[i]) * toll)
	var i: int = 0
	var far: float = map.cell * 60.0
	while i < run.size() - 1:
		var good: int = i + 1
		var misses: int = 0
		var j: int = i + 2
		while j < run.size() and misses < 3 and Geo.flat_distance(run[i], run[j]) < far:
			if map.straight(run[i], run[j], nodes[i], _way) <= (price[j] - price[i]) * 1.03 + 0.1:
				good = j
				misses = 0
			else:
				misses += 1
			j += 1
		out.add(run[good], how, area)
		i = good


func _rule_between(map: WayMap, a: int, b: int) -> String:
	for k: int in range(map.link_start[a], map.link_start[a + 1]):
		if map.link_to[k] == b - a:
			return "" if map.link_rule[k] == 0 else map.rules[map.link_rule[k] - 1]
	return "ride"


func _ride_between(map: WayMap, a: int, b: int) -> int:
	for r: int in map.ride_from.size():
		if (map.ride_from[r] == a and map.ride_to[r] == b) or (map.ride_both[r] == 1 and map.ride_from[r] == b and map.ride_to[r] == a):
			return r
	return 0


# Graphs

func _graph(area: String, map: WayMap) -> Dictionary:
	_clock += 1
	if not _graphs.has(area):
		_forget_oldest(area)
		_graphs[area] = _build(map)
	_graphs[area]["last"] = _clock
	return _graphs[area]


func _forget_oldest(area: String) -> void:
	if area == "sea":
		return
	var lands: Array = _graphs.keys().filter(func(id: String) -> bool: return id != "sea")
	if lands.size() < ISLANDS_KEPT:
		return
	lands.sort_custom(func(a: String, b: String) -> bool: return _graphs[a]["last"] < _graphs[b]["last"])
	_graphs.erase(lands[0])


func _build(map: WayMap) -> Dictionary:
	var star: AStar3D = AStar3D.new()
	star.reserve_space(map.spots.size())
	for n: int in map.spots.size():
		star.add_point(n, map.spots[n], WayMap.toll(map.ground[n]))
	# Each is [a, b, rule, both ways, open now].
	var gated: Array[Array] = []
	for a: int in map.spots.size():
		for k: int in range(map.link_start[a], map.link_start[a + 1]):
			var b: int = a + map.link_to[k]
			if b < a:
				continue
			if map.link_rule[k] == 0:
				star.connect_points(a, b)
			else:
				gated.append([a, b, map.rules[map.link_rule[k] - 1], true, false])
	for r: int in map.ride_from.size():
		gated.append([map.ride_from[r], map.ride_to[r], map.ride_rule[r], map.ride_both[r] == 1, false])
	return {"star": star, "gated": gated, "last": 0}


func _set_gates(g: Dictionary, open: Dictionary, all: bool) -> void:
	var star: AStar3D = g["star"]
	for e: Array in g["gated"]:
		var on: bool = all or e[2] == "" or open.get(e[2], false)
		if on == e[4]:
			continue
		e[4] = on
		if on:
			star.connect_points(e[0], e[1], e[3])
		else:
			star.disconnect_points(e[0], e[1], e[3])
