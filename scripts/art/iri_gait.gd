class_name IriGait
extends RefCounted
## Walking, jogging, running and sprinting for every person in the game.
## Legs follow the joint angles measured on real walkers and runners. A standing foot moves back exactly as fast
## as the body moves on, rolls from heel to toe and never slides.

const WALK: float = 1.8
const RUN: float = 5.5
const SPRINT: float = 7.2
## Speeds between which a walk becomes a run. Nobody can be seen gliding in between, so it is a change of gait.
const TO_RUN: float = 2.5
const TO_WALK: float = 2.1
const CELLS: int = 64
const DEG: float = PI / 180.0
## Angles in degrees against the share of a step: 0 the foot lands, 0.5 it leaves the ground, 1 it lands again.
## Thigh and foot are measured from the world, the knee from straight.
const CURVES: Dictionary = {
	"walk": {
		"thigh": [[0.0, 24], [0.12, 17], [0.25, 3], [0.40, -14], [0.5, -9], [0.60, 6], [0.72, 23], [0.86, 29], [0.94, 27]],
		"knee": [[0.0, 5], [0.12, 17], [0.25, 11], [0.38, 9], [0.5, 38], [0.60, 57], [0.68, 61], [0.80, 42], [0.92, 9]],
		"foot": [[0.0, 20], [0.07, 2], [0.10, 0], [0.28, 0], [0.36, -10], [0.5, -58], [0.60, -56], [0.74, -20], [0.88, 10], [0.95, 19]]},
	"run": {
		"thigh": [[0.0, 31], [0.20, 14], [0.5, -23], [0.57, -26], [0.68, 8], [0.79, 40], [0.87, 47], [0.94, 40]],
		"knee": [[0.0, 17], [0.22, 42], [0.5, 17], [0.58, 45], [0.68, 95], [0.74, 106], [0.80, 97], [0.88, 60], [0.95, 23]],
		"foot": [[0.0, 7], [0.08, 0], [0.24, 0], [0.34, -10], [0.5, -56], [0.58, -78], [0.68, -100], [0.75, -88], [0.82, -52], [0.92, -4]]},
	"sprint": {
		"thigh": [[0.0, 33], [0.20, 14], [0.5, -25], [0.56, -28], [0.67, 10], [0.78, 55], [0.85, 62], [0.93, 48]],
		"knee": [[0.0, 22], [0.22, 38], [0.5, 19], [0.58, 52], [0.67, 106], [0.74, 121], [0.80, 108], [0.88, 68], [0.95, 28]],
		"foot": [[0.0, -2], [0.08, -4], [0.24, -5], [0.34, -14], [0.5, -58], [0.58, -82], [0.67, -108], [0.75, -98], [0.82, -58], [0.92, -12]]},
}

static var _tables: Dictionary = {}

var phase: float = 0.0
## Set for one frame when a foot comes down: -1 left, 1 right, 0 none.
var step: int = 0
## 0 walks, 1 runs. Moves over in about a step.
var run: float = 0.0
var fast: float = 0.0
## Whether each foot stands, and how far the ankle has rolled away from where it was set down flat.
var stands: Array[bool] = [true, true]
var roll: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var hip_y: float = HumanRig.DIMS["hip_y"]
var hip_x: float = HumanRig.DIMS["hip_x"]
## How one person differs from the next: length of step, arm swing and movement of the hips.
var reach: float = 1.0
var swing: float = 1.0
var sway: float = 1.0
var _running: bool = false


static func table(gait: String, joint: String) -> PackedFloat32Array:
	## A smooth closed curve through the measured points.
	var name: String = gait + joint
	if not _tables.has(name):
		var keys: Array = CURVES[gait][joint]
		var n: int = keys.size()
		var out: PackedFloat32Array = []
		for i: int in CELLS:
			var t: float = float(i) / CELLS
			var k: int = n - 1
			for q: int in n:
				if t >= float(keys[q][0]):
					k = q
			var a: Array = keys[k]
			var b: Array = keys[(k + 1) % n]
			var before: Array = keys[(k + n - 1) % n]
			var after: Array = keys[(k + 2) % n]
			var t0: float = a[0]
			var t1: float = float(b[0]) + (1.0 if k == n - 1 else 0.0)
			var pre: float = float(before[0]) - (1.0 if k == 0 else 0.0)
			var post: float = float(after[0]) + (1.0 if k >= n - 2 else 0.0)
			out.append(cubic_interpolate_in_time(a[1], b[1], before[1], after[1], (t - t0) / (t1 - t0), t1 - t0, pre - t0, post - t0) * DEG)
		_tables[name] = out
	return _tables[name]


func _angle(joint: String, s: float) -> float:
	var x: float = fposmod(s, 1.0) * CELLS
	var i: int = int(x) % CELLS
	var j: int = (i + 1) % CELLS
	var f: float = x - floorf(x)
	var out: float = 0.0
	for g: Array in [["walk", 1.0 - run], ["run", run * (1.0 - fast)], ["sprint", run * fast]]:
		if g[1] > 0.001:
			var t: PackedFloat32Array = table(g[0], joint)
			out += lerpf(t[i], t[j], f) * float(g[1])
	return out


func stride(speed: float) -> float:
	## Ground covered by one full cycle of two steps. Walkers and runners lengthen it with speed.
	var walking: float = 1.12 * sqrt(maxf(speed, 0.12))
	var running: float = clampf(0.82 + 0.425 * speed, 1.5, 3.9)
	return lerpf(walking, running, run) * reach


func duty(speed: float) -> float:
	## The share of a cycle a foot is on the ground: over half in a walk, about a quarter in a fast run.
	return lerpf(clampf(0.655 - 0.042 * speed, 0.56, 0.66), clampf(0.46 - 0.036 * speed, 0.215, 0.40), run)


func advance(speed: float, delta: float) -> void:
	if speed > TO_RUN:
		_running = true
	elif speed < TO_WALK:
		_running = false
	run = move_toward(run, 1.0 if _running else 0.0, delta / 0.24)
	fast = lerpf(fast, smoothstep(5.7, 7.1, speed), 1.0 - exp(-7.0 * delta))
	var before: float = phase
	phase = fposmod(phase + speed * delta / stride(speed), 1.0)
	step = 0
	if phase < before:
		step = -1
	elif before < 0.5 and phase >= 0.5:
		step = 1


func start(foot: int, speed: float, airborne: bool = false) -> void:
	## Sets the cycle so this foot leaves the ground now, or lands now when she comes out of the air.
	if speed > TO_RUN:
		_running = true
		run = 1.0
	phase = fposmod((0.0 if airborne else duty(speed) + 0.03) - 0.5 * foot, 1.0)


func _hips(at: float, speed: float) -> Vector3:
	## Walking swings up over the standing leg. Running sinks into it and floats between steps.
	var go: float = clampf(speed / WALK, 0.0, 1.0)
	var beat: float = cos(TAU * 2.0 * (at - duty(speed) * 0.5))
	var height: float = lerpf(-0.010 - 0.022 * go + 0.024 * go * beat, -0.050 - fast * 0.012 - 0.032 * beat, run)
	var side: float = -cos(TAU * (at - duty(speed) * 0.5)) * lerpf(0.024 * sway, 0.011, run)
	return Vector3(side * minf(go * 1.6, 1.0), height, lerpf(-0.012 * go, -0.030, run) + 0.010 * sin(TAU * 2.0 * at))


func fill(p: Pose, speed: float) -> void:
	var go: float = clampf(speed / WALK, 0.0, 1.0)
	var length: float = stride(speed)
	var d: float = duty(speed)
	var hips: Vector3 = _hips(phase, speed)
	# Turning the pelvis with the leading leg lengthens the step. The shoulders turn the other way.
	var ahead: float = cos(TAU * (phase - 0.02))
	var turn: float = lerpf(0.085 * go, lerpf(0.13, 0.17, fast), run)
	for s: int in 2:
		_leg(p, s, fposmod(phase + 0.5 * s, 1.0), length, d, speed, go, hips, turn * ahead)
	var mid: float = phase - d * 0.5
	var lean: float = lerpf(-0.045 * go, lerpf(-0.21, -0.31, fast), run)
	var sink: float = cos(TAU * 2.0 * mid)
	# The pelvis drops a little on the side of the swinging leg, just after the other foot lands.
	var list: float = cos(TAU * (mid + 0.06)) * lerpf(0.070 * go * sway, 0.075, run)
	p.v[Pose.HIP_P] = hips
	p.v[Pose.HIP_R] = Vector3(lean * 0.45 - 0.02 * sin(TAU * 2.0 * phase) * go, -turn * ahead, -list)
	p.v[Pose.SPINE] = Vector3(lean * 0.30 - 0.025 * sink * run, turn * ahead * 0.9, list * 0.75)
	var arms: float = cos(TAU * (phase - 0.045))
	var twist: float = lerpf(0.085 * go, lerpf(0.21, 0.27, fast), run)
	p.v[Pose.CHEST] = Vector3(lean * 0.25 - 0.020 * sink * run, twist * arms + turn * 0.1 * ahead, list * 0.55)
	# The head stays level and looks where she goes, whatever happens below it.
	p.v[Pose.HEAD] = Vector3(-lean * 0.80 + 0.045 * sink * run - 0.012 * sink * go * (1.0 - run), -twist * arms * 0.95, -list * 0.28)
	for s: int in 2:
		_arm(p, s, go)
	p.v[Pose.CURL] = Vector3(lerpf(0.38, 0.66, run), lerpf(0.34, 0.66, run), 0.02 * run)


func _arm(p: Pose, s: int, go: float) -> void:
	## Each arm swings with the opposite leg from the shoulder. The elbow follows a moment later.
	var a: float = cos(TAU * (phase - 0.045 + 0.5 * (1 - s)))
	var late: float = cos(TAU * (phase - 0.095 + 0.5 * (1 - s)))
	var upper: float = lerpf(lerpf(0.02, -0.07, go) + 0.33 * go * a * swing, lerpf(-0.36, -0.30, fast) + lerpf(0.62, 0.80, fast) * a, run)
	var bend: float = lerpf(0.24 + 0.14 * go + 0.17 * go * late, lerpf(1.55, 1.62, fast) + 0.24 * late, run)
	var out: float = lerpf(0.13, 0.20 - 0.05 * a, run)
	# The forearm comes across the body in front and opens out behind.
	var across: float = lerpf(0.10 + 0.10 * go * maxf(late, 0.0), 0.34 + 0.24 * late, run)
	swing_arm(p, s, upper, bend, out, across)
	p.v[Pose.WRIST_L + s] = Vector3(0.10 * late * lerpf(go, 0.6, run), 0, 0)


static func swing_arm(p: Pose, s: int, upper: float, bend: float, out: float, across: float) -> void:
	## Places a hand by joint angles: the upper arm forward and out, the elbow bent, the forearm turned across the body.
	var k: float = -1.0 if s == 0 else 1.0
	var la: float = HumanRig.DIMS["upper"]
	var lb: float = HumanRig.DIMS["fore"]
	var arm: Basis = Basis.from_euler(Vector3(upper, 0, out * k), EULER_ORDER_XYZ)
	var fore: Vector3 = arm * (Basis(Vector3.UP, across * k) * Vector3(0, -cos(bend), -sin(bend)))
	var elbow: Vector3 = arm * Vector3(0, -la, 0)
	var shoulder: Vector3 = Vector3(float(HumanRig.DIMS["shoulder_x"]) * k, HumanRig.DIMS["shoulder_y"], 0.012)
	p.v[Pose.HAND_L + s] = shoulder + elbow + fore * lb
	# The hint points where the elbow really is.
	var line: Vector3 = elbow + fore * lb
	p.v[Pose.POLE_L + s] = (elbow - line * elbow.dot(line) / maxf(line.length_squared(), 0.001)).normalized()


func _standing(u: float, span: float, go: float, k: float) -> Array:
	## Where the ankle is while the foot stands, `u` from landing to leaving, and how it has rolled.
	var out: float = lerpf(0.070, 0.040, run)
	var front: float = span * lerpf(0.39, lerpf(0.41, 0.42, fast), run)
	var flat: Vector3 = Vector3(k * out, 0, -front + span * u)
	var tip: float = _angle("foot", u * 0.5) * lerpf(go, 1.0, run)
	return [flat, tip, pivot(tip)]


static func pivot(tip: float) -> Vector3:
	## How far the ankle moves when the foot rolls by this angle over its heel or the ball.
	var arm: Vector3 = Vector3(0, 0.070, -0.045) if tip > 0.0 else Vector3(0, 0.048, 0.115)
	return Basis(Vector3.RIGHT, tip) * arm - arm


func _hanging(s: float, hips: Vector3, k: float, pelvis: float) -> Vector3:
	## The ankle where the thigh and knee angles put it.
	var thigh: float = _angle("thigh", s)
	var shin: float = thigh - _angle("knee", s)
	var la: float = HumanRig.DIMS["thigh"]
	var lb: float = HumanRig.DIMS["shin"]
	var drop: float = la * cos(thigh) + lb * cos(shin)
	var ahead: float = la * sin(thigh) + lb * sin(shin)
	return Vector3(0, hips.y + la + lb - drop, hips.z - ahead) + Vector3(0, 0, -sin(pelvis) * hip_x * -k)


func _leg(p: Pose, s: int, t: float, length: float, d: float, speed: float, go: float, hips: Vector3, pelvis: float) -> void:
	var k: float = -1.0 if s == 0 else 1.0
	var span: float = d * length
	var pos: Vector3
	var tip: float
	stands[s] = t < d
	if t < d:
		var now: Array = _standing(t / d, span, go, k)
		pos = now[0] + now[2]
		tip = now[1]
		roll[s] = now[2]
		p.v[Pose.TOES][s] = maxf(-tip, 0.0) * 0.9
	else:
		var u: float = (t - d) / (1.0 - d)
		var from: Array = _standing(1.0, span, go, k)
		var to: Array = _standing(0.0, span, go, k)
		var left: Vector3 = from[0] + from[2]
		var lands: Vector3 = to[0] + to[2]
		var share: float = 0.5 + u * 0.5
		# The free leg swings by its joint angles. The ends are drawn to where the foot left and will land.
		var turn: float = pelvis
		var at_left: Vector3 = _hanging(0.5, _hips(phase - (t - d), speed), k, turn)
		var at_land: Vector3 = _hanging(0.0, _hips(phase + (1.0 - t), speed), k, turn)
		pos = _hanging(share, hips, k, turn)
		pos += (left - at_left) * (1.0 - smoothstep(0.0, 0.75, u)) + (lands - at_land) * smoothstep(0.30, 1.0, u)
		# Small steps keep the feet near the ground.
		var low: Vector3 = left.lerp(lands, smoothstep(0.0, 1.0, u)) + Vector3(0, 0.035 * sin(PI * u), 0)
		pos = low.lerp(pos, lerpf(smoothstep(0.45, 1.0, go), 1.0, run))
		pos.x = k * lerpf(0.070, lerpf(0.040, 0.055, sin(PI * u)), run)
		pos.y = maxf(pos.y, 0.022 * sin(PI * u))
		tip = _angle("foot", share) * lerpf(go, 1.0, run)
		roll[s] = Vector3.ZERO
		p.v[Pose.TOES][s] = maxf(-float(from[1]), 0.0) * 0.9 * (1.0 - smoothstep(0.0, 0.25, u))
	p.v[Pose.FOOT_L + s] = pos
	p.v[Pose.TREAD_L + s] = Vector3(tip, -k * lerpf(0.10, 0.04, run), 0)
