class_name Boss
extends Node3D
## Shared boss logic. Damage lands only while Exposed. Each opening has a limit, and the halfway line holds.

enum State {DORMANT, INTRO, PATTERN, TELL, ACT, EXPOSED, CAPPED, HALF_BREAK, RELEASED}

var boss_id: String = ""
var world: Node
var state: State = State.DORMANT
var time: float = 0.0
var half: int = 1
var health: float = 1.0
var max_health: float = 1.0
var budget: float = 0.0
var open_s: float = 0.0
var opening_count: int = 0
var fight_time: float = 0.0
var spec: Dictionary
var tune: Dictionary
var arena_centre: Vector3
var release_spot: Interactable
var step: int = -1
var _released_wait: float = 0.0
var _set_free: bool = false
## What is seen follows the rules with some weight. The rules themselves keep their exact place.
var seat: Spring.Seat = Spring.Seat.new()


func setup(id: String, centre: Vector3) -> void:
	boss_id = id
	arena_centre = centre
	spec = Data.boss(id)
	tune = Data.file("fights_r1").get(id, {})
	max_health = float(spec["health"])
	health = max_health


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("boss")
	release_spot = Interactable.make("step_release", 5.0, set_free, func() -> bool: return state == State.RELEASED and not _set_free)
	release_spot.in_combat = true
	release_spot.priority = 5
	release_spot.height = 6.0
	add_child(release_spot)
	reset()
	Art.hide_beyond.call_deferred(self, 130.0)


# Fight flow

func begin(rank: int) -> void:
	max_health = roundf(float(spec["health"]) * float(Data.tune("boss", "rank_health")[rank]))
	health = max_health
	half = 1
	step = -1
	opening_count = 0
	fight_time = 0.0
	go(State.INTRO)


func reset() -> void:
	health = max_health
	half = 1
	step = -1
	budget = 0.0
	_set_free = false
	go(State.DORMANT)


func go(next: State) -> void:
	state = next
	time = 0.0
	entered(next)


func entered(_next: State) -> void:
	pass


func pace() -> float:
	return float(Data.file("feel_r1")["combat"]["slow_combat_scale"]) if Settings.get_value("slow_combat") else 1.0


func half_spec() -> Dictionary:
	return spec["half_one" if half == 1 else "half_two"]


func attack(id: String) -> Dictionary:
	for h: String in ["half_one", "half_two"]:
		for a: Dictionary in spec[h]["attacks"]:
			if a["id"] == id:
				return a
	return {}


func tell_for(id: String) -> float:
	return float(attack(id)["tell_s"]) * (float(Data.file("feel_r1")["combat"]["longer_tell_mult"]) if Settings.get_value("longer_tells") else 1.0)


func signal_bonus() -> float:
	return float(Data.tuning["difficulty"][SaveStore.state["difficulty"]]["signal_bonus_s"])


func auto_pair() -> bool:
	return Settings.get_value("auto_pair") or Data.tuning["difficulty"][SaveStore.state["difficulty"]]["auto_pair"]


func opening_limit() -> float:
	return max_health / 2.0 / float(Data.tune("boss", spec["kind"] + "_openings_per_half"))


func open_clasp(seconds: float = 0.0) -> void:
	open_s = seconds if seconds > 0.0 else float(half_spec()["open_s"])
	budget = opening_limit()
	opening_count += 1
	go(State.EXPOSED)
	Audio.play("clasp_open", clasp_point())
	Events.opening_started.emit(boss_id, open_s)


func take_hit(damage: float, _from: Vector3) -> void:
	if state != State.EXPOSED:
		if state != State.RELEASED and state != State.DORMANT:
			Audio.play("thread_lock", clasp_point(), 0.6)
			on_armour_hit()
		return
	var line: float = max_health / 2.0 if half == 1 else 0.0
	var dealt: float = minf(damage, minf(budget, health - line))
	health -= dealt
	budget -= dealt
	flash()
	if health <= line + 0.001:
		health = line
		if half == 1:
			Audio.play("clasp_cap", clasp_point())
			Events.opening_capped.emit(boss_id)
			go(State.HALF_BREAK)
		else:
			_win()
	elif budget <= 0.001:
		Audio.play("clasp_cap", clasp_point())
		Events.opening_capped.emit(boss_id)
		go(State.CAPPED)


func on_armour_hit() -> void:
	pass


func flash() -> void:
	pass


func _physics_process(raw: float) -> void:
	var delta: float = raw * pace()
	time += delta
	if world == null:
		return
	if state != State.DORMANT and state != State.RELEASED:
		fight_time += raw
	match state:
		State.DORMANT:
			idle(delta)
			if can_begin() and Geo.flat_distance(world.player.global_position, arena_centre) < float(tune["arena_r"]) and absf(world.player.global_position.y - arena_centre.y) < 5.0 and world.player.is_on_floor():
				world.fights.begin_boss(self)
		State.INTRO:
			if time >= float(tune["intro_s"]):
				go(State.PATTERN)
		State.PATTERN: next_move(delta)
		State.EXPOSED:
			if time >= open_s:
				step = -1
				go(State.PATTERN)
		State.CAPPED:
			if time >= float(Data.tune("boss", "stagger_after_cap_s")):
				step = -1
				go(State.PATTERN)
		State.HALF_BREAK:
			if time >= float(tune["half_break_s"]):
				half = 2
				step = -1
				go(State.PATTERN)
		State.RELEASED:
			_released_wait += delta
			if not _set_free and _released_wait > float(tune["release_wait_s"]):
				set_free()
	run(delta)


func can_begin() -> bool:
	return false


func idle(_delta: float) -> void:
	pass


func next_move(_delta: float) -> void:
	pass


func run(_delta: float) -> void:
	pass


func _win() -> void:
	## Everything is granted and saved here. Release is only the goodbye.
	_released_wait = 0.0
	go(State.RELEASED)
	QuestBook.complete("B_" + boss_id)
	world.fights.boss_won(self)


func set_free() -> void:
	if _set_free:
		return
	_set_free = true
	Audio.play("boss_free", clasp_point())
	on_set_free()


func on_set_free() -> void:
	pass


# What combat, camera and HUD ask

func display_name() -> String:
	return spec["name"]


func bar_marks() -> Array:
	## Where the health bar carries a line, from 0 to 1.
	return [0.5]


func is_exposed() -> bool:
	return state == State.EXPOSED


func opening_left() -> float:
	return clampf(1.0 - time / maxf(open_s, 0.01), 0.0, 1.0)


func clasp_point() -> Vector3:
	return global_position + Vector3.UP


func frame_point() -> Vector3:
	return global_position + Vector3.UP * 3.0


func intro_shot() -> Dictionary:
	## A low look up from beside Iri while the boss makes its entrance.
	var iri: Vector3 = world.player.global_position
	var to: Vector3 = Geo.flat(frame_point() - iri)
	if to.length() < 3.0:
		return {}
	var dir: Vector3 = to.normalized()
	return {"from": iri - dir * 3.2 + dir.cross(Vector3.UP) * 1.7 + Vector3.UP * 0.9, "look": frame_point(), "fov": 48.0}


func hit_radius() -> float:
	return 1.0


func is_lockable() -> bool:
	return not state in [State.DORMANT, State.RELEASED]


func wants_framing() -> bool:
	return is_lockable()


func retry_point() -> Vector3:
	return Data.point(Data.area_of(spec["region"]), spec["retry_at"])


func leave_point() -> Vector3:
	return retry_point()


func player_flat() -> Vector3:
	return Geo.flat(world.player.global_position - global_position)
