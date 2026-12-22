class_name IriGait
extends RefCounted
## Walking, running and sprinting. A standing foot moves back exactly as fast as the body moves on, so it never slides.

const WALK: float = 2.2
const RUN: float = 5.5
const SPRINT: float = 7.2

var phase: float = 0.0
## Set for one frame when a foot comes down: -1 left, 1 right, 0 none.
var step: int = 0


func stride(speed: float) -> float:
	## Ground covered by one full cycle of two steps.
	var run: float = smoothstep(2.6, 4.6, speed)
	var fast: float = smoothstep(5.8, 7.0, speed)
	return lerpf(lerpf(1.34 * lerpf(0.55, 1.0, clampf(speed / WALK, 0.0, 1.0)), 2.75, run), 3.35, fast)


func advance(speed: float, delta: float) -> void:
	var before: float = phase
	phase = fposmod(phase + speed * delta / stride(speed), 1.0)
	step = 0
	if phase < before:
		step = -1
	elif before < 0.5 and phase >= 0.5:
		step = 1


func fill(p: Pose, speed: float) -> void:
	var run: float = smoothstep(2.6, 4.6, speed)
	var fast: float = smoothstep(5.8, 7.0, speed)
	var go: float = clampf(speed / WALK, 0.0, 1.0)
	var length: float = stride(speed)
	var duty: float = lerpf(lerpf(0.61, 0.30, run), 0.25, fast)
	var c: float = cos(TAU * phase)
	_foot(p, 0, phase, length, duty, run, fast, go)
	_foot(p, 1, fposmod(phase + 0.5, 1.0), length, duty, run, fast, go)
	# Walking rises over the standing leg. Running dips into it and floats between steps.
	var beat: float = cos(TAU * 2.0 * (phase - duty * 0.5))
	var rise: float = beat * lerpf(0.014 * go, -0.040, run)
	p.v[Pose.HIP_P] = Vector3(-cos(TAU * (phase - duty * 0.5)) * lerpf(0.020, 0.012, run) * go, lerpf(-0.022, -0.055, run) - fast * 0.02 + rise, lerpf(0.0, -0.02, run))
	var lean: float = lerpf(lerpf(-0.05 * go, -0.20, run), -0.36, fast)
	var sway: float = lerpf(0.10 * go, 0.20, run)
	p.v[Pose.HIP_R] = Vector3(lean * 0.55, -sway * c, 0.045 * sin(TAU * (phase - duty * 0.25)) * go)
	p.v[Pose.SPINE] = Vector3(lean * 0.25 - 0.02 * beat * run, sway * c * 1.1, 0.0)
	p.v[Pose.CHEST] = Vector3(lean * 0.20 + 0.03 * beat * run, sway * c * 1.3, -0.03 * sin(TAU * (phase - duty * 0.25)) * go)
	p.v[Pose.HEAD] = Vector3(-lean * 0.85 - 0.02 * beat, -sway * c * 1.35, 0.0)
	# Arms swing against the legs: hanging in a walk, bent and driving in a run.
	for s: int in 2:
		var k: float = -1.0 if s == 0 else 1.0
		var a: float = c * k
		var ease_a: float = signf(a) * pow(absf(a), 0.85)
		var hang: Vector3 = Vector3(k * lerpf(0.225, 0.205, maxf(a, 0.0)), -0.275 + 0.03 * absf(a), -0.03 - ease_a * 0.17 * go)
		var fore: Vector3 = Vector3(k * lerpf(0.13, 0.10, fast), lerpf(-0.02, 0.05, fast), lerpf(-0.31, -0.33, fast))
		var back: Vector3 = Vector3(k * 0.255, lerpf(-0.19, -0.16, fast), lerpf(0.10, 0.16, fast))
		var pump: Vector3 = back.lerp(fore, ease_a * 0.5 + 0.5) + Vector3(0, -0.055 * (1.0 - a * a), 0)
		p.v[Pose.HAND_L + s] = hang.lerp(pump, run)
		p.v[Pose.POLE_L + s] = Vector3(k * lerpf(0.55, 0.45, run), lerpf(-0.1, 0.0, run), 1.0)
		p.v[Pose.WRIST_L + s] = Vector3(0.10 * a, 0, 0)
	p.v[Pose.CURL] = Vector3(lerpf(0.35, 0.72, run), lerpf(0.35, 0.72, run), 0.0)


func _foot(p: Pose, s: int, t: float, length: float, duty: float, run: float, fast: float, go: float) -> void:
	var k: float = -1.0 if s == 0 else 1.0
	var span: float = duty * length
	var front: float = span * lerpf(0.50, 0.40, run)
	var out: float = lerpf(0.082, 0.055, run)
	var pos: Vector3
	var tip: float = 0.0
	var toe: float = 0.0
	# The heel starts to lift late in the stand, rolling over the ball of the foot.
	var peel: float = lerpf(0.72, 0.98, run) * go
	var strike: float = lerpf(0.30, 0.06, run) * go
	if t < duty:
		var u: float = t / duty
		pos = Vector3(k * out, 0, -front + span * u)
		tip = strike * (1.0 - smoothstep(0.0, 0.22, u)) - peel * pow(smoothstep(0.50, 1.0, u), 1.4)
		if tip < 0.0:
			toe = -tip * 0.85
			pos += Vector3(0, sin(-tip) * 0.115, -(1.0 - cos(tip)) * 0.115)
		else:
			pos.y = sin(tip) * 0.05
	else:
		var u: float = (t - duty) / (1.0 - duty)
		var from: Vector3 = Vector3(k * out, sin(peel) * 0.115, span - front - (1.0 - cos(peel)) * 0.115)
		var to: Vector3 = Vector3(k * out, sin(strike) * 0.05, -front)
		# Starts and ends moving backwards with the ground.
		var back: float = span / duty * (1.0 - duty)
		var h: float = u * u * (3.0 - 2.0 * u)
		var z: float = lerpf(from.z, to.z, h) + back * lerpf(0.35, 0.55, run) * (u * (1.0 - u) * (1.0 - u) - u * u * (1.0 - u))
		var kick: float = lerpf(0.075 * go, lerpf(0.33, 0.40, fast), run)
		var bump: float = pow(sin(PI * pow(u, lerpf(0.75, 0.70, run))), lerpf(1.2, 1.35, run))
		pos = Vector3(k * out * lerpf(1.0, 0.8, sin(PI * u)), lerpf(from.y, to.y, h) + kick * bump, z)
		var hang: float = lerpf(0.35, 1.25, run) * go
		tip = lerpf(-peel, strike, smoothstep(0.35, 1.0, u)) - hang * sin(PI * pow(u, 0.6)) * (1.0 - u)
		toe = peel * 0.85 * (1.0 - smoothstep(0.0, 0.3, u))
	p.v[Pose.FOOT_L + s] = pos
	p.v[Pose.TREAD_L + s] = Vector3(tip, -k * lerpf(0.10, 0.03, run), 0)
	if s == 0:
		p.v[Pose.TOES].x = toe
	else:
		p.v[Pose.TOES].y = toe
