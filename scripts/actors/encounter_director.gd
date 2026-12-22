class_name EncounterDirector
extends Node
## Camps, attack turns, boss encounters, defeat and retry.

var world: Node
## Waiting, Active, Lost, Left or Won for each boss id.
var states: Dictionary = {}
var creatures: Array[Creature] = []
var _tickets: Array[Creature] = []
var _next_strike: float = 0.0
var _clock: float = 0.0
var _awake: Dictionary = {}
var _rest_mark: int = 0


func _ready() -> void:
	process_physics_priority = -5
	Events.post_stamped.connect(func(_id: String) -> void: rest())
	Events.saved.connect(func(reason: String, _ok: bool) -> void:
		if reason.begins_with("arrived_"):
			rest())


func _physics_process(delta: float) -> void:
	_clock += delta
	creatures = creatures.filter(func(c: Variant) -> bool: return is_instance_valid(c))
	_tickets = _tickets.filter(func(c: Variant) -> bool: return is_instance_valid(c) and c.is_attacking())
	for camp: Dictionary in Data.file("fights_r1")["camps"]:
		_tend(camp)


# Camps

func _camp_point(camp: Dictionary, off: Array = [0, 0, 0]) -> Vector3:
	var r: Region = world.regions[camp["region"]]
	return r.on_ground(camp["at"][0] + off[1], camp["at"][1] + off[2])


func _tend(camp: Dictionary) -> void:
	## Wakes a camp when Iri is near but cannot see it appear, and puts it away when she is far.
	var id: String = camp["id"]
	if not world.regions.has(camp["region"]) or not QuestBook.is_done(camp["when"]) or world.boss != null:
		return
	var at: Vector3 = _camp_point(camp)
	var d: float = Geo.flat_distance(at, world.player.global_position)
	if _awake.get(id, false):
		if d > 130.0:
			_awake[id] = false
			for c: Creature in creatures:
				if c.camp == id:
					c.queue_free()
	elif d < 90.0 and d > 24.0 and not _awake.get(id + "_cleared", false):
		var spots: Array[Vector3] = []
		for entry: Array in camp["creatures"]:
			spots.append(_camp_point(camp, entry))
			if spots.back().distance_to(world.player.global_position) < 24.0 or in_view(spots.back()) or near_post(spots.back()):
				return
		_awake[id] = true
		for i: int in camp["creatures"].size():
			add_creature(camp["creatures"][i][0], spots[i], id)


func near_post(at: Vector3) -> bool:
	for p: String in Travel.posts():
		if Travel.pad(p).distance_to(at) < float(Data.tune("threat", "spawn_clear_of_post_m")):
			return true
	return false


func in_view(at: Vector3) -> bool:
	## True if the spot is in the picture and close enough to notice something appear.
	var cam: Camera3D = world.player.camera.cam
	var to: Vector3 = at + Vector3.UP - cam.global_position
	return to.length() < 75.0 and rad_to_deg((-cam.global_basis.z).angle_to(to)) < 58.0


func add_creature(kind: String, at: Vector3, camp: String = "") -> Creature:
	var c: Creature = load(Data.file("fights_r1")["scripts"][kind]).new()
	c.kind = kind
	c.camp = camp
	c.world = world
	c.director = self
	world.add_child(c)
	c.global_position = at
	c.home = at
	creatures.append(c)
	return c


func on_released(c: Creature) -> void:
	if c.camp != "" and not creatures.any(func(o: Variant) -> bool: return is_instance_valid(o) and o != c and o.camp == c.camp and not o.is_released()):
		_awake[c.camp + "_cleared"] = true


func rest() -> void:
	## Normal creatures come back after a rest or a trip.
	for key: String in _awake.keys():
		if key.ends_with("_cleared"):
			_awake.erase(key)
			_awake[key.trim_suffix("_cleared")] = false


# Turns

func ask_turn(c: Creature, strikes_in: float) -> bool:
	## At most two creatures prepare at once, and their strikes land at least 1.2 s apart.
	if _tickets.has(c):
		return true
	if Dialogue.is_blocking() or _tickets.size() >= int(Data.tune("threat", "max_attackers")):
		return false
	var lands: float = _clock + strikes_in
	if lands < _next_strike:
		return false
	_next_strike = lands + float(Data.tune("threat", "director_gap_s"))
	_tickets.append(c)
	return true


func preparing() -> int:
	return _tickets.size()


# Fights

func is_hunted() -> bool:
	return world.boss != null or creatures.any(func(c: Variant) -> bool: return is_instance_valid(c) and c.is_hunting())


func is_fighting() -> bool:
	return is_hunted()


func current_id() -> String:
	return world.boss.boss_id if world.boss != null else ""


func begin_boss(b: Boss) -> void:
	if world.boss == b or world.player.state == Player.State.DOWN:
		return
	for c: Creature in creatures:
		if Geo.flat_distance(c.global_position, b.arena_centre) < 45.0:
			c.queue_free()
	world.boss = b
	states[b.boss_id] = "Active"
	world.player.combat.refill()
	world.player.thread.drop_link()
	Events.boss_changed.emit(b)
	b.begin(QuestBook.boss_rank(b.boss_id))


func boss_won(b: Boss) -> void:
	states[b.boss_id] = "Won"
	world.boss = null
	Events.boss_changed.emit(null)
	Events.encounter_ended.emit(b.boss_id, "won")


func on_player_down() -> void:
	if world.boss != null:
		states[world.boss.boss_id] = "Lost"
		Events.encounter_ended.emit(world.boss.boss_id, "lost")
	await get_tree().create_timer(float(Data.file("feel_r1")["combat"]["down_s"]), false, true).timeout
	if is_inside_tree() and world.player.state == Player.State.DOWN and not App.has_screen("defeat"):
		App.push_screen("defeat")


func retry() -> void:
	## Restores supplies and starts the same fight again. Nothing else is lost.
	var b: Boss = world.boss
	_calm_creatures()
	if b != null:
		b.reset()
		world.boss = null
		_place_at(b.retry_point(), b.arena_centre)
		begin_boss(b)
	else:
		_place_at(_nearest_pad(), world.player.global_position)


func leave() -> void:
	var b: Boss = world.boss
	_calm_creatures()
	if b != null:
		states[b.boss_id] = "Left"
		b.reset()
		world.boss = null
		Events.boss_changed.emit(null)
		Events.encounter_ended.emit(b.boss_id, "left")
		_place_at(b.leave_point(), b.leave_point() * 2.0 - b.arena_centre)
	else:
		_place_at(_nearest_pad(), world.player.global_position)


func _calm_creatures() -> void:
	_tickets.clear()
	for c: Creature in creatures:
		c.go_home_now()


func _place_at(at: Vector3, look: Vector3) -> void:
	world.player.place(at + Vector3.UP * 0.05, Geo.yaw_to(at, look))
	world.player.combat.refill()
	world.player.combat.forgive(float(Data.tune("post", "arrival_protection_s")) * 0.5)
	world.player.thread.drop_link()


func _nearest_pad() -> Vector3:
	var here: Vector3 = world.player.global_position
	var best: Vector3 = Travel.landing_spot("POST_H0")
	for id: String in world.regions:
		if not world.regions[id].is_open():
			continue
		for pad: String in Data.region(id)["pads"]:
			var at: Vector3 = Travel.landing_spot(pad) if Travel.posts().has(pad) else Data.point(Data.area_of(id), pad)
			if at.distance_to(here) < best.distance_to(here):
				best = at
	return best
