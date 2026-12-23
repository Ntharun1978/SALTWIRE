class_name AfterEnding
extends Node
## What the chosen ending changes outside Bellwake, and the thread that leads from the desk to the credits.
## The order is scene, credits, done. Each step is saved first, so a forced close resumes at the same one.

const ROUTE_AT: int = 12
const POSTS: Dictionary = {"Jaya": [-34.0, 9.0], "Dev": [-51.0, 14.5], "Nim": [3.0, -8.0], "Omi": [-9.5, 12.5]}
const CREW: Array[String] = ["Porter", "Nurse", "Sailor"]

var world: Node
var stage: EndingStage
var ferry: QuayFerry
var people: Array[Npc] = []
var _shown: String = ""
var _wait: float = 0.6


func _ready() -> void:
	var wheel: Interactable = Interactable.make("step_practice", 2.6, _ask_practice, can_practise)
	add_child(wheel)
	wheel.global_position = Data.point("quay", "WALL_MAP")
	refresh()


func is_staging() -> bool:
	return stage != null


func holds_music() -> bool:
	## The ending song plays from the first shot to the last line of the credits.
	return stage != null or (Decision.step() == "credits" and App.has_screen("credits"))


func _process(delta: float) -> void:
	if world.player == null or world.boss != null or Travel.moving:
		return
	_watch_route()
	if stage == null and Decision.step() in ["scene", "credits"]:
		# After a forced close the voyage waits until the player has read where they were.
		_wait = 0.6 if not App.stack.is_empty() or Dialogue.current != "" else _wait - delta
		if _wait <= 0.0:
			if Decision.step() == "scene":
				play_ending()
			else:
				_roll_credits()
	elif Decision.step() == "done" and _shown != "":
		_greet()


# From the desk to the credits

func play_ending() -> void:
	if stage != null or Decision.chosen() == "":
		return
	_wait = 0.6
	refresh()
	for id: String in [EndingStage.book()[Decision.chosen()]["scene"]]:
		if not Dialogue.heard(id):
			SaveStore.state["scenes_heard"].append(id)
	world.player.thread.retract_empty()
	world.player.set_state(Player.State.TALK)
	world.player.camera.shot = {}
	world.player.visible = false
	stage = EndingStage.make(Decision.chosen())
	stage.finished.connect(_on_scene_done)
	world.add_child(stage)
	App.push_screen("finale", {"stage": stage})


func _on_scene_done() -> void:
	Decision.set_step("credits")
	if App.top_name() == "finale":
		App.pop_screen()
	_drop_stage()
	_roll_credits()


func _drop_stage() -> void:
	if stage != null:
		stage.queue_free()
		world.remove_child(stage)
		stage = null
	world.player.visible = true
	if world.player.state == Player.State.TALK:
		world.player.set_state(Player.State.GROUND)


func _roll_credits() -> void:
	if not App.has_screen("credits"):
		App.push_screen("credits", {"done": _on_credits_done})


func _on_credits_done() -> void:
	Decision.set_step("done")
	Audio.set_layer("ending_loop", 0.0, 2.0)
	Events.toast.emit(Data.text("after_free"))


# The changed world

func refresh() -> void:
	## Shows the ending that is chosen now. Called at start and whenever another ending is chosen.
	var id: String = Decision.chosen()
	if id == _shown:
		return
	_shown = id
	for n: Npc in people:
		n.queue_free()
	people.clear()
	if ferry != null:
		ferry.queue_free()
		ferry = null
	if world.regions.has("E") and world.regions["E"].has_method("set_ending"):
		world.regions["E"].set_ending(id)
	if not world.regions.has("H"):
		return
	match id:
		"A":
			ferry = QuayFerry.new()
			ferry.world = world
			add_child(ferry)
		"B": _open_exchange()
		"C":
			for who: String in POSTS:
				_add(who, POSTS[who][0], POSTS[who][1], "wave" if who in ["Jaya", "Nim"] else "idle")


func _add(who: String, east: float, north: float, clip: String) -> Npc:
	var at: Vector3 = world.regions["H"].on_ground(east, north)
	var n: Npc = Npc.make(who, at, Geo.yaw_to(at, Data.point("quay", "SPAWN")), clip)
	world.regions["H"].add_child(n)
	people.append(n)
	n.on_talk(func() -> void: Events.toast.emit(Data.text("after_" + who.to_lower().replace(" ", "_"))), func() -> bool: return world.boss == null)
	return n


func _open_exchange() -> void:
	## Sela has given up the desk. Three people from her crew run it, and she sits on the bench with both mugs.
	var desk: Vector3 = Data.point("quay", "SELA_DESK")
	for i: int in CREW.size():
		_add(CREW[i], desk.x - 1.4 + i * 1.7, -desk.z + 1.1, "work" if i != 1 else "talk")
	if world.story.chapters.has("H") if world.story != null else false:
		_move_sela()
	else:
		_move_sela.call_deferred()


func _move_sela() -> void:
	var sela: Npc = world.story.quay.sela
	var bench: Vector3 = Data.point("quay", "BENCH")
	sela.position = bench + Vector3(0.9, 0, 0.3)
	sela.rotation.y = PI * 0.9
	sela.rest_clip = "idle"
	sela.model.play("idle")


func _greet() -> void:
	var scene: String = "AFTER_" + _shown
	if not Dialogue.heard(scene) and world.player.is_settled() and Geo.flat_distance(world.player.global_position, Data.point("quay", "POST_H0")) < 14.0:
		Dialogue.request(scene)


# Practice

func _arena() -> SortingHall:
	return get_tree().get_first_node_in_group("sorting_hall") as SortingHall


func can_practise() -> bool:
	return Decision.step() == "done" and world.boss == null and not Dialogue.is_blocking() and _arena() != null


func _ask_practice() -> void:
	App.push_screen("practice", {"go": start_practice})


func start_practice() -> void:
	if not can_practise():
		return
	var r: Registrar = _arena().registrar
	r.practice = true
	world.player.place(r.retry_point() + Vector3.UP * 0.05, Geo.yaw_to(r.retry_point(), r.arena_centre))
	world.fights.begin_boss(r)


func end_practice() -> void:
	## The Registrar calls this once the hall is quiet again after a practice win.
	world.player.place(Data.point("quay", "WALL_MAP") + Vector3(0, 0.05, 1.6), 0.0)
	Events.toast.emit(Data.text("practice_done"))


# Tuck's route

func _watch_route() -> void:
	if SaveStore.state["discoveries"].size() >= ROUTE_AT and not QuestBook.puzzle("tuck_route", false):
		QuestBook.set_puzzle("tuck_route", true)
		Events.toast.emit(Data.text("route_found"))
