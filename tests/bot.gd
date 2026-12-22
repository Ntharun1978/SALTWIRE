class_name TestBot
extends Node
## Plays through the real input actions. It steers relative to the camera, as a player does.

var world: Node:
	get: return App.world
var p: Player:
	get: return App.world.player
var log_on: bool = false
## Rule tests load only the islands they use. Set to [] for the whole world.
var regions: Array = ["H", "A"]
## The release these rules belong to. Release 1 keeps its own ending card.
var up_to: int = 1


func frames(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame


func seconds(s: float) -> void:
	await frames(int(s * 60.0))


func start(name_id: String, done: Array = [], at: Variant = null, yaw: float = 0.0) -> void:
	TestKit.fresh(get_tree(), name_id)
	Data.tuning["project"]["max_release"] = up_to
	SaveStore.new_game(1)
	for id: String in done:
		QuestBook.complete(id)
	if not done.is_empty():
		SaveStore.state["puzzle"]["has_flask"] = true
	SaveStore.state["scene_queue"].clear()
	# Opening conversations would pause the game in the middle of a rule test. test_route_full plays them.
	SaveStore.state["scenes_heard"].append_array(["Q00_SCALE", "A1_ARRIVE"])
	Region.only = regions
	App.enter_world()
	await frames(4)
	if at is Vector3:
		p.place(at + Vector3.UP * 0.1, yaw)
		await frames(20)


func stop() -> void:
	release()
	Region.only = []
	Data.tuning["project"]["max_release"] = 5
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	get_tree().paused = false


func tap(action: String, hold: int = 3) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)
	await frames(1)


func release() -> void:
	InputActions.release_all()


func steer(dir: Vector3, tilt: float = 1.0) -> void:
	## World direction to stick, through the camera yaw.
	var local: Vector3 = Basis(Vector3.UP, -p.camera.yaw) * Geo.flat(dir).normalized() * tilt
	for pair: Array in [["move_left", -local.x], ["move_right", local.x], ["move_up", -local.z], ["move_down", local.z]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func halt() -> void:
	for a: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)


func walk_to(goal: Vector3, near: float = 1.2, limit: float = 40.0, tilt: float = 1.0) -> bool:
	## Runs to a point. Jumps if it makes no progress. Advances any dialogue on the way.
	var still: float = 0.0
	var last: Vector3 = p.global_position
	for i: int in int(limit * 60.0):
		if Dialogue.is_blocking():
			halt()
			await talk()
		if Geo.flat_distance(p.global_position, goal) <= near:
			halt()
			await frames(6)
			return true
		steer(goal - p.global_position, tilt)
		await frames(1)
		still = still + 1.0 / 60.0 if p.global_position.distance_to(last) < 0.02 else 0.0
		last = p.global_position
		if still > 0.5:
			still = 0.0
			await tap("step")
	halt()
	if log_on:
		print("  stuck at ", Geo.from_world(p.global_position), " going to ", Geo.from_world(goal), " state ", p.state)
	return false


func walk_path(points: Array, near: float = 1.2) -> String:
	for q: Vector3 in points:
		if not await walk_to(q, near):
			return "stuck at %s on the way to %s (state %d)" % [Geo.from_world(p.global_position).snappedf(0.1), Geo.from_world(q).snappedf(0.1), p.state]
	return ""


func climb_up(limit: float = 12.0) -> bool:
	## Uses the ladder in reach and climbs to its top.
	await tap("step")
	for i: int in int(limit * 60.0):
		if p.state != Player.State.CLIMB:
			break
		Input.action_press("move_up")
		await frames(1)
	Input.action_release("move_up")
	await frames(10)
	return p.is_on_floor()


func talk(limit: float = 60.0) -> void:
	## Presses Step through a conversation and takes the first choice.
	for i: int in int(limit * 60.0):
		if not Dialogue.is_blocking():
			return
		if Dialogue.waiting_for_choice:
			Dialogue.choose(0)
		else:
			Dialogue.advance()
		await get_tree().process_frame
