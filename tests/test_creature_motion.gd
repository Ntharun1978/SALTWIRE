extends Node
## Feet that stand still, and bodies that never jerk. The limits lie between what looked wrong and what looks right.

## Seconds of play, the most a standing foot may slide on average in m/s, and the largest yank in m/s from one frame
## to the next when an animal begins something new. Blows are left out: they are meant to be hard.
const FIELD: Dictionary = {
	"nipper": [30.0, 0.10, 16.0], "misprint": [30.0, 0.10, 15.0], "drummer": [40.0, 0.03, 20.0],
	"scanner": [30.0, 0.05, 16.0], "repeater": [30.0, 0.05, 20.0], "knot": [30.0, 0.05, 8.0], "tuck": [32.0, 0.05, 3.0]}
const BOSSES: Dictionary = {
	"hem": [45.0, 0.10, 45.0], "bellram": [45.0, 0.10, 40.0], "twins": [50.0, 0.10, 60.0],
	"clerk": [45.0, 0.05, 32.0], "mother": [60.0, 0.05, 32.0], "light": [60.0, 0.05, 60.0],
	"ray": [45.0, 0.05, 80.0], "eel": [45.0, 0.05, 60.0], "registrar": [60.0, 0.05, 100.0]}


func _watch(id: String, limits: Array) -> String:
	var stage: MotionStage = MotionStage.new()
	add_child(stage)
	await stage.enter(id)
	var probe: MotionProbe = MotionProbe.new(stage)
	stage.add_child(probe)
	for i: int in int(limits[0] * 60.0):
		await stage.step()
	var bad: PackedStringArray = []
	if probe.seen.size() < 3:
		bad.append("%s only did %s" % [id, probe.seen.keys()])
	if probe.slide() > limits[1]:
		bad.append("%s slides on its feet at %.2f m/s" % [id, probe.slide()])
	if probe.worst_pop(true) > limits[2]:
		bad.append("%s jerks: %s" % [id, probe.report()])
	stage.leave()
	stage.queue_free()
	await get_tree().process_frame
	return ", ".join(bad)


func _watch_all(who: Dictionary) -> String:
	var bad: PackedStringArray = []
	for id: String in who:
		seed(7)
		var error: String = await _watch(id, who[id])
		if error != "":
			bad.append(error)
	return "\n".join(bad)


func test_field_creatures_and_tuck_stand_and_flow() -> String:
	return await _watch_all(FIELD)


func test_bosses_stand_and_flow() -> String:
	return await _watch_all(BOSSES)


func test_what_is_seen_stays_with_what_can_be_hit() -> String:
	## The body may trail its rules a little when it starts or stops. Never so far that a hit would look wrong.
	var glide: Spring.Glide = Spring.Glide.new()
	var c: Dictionary = Data.file("fights_r1")["creature"]
	var at: Vector3 = Vector3.ZERO
	var worst: float = 0.0
	for i: int in 240:
		at.x += (11.0 if i > 20 and i < 60 else 0.0) / 60.0
		worst = maxf(worst, glide.follow(at, 1.0 / 60.0, float(c["glide_omega"]), float(c["glide_m"])).length())
	if worst > 0.15:
		return "a body was drawn %.2f m from its place" % worst
	return "" if glide.off.length() < 0.001 else "it never caught up"


func test_springs_keep_their_way_and_arrive() -> String:
	var s: Spring = Spring.new()
	for i: int in 10:
		s.to(1.0, 12.0, 1.0 / 60.0)
	var speed: float = s.v
	s.to(-1.0, 12.0, 1.0 / 60.0)
	if s.v <= 0.0 or absf(s.v - speed) > 12.0 * 12.0 * 2.0 / 60.0:
		return "a new goal broke the movement: %.2f then %.2f" % [speed, s.v]
	for i: int in 200:
		s.to(-1.0, 12.0, 1.0 / 60.0)
	if absf(s.x + 1.0) > 0.001:
		return "it stopped at %.3f" % s.x
	# One very slow frame must not throw it across the room.
	s.to(1.0, 60.0, 0.5)
	return "" if absf(s.x) <= 1.001 else "a slow frame threw it to %.2f" % s.x
