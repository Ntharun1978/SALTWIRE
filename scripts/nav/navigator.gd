class_name Navigator
extends Node
## Keeps the way to the followed letter up to date and answers where to go next.
## The searching happens on a worker thread, one question at a time, so play never waits for it.

signal found(quest: String)

const BOARD_STEP_M: float = 1.3
## A called skiff stops at most this far from the pier (World._call_point), a hop or a few strokes away.
const CALLED_M: float = 11.5

## Shared by every voyage: reading the maps again would be a waste.
static var _finder: WayFinder = WayFinder.new()

var world: Node
## The way to the followed goal, or null while there is none.
var route: WayRoute = null
## Metres of it that lie behind Iri.
var done_m: float = 0.0
## Ways to other open letters, for the chart: quest id to WayRoute.
var others: Dictionary = {}
var tune: Dictionary = Data.file("ways")["tune"]
var trail: WayTrail

var _task: int = -1
var _asked: Dictionary = {}
var _answer: WayRoute = null
var _queue: Array[String] = []
var _key: Array = []
var _age: float = 0.0
var _asked_from: Vector3 = Vector3.ZERO
var _look: float = 0.0
var _bend: Vector3 = Vector3.ZERO
var _stale: bool = false
var _rules: PackedStringArray = []
var _open: Dictionary = {}
## Maps under the current way. The finder's own list belongs to the worker thread.
var _maps: Dictionary = {}
var _way: PackedByteArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rules = _all_rules()
	WayMap.toll(0)
	trail = WayTrail.new()
	trail.nav = self
	add_child(trail)
	Events.tracked_changed.connect(func(id: String) -> void:
		# The chart may know this way already. It is looked up again all the same.
		route = others.get(id)
		done_m = 0.0
		refresh())
	Events.puzzle_changed.connect(func(_k: String, _v: Variant) -> void: _stale = true)
	Events.quest_completed.connect(func(_id: String) -> void: _stale = true)
	Events.thread_linked.connect(func(_from: String, _to: String, _kind: String) -> void: _stale = true)
	Events.scene_finished.connect(func(_id: String) -> void: _stale = true)
	Events.bridge_made_permanent.connect(func(_id: String) -> void: _stale = true)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func refresh() -> void:
	_stale = true


# What the interface asks

func has_way() -> bool:
	return route != null and route.is_real()


func left_m() -> float:
	## Metres still to go: along the way, and straight on from where it ends.
	var goal: Variant = world.tracked_point()
	if not goal is Vector3:
		return -1.0
	if not has_way():
		return Geo.flat_distance(goal, world.player.global_position)
	return maxf(route.length() - done_m, 0.0) + route.rest()


func aim() -> Variant:
	## Where the compass points: the goal itself when the straight line is clear, otherwise the next bend.
	var goal: Variant = world.tracked_point()
	return _bend if goal is Vector3 and has_way() else goal


func is_bend() -> bool:
	## Whether the compass points at a turn of the way and not at the letter.
	var goal: Variant = world.tracked_point()
	return goal is Vector3 and has_way() and Geo.flat_distance(_bend, goal) > 4.0


func survey(ids: Array[String]) -> void:
	## Asks for the way to each letter on the chart. `found` tells when one is there.
	_queue.clear()
	for id: String in ids:
		if _place(id) is Vector3:
			_queue.append(id)


func way_to(id: String) -> WayRoute:
	return route if id == "" or (id == QuestBook.tracked() and not world.pin is Vector3) else others.get(id)


func show_way() -> void:
	## A trail of light for a few seconds, or a word when there is nothing to show.
	if world.boss != null or world.in_combat():
		return
	if world.tracked_point() is Vector3:
		_stale = true
		trail.play()
		Audio.play("ui_tap")
	else:
		Events.toast.emit(Data.text("way_none"))


# Asking

func _process(delta: float) -> void:
	if world.player == null or not world.player.is_inside_tree():
		return
	_collect()
	_age += delta
	_follow(delta)
	if _task < 0:
		if _is_old():
			var goal: Vector3 = world.tracked_point()
			_ask("", _pin_ground(goal) if world.pin is Vector3 else goal)
		elif not _queue.is_empty():
			var id: String = _queue.pop_front()
			var at: Variant = _place(id)
			if at is Vector3:
				_ask(id, at)


func _is_old() -> bool:
	var goal: Variant = world.tracked_point()
	if not goal is Vector3:
		route = null
		_key = []
		return false
	var p: Player = world.player
	if p.state in [Player.State.TALK, Player.State.DOWN, Player.State.CLIMB, Player.State.MANTLE] and route != null:
		return false
	if world.pin is Vector3:
		goal = _pin_ground(goal)
	var key: Array = [(goal as Vector3).snappedf(0.5), p.skiff != null]
	if key != _key or _stale:
		_key = key
		return true
	if _age < 0.6:
		return false
	# Someone who stands still needs no new answer.
	return (_age > float(tune["refresh_s"]) and _me().distance_to(_asked_from) > 3.0) or _is_lost()


func _pin_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, maxf(at.y, world.ground_height(at)), at.z)


func _is_lost() -> bool:
	if not has_way():
		return false
	var off: float = route.nearest(_me(), done_m)[1]
	return off > float(tune["off_sail_m" if world.player.skiff != null else "off_walk_m"])


func _me() -> Vector3:
	var p: Player = world.player
	return p.skiff.global_position if p.skiff != null else p.global_position


func _ask(id: String, goal: Vector3) -> void:
	if id == "":
		_stale = false
		_age = 0.0
		_asked_from = _me()
	_asked = question(goal)
	_asked["quest"] = id
	_task = WorkerThreadPool.add_task(_work, false, "way")


func _work() -> void:
	_answer = _finder.find(_asked)


func _collect() -> void:
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_take(_asked["quest"], _answer)


func _take(id: String, r: WayRoute) -> void:
	if id == "":
		route = r
		_open = _asked["open"]
		for area: String in r.areas:
			_maps[area] = _finder.map_of(area)
		done_m = 0.0
		_look = 0.0
		_follow(0.0)
	else:
		others[id] = r
	found.emit(id)


func find_now(goal: Vector3) -> WayRoute:
	## For tests and tools: the same search without waiting for a frame.
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_take(_asked["quest"], _answer)
	return _finder.find(question(goal))


func question(goal: Vector3) -> Dictionary:
	## Everything the search needs to know, gathered on the main thread.
	var p: Player = world.player
	var here: String = Data.area_of(world.region_at(p.global_position))
	var boat: Vector3 = world.skiff.global_position
	var berths: Dictionary = {}
	for id: String in world.regions:
		if world.regions[id].is_open():
			berths[Data.area_of(id)] = world.regions[id].berth()
	var step: Vector3 = berths[here]["step"]
	var moored_here: bool = world.region_at(boat) == world.region_at(p.global_position)
	if p.skiff == null and not moored_here:
		boat = berths[here]["pos"]
	elif Geo.flat_distance(boat, _pier_end(step, berths[here]["pos"])) > CALLED_M:
		step = boat
	if step != boat:
		step = _pier_end(step, berths[here]["pos"])
	var open: Dictionary = {}
	var gates: int = 0
	for i: int in _rules.size():
		open[_rules[i]] = WayRules.holds(_rules[i])
		gates = gates * 2 % 1000000007 + int(open[_rules[i]])
	return {
		"from": _me(), "area": here, "afloat": p.skiff != null, "goal": goal, "goal_area": _area_of(goal),
		"boat": boat, "boat_step": step, "dock_step": _pier_end(berths[here]["step"], berths[here]["pos"]), "has_boat": QuestBook.has_grant("skiff"), "berths": berths,
		"open": open, "gates": gates, "swim": float(tune["swim_m"]) if p.state == Player.State.SWIM else 8.0,
	}


func _pier_end(step: Vector3, boat: Vector3) -> Vector3:
	## The last board of the pier, where Board is offered.
	return step.move_toward(Vector3(boat.x, step.y, boat.z), BOARD_STEP_M)


func _area_of(at: Vector3) -> String:
	var id: String = world.region_at(at)
	return Data.area_of(id) if world.regions[id].terrain.covers(at) else "sea"


func _place(id: String) -> Variant:
	return world.story.place_of(id)


func _all_rules() -> PackedStringArray:
	var out: PackedStringArray = ["grant:northern_channel", "puzzle:bell_reply"]
	var ways: Dictionary = Data.file("ways")
	for part: String in ["gates", "rides", "ladders"]:
		for area: String in ways[part]:
			for e: Dictionary in ways[part][area]:
				if e["when"] != "" and not e["when"] in out:
					out.append(e["when"])
	out.append(ways["hazards"]["kiln_river"])
	return out


# Following

func _follow(delta: float) -> void:
	if not has_way():
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.15
	var me: Vector3 = _me()
	done_m = route.nearest(me, done_m)[0]
	_bend = _next_bend(me)


func _next_bend(me: Vector3) -> Vector3:
	## The furthest point of the way that Iri could head for in a straight line.
	var afloat: bool = world.player.skiff != null
	var i: int = route.index_at(done_m + 0.05)
	if not route.whole and route.length() - done_m < 5.0:
		return route.goal
	var map: WayMap = _maps[route.areas[i]]
	var from: int = map.node_near(me, 4.0, not afloat)
	_way = map.passable(_open)
	var best: Vector3 = route.points[i]
	var far: float = float(tune["bend_sail_m" if afloat else "bend_walk_m"])
	while i < route.points.size():
		if Geo.flat_distance(me, best) >= far and (from < 0 or route.by[i] == WayRoute.By.RIDE or route.areas[i] != map.area or Geo.flat_distance(me, route.points[i]) > map.cell * 50.0 or map.straight(me, route.points[i], from, _way) == INF):
			break
		best = route.points[i]
		i += 1
	return best
