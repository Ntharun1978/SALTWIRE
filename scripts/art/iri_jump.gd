class_name IriJump
extends RefCounted
## Take-off, flight and landing, set by joint angles in degrees. The path through the air belongs to the physics;
## this decides what a body does on the way: drive up, gather at the top, reach for the ground and give under the weight.

const DEG: float = PI / 180.0
## Moments of a jump by vertical speed: 6 leaving the ground, 0 the top, -4 falling, -7 about to land.
## Legs are [thigh, knee, foot], arms [upper arm, elbow, away from the body]. Body is [hips, spine, chest, head].
const SPOT: Array = [
	{"at": 6.0, "a": [-6, 10, -58], "b": [-2, 14, -52], "arm_a": [102, 74, 14], "arm_b": [90, 80, 16], "body": [2, 5, 6, 6]},
	{"at": 2.4, "a": [16, 34, -44], "b": [28, 48, -38], "arm_a": [84, 70, 28], "arm_b": [70, 74, 32], "body": [-3, 1, 2, 4]},
	{"at": -0.8, "a": [38, 66, -30], "b": [27, 52, -32], "arm_a": [58, 48, 48], "arm_b": [48, 52, 52], "body": [-9, -5, -4, 4]},
	{"at": -4.2, "a": [30, 42, -14], "b": [19, 33, -18], "arm_a": [24, 44, 58], "arm_b": [18, 46, 60], "body": [-8, -5, -4, -6]},
	{"at": -7.4, "a": [22, 26, 0], "b": [12, 23, -8], "arm_a": [2, 46, 50], "arm_b": [-6, 46, 52], "body": [-7, -4, -4, -8]}]
## A running leap: `a` is the leg that drives forward, `b` the one that pushed off and trails.
const LEAP: Array = [
	{"at": 6.0, "a": [66, 88, -14], "b": [-27, 9, -62], "arm_a": [-46, 82, 18], "arm_b": [62, 88, 10], "body": [-7, -2, 0, 7]},
	{"at": 2.4, "a": [62, 62, -8], "b": [-29, 34, -78], "arm_a": [-50, 70, 28], "arm_b": [66, 72, 16], "body": [-8, -3, -1, 8]},
	{"at": -0.8, "a": [50, 40, -2], "b": [-20, 60, -82], "arm_a": [-30, 58, 42], "arm_b": [50, 58, 30], "body": [-9, -4, -2, 6]},
	{"at": -4.2, "a": [36, 24, 4], "b": [-6, 62, -66], "arm_a": [-8, 58, 48], "arm_b": [22, 60, 38], "body": [-10, -5, -3, 2]},
	{"at": -7.4, "a": [25, 15, 6], "b": [4, 56, -52], "arm_a": [18, 66, 38], "arm_b": [-14, 66, 36], "body": [-9, -5, -4, 0]}]


static func leg(p: Pose, s: int, thigh: float, knee: float, foot: float, out: float = 0.085) -> void:
	## Hangs a leg from the pelvis by its angles in radians.
	var la: float = HumanRig.DIMS["thigh"]
	var lb: float = HumanRig.DIMS["shin"]
	var shin: float = thigh - knee
	var hips: Vector3 = p.v[Pose.HIP_P]
	var k: float = -1.0 if s == 0 else 1.0
	p.v[Pose.FOOT_L + s] = Vector3(k * out, hips.y + la + lb - la * cos(thigh) - lb * cos(shin), hips.z - la * sin(thigh) - lb * sin(shin))
	p.v[Pose.TREAD_L + s] = Vector3(foot, -k * 0.08, 0)


static func air(p: Pose, vy: float, t: float, speed: float, lead: int, near: float) -> void:
	## `lead` is the leg in front, 0 left or 1 right. `near` is 1 just before the ground.
	var leap: float = smoothstep(1.6, 3.6, speed)
	var still: PackedVector3Array = _mix(p, SPOT, vy, t, lead, near)
	if leap > 0.0:
		var running: PackedVector3Array = _mix(p, LEAP, vy, t, lead, near)
		for i: int in Pose.COUNT:
			still[i] = still[i].lerp(running[i], leap)
	p.v = still


static func _mix(p: Pose, keys: Array, vy: float, t: float, lead: int, near: float) -> PackedVector3Array:
	var i: int = 0
	while i < keys.size() - 2 and vy < float(keys[i + 1]["at"]):
		i += 1
	var a: Dictionary = keys[i]
	var b: Dictionary = keys[i + 1]
	var w: float = smoothstep(0.0, 1.0, clampf((vy - float(a["at"])) / (float(b["at"]) - float(a["at"])), 0.0, 1.0))
	p.stand()
	var body: Array = [0.0, 0.0, 0.0, 0.0]
	for q: int in 4:
		body[q] = lerpf(a["body"][q], b["body"][q], w) * DEG
	var k: float = -1.0 if lead == 0 else 1.0
	p.v[Pose.HIP_P] = Vector3(0, -0.01, 0)
	p.v[Pose.HIP_R] = Vector3(body[0], 0.10 * k * (1.0 if keys == LEAP else 0.3), 0.04 * k)
	p.v[Pose.SPINE] = Vector3(body[1], -0.10 * k, 0)
	p.v[Pose.CHEST] = Vector3(body[2], (-0.20 if keys == LEAP else -0.06) * k, 0)
	p.v[Pose.HEAD] = Vector3(body[3], (0.16 if keys == LEAP else 0.04) * k, 0)
	# In a long fall the arms keep hunting for balance and the legs pedal slowly.
	var long: float = smoothstep(-8.0, -13.0, vy)
	var hunt: float = sin(t * 7.0)
	for s: int in 2:
		var who: String = "a" if s == lead else "b"
		var g: Array = [0.0, 0.0, 0.0]
		var h: Array = [0.0, 0.0, 0.0]
		for q: int in 3:
			g[q] = lerpf(a[who][q], b[who][q], w)
			h[q] = lerpf(a["arm_" + who][q], b["arm_" + who][q], w)
		var side: float = 1.0 if s == lead else -1.0
		# Just before touching down both legs reach, soft in the knee.
		if near > 0.0:
			var reach: Array = [24.0, 20.0, 4.0] if s == lead else ([9.0, 24.0, -10.0] if keys == SPOT else [2.0, 48.0, -44.0])
			for q: int in 3:
				g[q] = lerpf(g[q], reach[q], near)
		g[0] += hunt * 9.0 * side * long
		leg(p, s, float(g[0]) * DEG, float(g[1]) * DEG, float(g[2]) * DEG)
		IriGait.swing_arm(p, s, (float(h[0]) - hunt * 22.0 * side * long) * DEG, float(h[1]) * DEG, (float(h[2]) + 14.0 * long) * DEG, 0.25)
	p.v[Pose.CURL] = Vector3(0.24, 0.30, 0.04)
	return p.v.duplicate()


static func leave(p: Pose, t: float, running: float) -> void:
	## The first tenth of a second. The body has already started up, so the pelvis gives way and catches up again:
	## what is seen is a quick dip and a push from the legs, with no wait after the button.
	var rise: float = 6.67 * t - 9.26 * t * t
	var hold: float = 1.0 - smoothstep(0.02, 0.19, t)
	var dip: float = pow(sin(PI * clampf(t / 0.14, 0.0, 1.0)), 2.0) * lerpf(0.10, 0.05, running)
	p.v[Pose.HIP_P].y -= rise * hold * lerpf(0.95, 0.85, running) + dip
	p.v[Pose.HIP_R].x -= 0.24 * hold * (1.0 - running)
	p.v[Pose.SPINE].x -= 0.20 * hold * (1.0 - running)
	p.v[Pose.HEAD].x += 0.30 * hold * (1.0 - running)
	# From a stand the arms go back a little, then come through and add to the push.
	if running < 0.5 and t < 0.24:
		var back: float = sin(PI * clampf(t / 0.09, 0.0, 1.0)) * 26.0
		var up: float = smoothstep(0.03, 0.24, t)
		for s: int in 2:
			IriGait.swing_arm(p, s, (lerpf(4.0, 94.0, up) - back * (1.0 - up)) * DEG, lerpf(24.0, 76.0, up) * DEG, 15.0 * DEG, 0.2)


static func give(p: Pose, sink: float, speed: float) -> void:
	## Lands: hips and knees fold by `sink` metres and the trunk tips forward over the feet to keep the balance.
	var v: PackedVector3Array = p.v
	var still: float = 1.0 - smoothstep(0.6, 2.4, speed)
	var fold: float = maxf(sink, 0.0)
	v[Pose.HIP_P].y -= sink
	v[Pose.HIP_P].z += fold * 0.42 * still
	v[Pose.HIP_R].x -= fold * lerpf(0.9, 1.9, still)
	v[Pose.SPINE].x -= fold * lerpf(0.6, 1.0, still)
	v[Pose.CHEST].x -= fold * 0.4
	v[Pose.HEAD].x += fold * lerpf(1.2, 2.4, still)
	v[Pose.KNEE] += Vector3(0.6, 0.6, 0) * fold * still
	var arms: float = clampf(fold * 4.5, 0.0, 1.0) * lerpf(0.45, 1.0, still)
	var low: float = smoothstep(0.20, 0.30, fold) * still
	v[Pose.HAND_L] = v[Pose.HAND_L].lerp(Vector3(-0.38, -0.10, -0.12), arms)
	v[Pose.HAND_R] = v[Pose.HAND_R].lerp(Vector3(0.37, -0.12, -0.10), arms).lerp(Vector3(0.14, -0.33, -0.28), low)
	v[Pose.POLE_L] = v[Pose.POLE_L].lerp(Vector3(-0.7, -0.3, 0.8), arms)
	v[Pose.POLE_R] = v[Pose.POLE_R].lerp(Vector3(0.7, -0.3, 0.8), arms)
	v[Pose.CURL] = v[Pose.CURL].lerp(Vector3(0.15, 0.15, 0.03), arms)
	p.v = v
