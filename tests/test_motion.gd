extends Node
## Movement has to look right as well as work: feet that stand do not slide, joints stay within what a body can do,
## nothing snaps from one frame to the next.

const STEP: float = 1.0 / 60.0

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _watch(frames: int, each: Callable = Callable()) -> Dictionary:
	## Follows both balls of the feet and all big joints. Sliding counts only while a foot stands.
	var rig: HumanRig = bot.p.visual.rig
	var plant: FootPlant = bot.p.visual.anim.plant
	var was: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var turns: Array[Quaternion] = []
	var out: Dictionary = {"slid": 0.0, "stood": 0, "worst": 0.0, "snap": 0.0, "bone": "", "when": 0, "low": 0.0}
	for i: int in frames:
		if each.is_valid():
			each.call(i)
		await bot.frames(1)
		var at: Transform3D = bot.p.visual.global_transform
		for s: int in 2:
			var ball: Vector3 = at * rig.spot[HumanRig.TOE_L if s == 0 else HumanRig.TOE_R]
			if plant.held[s] and was[s] != Vector3.INF and bot.p.is_on_floor():
				var slip: float = Geo.flat_distance(ball, was[s])
				out["slid"] += slip
				out["stood"] += 1
				out["worst"] = maxf(out["worst"], slip)
			was[s] = ball if plant.held[s] else Vector3.INF
			if bot.p.is_on_floor():
				out["low"] = minf(out["low"], ball.y - bot.p.global_position.y)
		var now: Array[Quaternion] = []
		for b: int in HumanRig.EYES:
			now.append(rig.get_bone_pose_rotation(b))
			if not turns.is_empty():
				var by: float = now[b].angle_to(turns[b])
				if by > float(out["snap"]):
					out["snap"] = by
					out["bone"] = HumanRig.NAMES[b]
					out["when"] = i
		turns = now
	out["rate"] = float(out["slid"]) / maxf(float(out["stood"]) * STEP, 0.01)
	return out


func test_feet_do_not_slide() -> String:
	await bot.start("motion", ["Q_00"])
	Settings.set_value("auto_centre", false)
	for want: Array in [[0.4, "walk"], [0.6, "jog"], [0.85, "run"]]:
		bot.p.place(Data.point("quay", "SPAWN") + Vector3(0, 0.05, 2), 0.0)
		await bot.frames(20)
		Input.action_press("move_right", want[0])
		await bot.seconds(0.5)
		var seen: Dictionary = await _watch(45)
		bot.release()
		await bot.seconds(0.6)
		if float(seen["rate"]) > 0.12:
			return "%s: standing feet slide at %.2f m/s (worst %.3f m in a frame)" % [want[1], seen["rate"], seen["worst"]]
	bot.stop()
	return ""


func _dance(i: int) -> void:
	match i:
		10:
			Input.action_press("move_right", 0.85)
		60:
			Input.action_release("move_right")
			Input.action_press("move_left", 0.85)
		110:
			Input.action_release("move_left")
		150, 262:
			Input.action_press("step")
		155, 267:
			Input.action_release("step")
		230:
			Input.action_press("move_right", 0.85)
		310:
			Input.action_release("move_right")


func test_nothing_snaps() -> String:
	## Starts, turns, stops and jumps in one go. No joint may turn faster than a fast human limb.
	await bot.start("motion", ["Q_00"])
	Settings.set_value("auto_centre", false)
	bot.p.place(Data.point("quay", "SPAWN") + Vector3(0, 0.05, 2), 0.0)
	await bot.frames(30)
	var seen: Dictionary = await _watch(330, _dance)
	bot.release()
	bot.stop()
	# The knee straightening at take-off is the fastest thing she does.
	if float(seen["rate"]) > 0.20:
		return "feet slide at %.2f m/s while turning and stopping" % seen["rate"]
	if float(seen["snap"]) > 0.90:
		return "%s turned %.0f degrees in one frame (frame %d)" % [seen["bone"], rad_to_deg(seen["snap"]), seen["when"]]
	return "" if float(seen["low"]) > -0.06 else "a foot went %.2f m into the ground" % -float(seen["low"])


func test_gait_matches_measured_people() -> String:
	## Ranges from published gait studies. See docs/DECISIONS.md.
	var rig: HumanRig = HumanRig.make()
	var out: String = ""
	for want: Array in [[1.8, 125, 155, 0.55, 0.65, 50, 70], [5.5, 175, 215, 0.24, 0.36, 90, 125], [7.2, 190, 235, 0.19, 0.30, 100, 135]]:
		var g: IriGait = IriGait.new()
		for i: int in 60:
			g.advance(want[0], 0.05)
		var steps: float = 120.0 * float(want[0]) / g.stride(want[0])
		var on: float = g.duty(want[0])
		var bend: float = 0.0
		for i: int in 40:
			g.phase = i / 40.0
			var p: Pose = Pose.new()
			g.fill(p, want[0])
			rig.hold(p)
			bend = maxf(bend, rad_to_deg((rig.spot[HumanRig.SHIN_L] - rig.spot[HumanRig.THIGH_L]).angle_to(rig.spot[HumanRig.FOOT_L] - rig.spot[HumanRig.SHIN_L])))
		if steps < want[1] or steps > want[2]:
			out = "%.1f m/s takes %.0f steps a minute" % [want[0], steps]
		elif on < want[3] or on > want[4]:
			out = "%.1f m/s stands %.2f of the time" % [want[0], on]
		elif bend < want[5] or bend > want[6]:
			out = "%.1f m/s bends the knee %.0f degrees" % [want[0], bend]
	rig.free()
	return out


func test_landing_gives() -> String:
	## A drop folds the knees, a deeper one more, and she stands straight again soon after.
	await bot.start("motion", ["Q_00"])
	var depth: Array[float] = []
	for high: float in [1.0, 4.0]:
		bot.p.place(Data.point("quay", "SPAWN") + Vector3(0, high, 2), 0.0)
		bot.p.set_state(Player.State.AIR)
		var low: float = 9.0
		for i: int in 110:
			await bot.frames(1)
			if bot.p.is_on_floor():
				low = minf(low, bot.p.visual.rig.spot[HumanRig.HIPS].y)
		var up: float = bot.p.visual.rig.spot[HumanRig.HIPS].y
		depth.append(up - low)
		if up < 0.78:
			return "still bent %.2f m after a drop of %.0f m" % [0.85 - up, high]
	bot.stop()
	if depth[0] < 0.05:
		return "a small drop only bends her by %.2f m" % depth[0]
	return "" if depth[1] > depth[0] + 0.05 else "drops of 1 and 4 m look the same (%.2f, %.2f)" % [depth[0], depth[1]]


func test_townspeople_walk_on_their_feet() -> String:
	await bot.start("motion", ["Q_00"])
	var out: String = ""
	var from: Vector3 = Data.point("quay", "SPAWN") + Vector3(0, 0.05, 2)
	bot.p.place(from + Vector3(2.5, 0, 1.5), 0.0)
	for who: String in ["Teo", "Una", "Child 1"]:
		var n: Npc = Npc.make(who, from, 0.0)
		App.world.add_child(n)
		await bot.frames(20)
		n.walk([from + Vector3(5.0, 0, 0), from + Vector3(5.0, 0, 2.5)])
		var slid: float = 0.0
		var stood: float = 0.0
		var was: Array[Vector3] = [Vector3.INF, Vector3.INF]
		for i: int in 420:
			if n.path.is_empty():
				break
			await bot.frames(1)
			for s: int in 2:
				var ball: Vector3 = n.model.rig.global_transform * n.model.rig.spot[HumanRig.TOE_L if s == 0 else HumanRig.TOE_R]
				if n.model._plant.held[s] and was[s] != Vector3.INF:
					slid += Geo.flat_distance(ball, was[s])
					stood += STEP
				was[s] = ball if n.model._plant.held[s] else Vector3.INF
		if not n.path.is_empty():
			out = "%s did not arrive" % who
		elif stood < 1.0 or slid / stood > 0.12:
			out = "%s slides at %.2f m/s" % [who, slid / maxf(stood, 0.01)]
		n.queue_free()
		if out != "":
			break
	bot.stop()
	return out


func test_the_view_rests_when_the_stick_is_let_go() -> String:
	await bot.start("motion", ["Q_00"])
	bot.p.place(Data.point("quay", "SPAWN") + Vector3(0, 0.05, 2), 0.0)
	bot.p.camera.yaw = 0.0
	await bot.frames(20)
	for i: int in 60:
		bot.steer(Vector3(1, 0, 0))
		await bot.frames(1)
	bot.halt()
	await bot.frames(1)
	bot.p.camera.yaw = bot.p.facing() + 0.6
	var was: float = bot.p.camera.yaw
	var speed: float = Geo.flat(bot.p.velocity).length()
	await bot.frames(30)
	var swung: float = rad_to_deg(absf(angle_difference(was, bot.p.camera.yaw)))
	bot.stop()
	if speed < 2.0:
		return "she was not moving (%.1f m/s)" % speed
	return "" if swung < 1.0 else "the view swung %.0f degrees after the stick was let go" % swung
