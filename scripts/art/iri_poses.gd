class_name IriPoses
extends RefCounted
## Everything Iri does that is not a step or an attack.

const HL: int = Pose.HAND_L
const HR: int = Pose.HAND_R


static func stand(p: Pose, t: float, idle: float) -> void:
	## Breathes, shifts her weight from foot to foot, and after a while checks the satchel twice.
	var v: PackedVector3Array = p.v
	var breath: float = sin(t * 1.9)
	var w: float = smoothstep(-0.55, 0.55, sin(t * 0.42)) * 2.0 - 1.0
	v[Pose.HIP_P] = Vector3(w * 0.028, -0.014 - 0.003 * breath, 0)
	v[Pose.HIP_R] = Vector3(0.0, w * 0.05, w * 0.055)
	v[Pose.SPINE] = Vector3(0.03 + 0.008 * breath, 0, -w * 0.045)
	v[Pose.CHEST] = Vector3(-0.02 + 0.016 * breath, -w * 0.03, -w * 0.030)
	v[Pose.HEAD] = Vector3(0.0 - 0.010 * breath, 0.16 * sin(t * 0.23) * sin(t * 0.61), w * 0.02)
	v[Pose.CURL] = Vector3(0.38, 0.34, 0.012 * breath)
	v[HL] = Vector3(-0.222, -0.275 + 0.004 * breath, -0.015)
	v[HR] = Vector3(0.215, -0.280 + 0.004 * breath, -0.035)
	v[Pose.FOOT_L] = Vector3(-0.092, 0, -0.035)
	v[Pose.FOOT_R] = Vector3(0.105, 0, 0.035)
	v[Pose.TREAD_L] = Vector3(0, 0.10, 0)
	v[Pose.TREAD_R] = Vector3(0, -0.34, 0)
	v[Pose.KNEE] = Vector3(0.05, 0.16, 0)
	var again: float = fposmod(idle - 5.0, 13.0) if idle > 5.0 else 99.0
	if again < 2.4:
		# Two pats on the bag, eyes down.
		var k: float = smoothstep(0.0, 0.35, again) * (1.0 - smoothstep(1.9, 2.4, again))
		var pat: float = absf(sin(again * 5.2)) * smoothstep(0.3, 0.5, again) * (1.0 - smoothstep(1.4, 1.6, again))
		v[HL] = v[HL].lerp(Vector3(-0.300 - 0.045 * pat, -0.175, -0.055), k)
		v[Pose.POLE_L] = v[Pose.POLE_L].lerp(Vector3(-0.7, 0.1, 1.0), k)
		v[Pose.HEAD] = v[Pose.HEAD].lerp(Vector3(-0.42, 0.62, 0.08), k)
		v[Pose.CHEST].y += 0.10 * k
		v[Pose.CURL].x = lerpf(v[Pose.CURL].x, 0.12, k)
	p.v = v


static func air(p: Pose, vy: float, jump: float, t: float, speed: float) -> void:
	var v: PackedVector3Array = p.v
	var up: float = smoothstep(-2.0, 3.5, vy)
	var fast: float = clampf(speed / 5.5, 0.0, 1.0)
	var kick: float = 1.0 - smoothstep(0.0, 0.16, jump)
	# Rising: one knee drives up, arms swing high. Falling: legs reach down, arms float.
	v[Pose.HIP_P] = Vector3(0, 0.0, 0)
	v[Pose.HIP_R] = Vector3(lerpf(0.06, -0.14, up) - 0.08 * fast, lerpf(0.05, 0.18, up), 0)
	v[Pose.SPINE] = Vector3(lerpf(-0.10, 0.06, up), 0, 0)
	v[Pose.CHEST] = Vector3(lerpf(-0.08, 0.12, up), lerpf(-0.05, -0.20, up), 0)
	v[Pose.HEAD] = Vector3(lerpf(-0.18, 0.14, up), 0, 0)
	var foot_up: float = maxf(kick, 0.0)
	v[Pose.FOOT_L] = Vector3(-0.09, 0.06, 0.12).lerp(Vector3(-0.09, lerpf(0.04, 0.0, foot_up), 0.26), up)
	v[Pose.FOOT_R] = Vector3(0.10, 0.17, -0.12).lerp(Vector3(0.09, lerpf(0.34, 0.10, foot_up), -0.17), up)
	v[Pose.TREAD_L] = Vector3(lerpf(-0.55, -1.05, up), 0.08, 0)
	v[Pose.TREAD_R] = Vector3(lerpf(-0.35, -0.65, up), -0.08, 0)
	var flap: float = sin(t * 13.0) * 0.012 * (1.0 - up)
	v[HL] = Vector3(-0.37, 0.10 + flap, 0.02).lerp(Vector3(-0.20, 0.17, -0.33), up)
	v[HR] = Vector3(0.38, 0.08 - flap, 0.03).lerp(Vector3(0.33, -0.12, 0.16), up)
	v[Pose.POLE_L] = Vector3(-0.4, -0.7, 0.7)
	v[Pose.POLE_R] = Vector3(0.4, -0.7, 0.7)
	v[Pose.CURL] = Vector3(0.18, 0.25, 0.05)
	p.v = v


static func lift(p: Pose, t: float) -> void:
	## Hot air throws her up: a tight tuck and one full spin, then she opens out.
	var u: float = clampf(t / 0.75, 0.0, 1.0)
	var tuck: float = smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.62, 1.0, u))
	air(p, 4.0, t, t, 0.0)
	var v: PackedVector3Array = p.v
	v[Pose.ROLL] = Vector3(-0.30 * tuck, TAU * smoothstep(0.02, 0.92, u), 0.12 * tuck)
	v[Pose.SPINE] = v[Pose.SPINE].lerp(Vector3(-0.38, 0, 0), tuck)
	v[Pose.CHEST] = v[Pose.CHEST].lerp(Vector3(-0.30, 0, 0), tuck)
	v[Pose.FOOT_L] = v[Pose.FOOT_L].lerp(Vector3(-0.08, 0.44, -0.10), tuck)
	v[Pose.FOOT_R] = v[Pose.FOOT_R].lerp(Vector3(0.08, 0.40, -0.05), tuck)
	v[HL] = v[HL].lerp(Vector3(0.05, 0.02, -0.25), tuck)
	v[HR] = v[HR].lerp(Vector3(-0.05, -0.04, -0.25), tuck)
	var open: float = smoothstep(0.70, 1.0, u)
	v[HL] = v[HL].lerp(Vector3(-0.36, 0.30, -0.10), open)
	v[HR] = v[HR].lerp(Vector3(0.36, 0.30, -0.10), open)
	p.v = v


static func glide(p: Pose, t: float, turn: float, vel: Vector3) -> void:
	## Arms wide with the cape stretched between them, chest down, legs trailing.
	var v: PackedVector3Array = p.v
	var sway: float = sin(t * 1.7)
	v[Pose.ROLL] = Vector3(-1.02 + clampf(vel.y * 0.03, -0.15, 0.15) + 0.03 * sway, 0, clampf(turn * 0.14, -0.45, 0.45))
	v[Pose.LIFT] = Vector3(0, 0.22 + 0.015 * sway, 0)
	v[Pose.HIP_R] = Vector3(0.10, 0, 0)
	v[Pose.SPINE] = Vector3(0.14, 0, 0)
	v[Pose.CHEST] = Vector3(0.12, 0, 0)
	v[Pose.HEAD] = Vector3(0.62, clampf(turn * 0.10, -0.3, 0.3), 0)
	v[HL] = Vector3(-0.500, 0.215 + 0.02 * sway, 0.03)
	v[HR] = Vector3(0.500, 0.215 - 0.02 * sway, 0.03)
	v[Pose.POLE_L] = Vector3(-0.1, -0.6, 0.8)
	v[Pose.POLE_R] = Vector3(0.1, -0.6, 0.8)
	v[Pose.CURL] = Vector3(0.9, 0.9, 0)
	v[Pose.FOOT_L] = Vector3(-0.09, 0.05 + 0.03 * sin(t * 2.3), 0.10)
	v[Pose.FOOT_R] = Vector3(0.09, 0.10 - 0.03 * sin(t * 2.3), 0.20)
	v[Pose.TREAD_L] = Vector3(-1.1, 0, 0)
	v[Pose.TREAD_R] = Vector3(-1.2, 0, 0)
	p.v = v


static func land(p: Pose, t: float, hard: float, speed: float) -> void:
	## Sinks into the knees and comes up again. After a real drop one hand touches the ground.
	var k: float = smoothstep(0.0, 0.055, t) * (1.0 - smoothstep(0.10, 0.42, t)) * hard
	var v: PackedVector3Array = p.v
	v[Pose.HIP_P].y -= 0.30 * k
	v[Pose.HIP_R].x -= 0.42 * k
	v[Pose.SPINE].x -= 0.28 * k
	v[Pose.HEAD].x += 0.45 * k
	if speed < 1.0:
		v[Pose.HIP_P].z += 0.10 * k
		v[Pose.FOOT_L].z -= 0.16 * k
		v[Pose.FOOT_R].z += 0.12 * k
		v[Pose.KNEE] += Vector3(0.3, 0.4, 0) * k
		v[HL] = v[HL].lerp(Vector3(-0.40, 0.08, 0.10), k * 0.9)
		var low: float = smoothstep(0.5, 1.0, hard) * k / maxf(hard, 0.01)
		v[HR] = v[HR].lerp(Vector3(0.12, -0.33, -0.28), low)
		v[Pose.CURL].y = lerpf(v[Pose.CURL].y, 0.1, low)
	p.v = v


static func mantle(p: Pose, t: float) -> void:
	## Hands on the edge, a pull, then a knee and a push to standing.
	var v: PackedVector3Array = p.v
	var over: float = smoothstep(0.45, 1.0, t)
	var pull: float = smoothstep(0.0, 0.65, t)
	v[HL] = Vector3(-0.17, lerpf(0.42, -0.24, pull), -0.27)
	v[HR] = Vector3(0.17, lerpf(0.42, -0.24, pull), -0.27)
	v[Pose.POLE_L] = Vector3(-0.8, lerpf(-0.8, 0.4, pull), 0.7)
	v[Pose.POLE_R] = Vector3(0.8, lerpf(-0.8, 0.4, pull), 0.7)
	v[Pose.WRIST_L] = Vector3(-0.9 * pull, 0, 0)
	v[Pose.WRIST_R] = Vector3(-0.9 * pull, 0, 0)
	v[Pose.CURL] = Vector3(0.2, 0.2, 0.1)
	var arc: float = sin(PI * t)
	v[Pose.HIP_P] = Vector3(0, -0.10 * arc, 0.05 * (1.0 - over))
	v[Pose.HIP_R] = Vector3(-0.55 * arc, 0, 0.10 * arc)
	v[Pose.SPINE] = Vector3(-0.30 * arc, 0, 0)
	v[Pose.HEAD] = Vector3(0.50 * arc, 0, 0)
	v[Pose.FOOT_R] = Vector3(0.11, 0.42 * arc, lerpf(-0.08, -0.14, t))
	v[Pose.FOOT_L] = Vector3(-0.09, 0.16 * arc, 0.24 * arc)
	v[Pose.TREAD_L] = Vector3(-0.9 * arc, 0, 0)
	p.v = v


static func swim(p: Pose, t: float, speed: float) -> void:
	## Breaststroke when moving, treading water when still. Her chin stays above the surface.
	var v: PackedVector3Array = p.v
	var go: float = clampf(speed / 2.4, 0.0, 1.0)
	var c: float = fposmod(t * lerpf(0.55, 0.85, go), 1.0)
	var pull: float = smoothstep(0.0, 0.45, c) * (1.0 - smoothstep(0.55, 0.95, c))
	v[Pose.ROLL] = Vector3(lerpf(-0.18, -1.08, go) + 0.10 * pull * go, 0, 0)
	v[Pose.LIFT] = Vector3(0, lerpf(-0.02, 0.16, go) + 0.035 * sin(TAU * c), 0)
	v[Pose.HEAD] = Vector3(lerpf(0.12, 0.85, go), 0.1 * sin(t * 0.7) * (1.0 - go), 0)
	v[Pose.SPINE] = Vector3(0.10 * go, 0, 0)
	v[Pose.CHEST] = Vector3(0.10 * go, 0, 0)
	for s: int in 2:
		var k: float = -1.0 if s == 0 else 1.0
		var tread: float = sin(TAU * c + s * PI)
		var still: Vector3 = Vector3(k * (0.34 + 0.07 * cos(TAU * c + s)), -0.02 + 0.03 * tread, -0.16 + 0.06 * tread)
		var out: Vector3 = Vector3(k * 0.07, 0.43, -0.16)
		var wide: Vector3 = Vector3(k * 0.42, 0.20, -0.06)
		var tuck: Vector3 = Vector3(k * 0.10, 0.02, -0.26)
		var stroke: Vector3 = out.lerp(wide, smoothstep(0.0, 0.30, c)).lerp(tuck, smoothstep(0.28, 0.52, c)).lerp(out, smoothstep(0.60, 0.95, c))
		v[HL + s] = still.lerp(stroke, go)
		v[Pose.POLE_L + s] = Vector3(k * 0.8, -0.6, 0.4)
		var paddle: Vector3 = Vector3(k * 0.13, 0.10 + 0.07 * tread, 0.06 + 0.14 * tread)
		var frog: float = smoothstep(0.25, 0.55, c) * (1.0 - smoothstep(0.60, 0.80, c))
		var kick: Vector3 = Vector3(k * lerpf(0.08, 0.26, frog), lerpf(0.02, 0.34, frog), lerpf(0.10, 0.12, frog))
		v[Pose.FOOT_L + s] = paddle.lerp(kick, go)
		v[Pose.TREAD_L + s] = Vector3(lerpf(-0.7, lerpf(-1.2, -0.1, frog), go), -k * 0.5 * frog, 0)
	v[Pose.KNEE] = Vector3(0.5, 0.5, 0)
	v[Pose.CURL] = Vector3(0.08, 0.08, 0.05)
	p.v = v


static func climb(p: Pose, height: float, t: float) -> void:
	## Hands and feet stay on the rungs while the body moves past them.
	var v: PackedVector3Array = p.v
	var cycle: float = height / 0.72
	v[Pose.HIP_P] = Vector3(0.02 * sin(TAU * cycle), -0.05, 0.06)
	v[Pose.HIP_R] = Vector3(-0.08, 0, 0.07 * sin(TAU * cycle))
	v[Pose.CHEST] = Vector3(-0.02, 0, -0.10 * sin(TAU * cycle))
	v[Pose.HEAD] = Vector3(0.28, 0.06 * sin(t * 0.8), 0)
	for s: int in 2:
		var k: float = -1.0 if s == 0 else 1.0
		var u: float = fposmod(cycle + s * 0.5, 1.0)
		# Half the cycle on a rung, half reaching for the next.
		var grab: float = 1.0 - u * 2.0 if u < 0.5 else smoothstep(0.5, 1.0, u)
		var off: float = 0.0 if u < 0.5 else sin(PI * (u - 0.5) * 2.0)
		v[HL + s] = Vector3(k * 0.155, lerpf(0.07, 0.43, grab), -0.31 + 0.08 * off)
		v[Pose.POLE_L + s] = Vector3(k * 1.0, -0.8, 0.4)
		var w: float = fposmod(cycle + 0.5 + s * 0.5, 1.0)
		var stand_on: float = 1.0 - w * 2.0 if w < 0.5 else smoothstep(0.5, 1.0, w)
		var lifted: float = 0.0 if w < 0.5 else sin(PI * (w - 0.5) * 2.0)
		v[Pose.FOOT_L + s] = Vector3(k * 0.11, lerpf(0.0, 0.36, stand_on), -0.15 + 0.09 * lifted)
		v[Pose.TREAD_L + s] = Vector3(0.05 - 0.3 * lifted, -k * 0.2, 0)
	v[Pose.KNEE] = Vector3(0.45, 0.45, 0)
	v[Pose.CURL] = Vector3(0.95, 0.95, 0.05)
	p.v = v


static func dodge(p: Pose, t: float, backwards: bool) -> void:
	var v: PackedVector3Array = p.v
	var tuck: float = smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.72, 1.0, t))
	if backwards:
		# A low hop back, one hand sweeping the ground.
		v[Pose.HIP_P] = Vector3(0, -0.20 * tuck - 0.04, 0.04)
		v[Pose.HIP_R] = Vector3(-0.35 * tuck, -0.35, 0)
		v[Pose.SPINE] = Vector3(-0.25 * tuck, 0.1, 0)
		v[Pose.HEAD] = Vector3(0.50 * tuck, 0.2, 0)
		v[Pose.LIFT] = Vector3(0, 0.10 * sin(PI * minf(t * 1.6, 1.0)), 0)
		v[Pose.FOOT_L] = Vector3(-0.13, 0.06 * tuck, -0.34 * tuck - 0.08)
		v[Pose.FOOT_R] = Vector3(0.14, 0.03 * tuck, 0.26 * tuck + 0.06)
		v[Pose.TREAD_L] = Vector3(0.35 * tuck, 0, 0)
		v[Pose.TREAD_R] = Vector3(-0.7 * tuck, -0.4, 0)
		v[HL] = Vector3(-0.22, -0.02, -0.33)
		v[HR] = Vector3(0.24, -0.33, 0.0).lerp(Vector3(0.36, 0.0, 0.16), 1.0 - tuck)
		p.v = v
		return
	# A shoulder roll: chin in, knees in, over once and up into a run.
	var spin: float = smoothstep(0.02, 0.90, t)
	v[Pose.ROLL] = Vector3(-TAU * spin, 0, 0.22 * sin(PI * spin))
	v[Pose.LIFT] = Vector3(0, -0.27 * tuck, 0)
	v[Pose.HIP_P] = Vector3(0, -0.10 * tuck, 0.04 * tuck)
	v[Pose.HIP_R] = Vector3(-0.35 * tuck, 0, 0)
	v[Pose.SPINE] = Vector3(-0.60 * tuck, 0, 0)
	v[Pose.CHEST] = Vector3(-0.50 * tuck, 0, 0)
	v[Pose.HEAD] = Vector3(-0.75 * tuck, 0, 0)
	v[Pose.FOOT_L] = Vector3(-0.09, 0.42 * tuck, -0.16 * tuck - 0.10 * (1.0 - tuck))
	v[Pose.FOOT_R] = Vector3(0.09, 0.36 * tuck, -0.10 * tuck + 0.12 * (1.0 - tuck))
	v[Pose.TREAD_L] = Vector3(-0.3 * tuck, 0, 0)
	v[Pose.TREAD_R] = Vector3(-0.4 * tuck, 0, 0)
	v[HL] = v[HL].lerp(Vector3(-0.13, -0.16, -0.32), tuck)
	v[HR] = v[HR].lerp(Vector3(0.13, -0.18, -0.32), tuck)
	v[Pose.CURL] = Vector3(0.6, 0.6, 0.1)
	p.v = v


static func hurt(p: Pose, t: float) -> void:
	var k: float = exp(-t * 6.0)
	var v: PackedVector3Array = p.v
	v[Pose.HIP_P] = Vector3(0, -0.07, 0.10 * k)
	v[Pose.HIP_R] = Vector3(-0.22, 0.25 * k, 0)
	v[Pose.SPINE] = Vector3(-0.22 * k, 0.15 * k, 0.10 * k)
	v[Pose.CHEST] = Vector3(0.34 * k - 0.15, 0.30 * k, 0.14 * k)
	v[Pose.HEAD] = Vector3(0.34 * k - 0.10, -0.35 * k, -0.22 * k)
	v[Pose.FOOT_L] = Vector3(-0.13, 0, -0.18)
	v[Pose.FOOT_R] = Vector3(0.14, 0.05 * k, 0.24)
	v[Pose.TREAD_R] = Vector3(-0.35, -0.3, 0)
	v[HL] = Vector3(-0.10, -0.08, -0.24).lerp(Vector3(-0.36, 0.10, -0.12), k)
	v[HR] = Vector3(0.24, -0.16, -0.14).lerp(Vector3(0.42, -0.02, 0.10), k)
	v[Pose.CURL] = Vector3(0.3, 0.6, 0.15 * k)
	p.v = v


static func drink(p: Pose, t: float) -> void:
	var up: float = smoothstep(0.0, 0.20, t)
	var v: PackedVector3Array = p.v
	v[Pose.HIP_P] = Vector3(0.01, -0.02, 0)
	v[Pose.SPINE] = Vector3(0.08 * up, 0, 0)
	v[Pose.CHEST] = Vector3(0.10 * up, 0, 0)
	v[Pose.HEAD] = Vector3(0.42 * up + 0.03 * sin(t * 22.0) * up, 0, 0)
	v[HR] = v[HR].lerp(Vector3(0.030, 0.232, -0.215), up)
	v[Pose.POLE_R] = Vector3(0.9, -0.5, 0.2)
	v[Pose.GRIP] = Vector3(0, 1, 0)
	v[Pose.AIM_R] = Vector3(-0.35, 0.9, 0.0).lerp(Vector3(-0.30, -0.40, 0.95), up)
	v[Pose.CURL].y = 0.72
	v[HL] = v[HL].lerp(Vector3(-0.21, -0.20, -0.10), up)
	p.v = v


static func cast(p: Pose, t: float) -> void:
	## The shoulders wind up and the right arm whips the thread forward.
	var u: float = clampf(t / 0.30, 0.0, 1.6)
	var back: float = smoothstep(0.0, 0.28, u) * (1.0 - smoothstep(0.30, 0.55, u))
	var out: float = smoothstep(0.32, 0.58, u) * (1.0 - smoothstep(1.15, 1.6, u))
	var k: float = maxf(back, out)
	var v: PackedVector3Array = p.v
	v[Pose.SPINE].y += -0.28 * back + 0.20 * out
	v[Pose.CHEST].y += -0.42 * back + 0.34 * out
	v[Pose.CHEST].x += 0.10 * back - 0.10 * out
	v[Pose.HEAD].y += 0.62 * back - 0.45 * out
	v[HR] = v[HR].lerp(Vector3(0.30, 0.30, 0.12), back).lerp(Vector3(0.10, 0.19, -0.43), out)
	v[Pose.POLE_R] = v[Pose.POLE_R].lerp(Vector3(0.8, -0.6, 0.3), k)
	v[Pose.GRIP].y *= 1.0 - k
	v[Pose.CURL].y = lerpf(v[Pose.CURL].y, 0.7 if back > out else 0.05, k)
	v[HL] = v[HL].lerp(Vector3(-0.15, 0.05, -0.35), back).lerp(Vector3(-0.30, -0.12, 0.10), out)
	v[Pose.HIP_P] += Vector3(0, -0.05 * k, -0.05 * out)
	v[Pose.FOOT_L] = v[Pose.FOOT_L].lerp(Vector3(-0.12, 0, -0.20), k * 0.8)
	v[Pose.FOOT_R] = v[Pose.FOOT_R].lerp(Vector3(0.13, 0.0, 0.18), k * 0.8)
	p.v = v


static func talk(p: Pose, t: float) -> void:
	## Listens with her weight on one leg and lets a hand explain now and then.
	stand(p, t, 0.0)
	var v: PackedVector3Array = p.v
	var wave: float = smoothstep(0.35, 0.8, sin(t * 0.85))
	var other: float = smoothstep(0.55, 0.9, sin(t * 0.85 + 2.6))
	v[HR] = v[HR].lerp(Vector3(0.19 + 0.03 * sin(t * 4.1), -0.03 + 0.03 * sin(t * 5.3), -0.29), wave)
	v[Pose.POLE_R] = v[Pose.POLE_R].lerp(Vector3(0.7, -0.9, 0.5), wave)
	v[Pose.WRIST_R] = Vector3(0.2, 0.5, 0) * wave
	v[HL] = v[HL].lerp(Vector3(-0.17, -0.05, -0.27), other)
	v[Pose.POLE_L] = v[Pose.POLE_L].lerp(Vector3(-0.7, -0.9, 0.5), other)
	v[Pose.CURL] = Vector3(lerpf(0.38, 0.15, other), lerpf(0.34, 0.12, wave), 0.02 * wave)
	v[Pose.HEAD] += Vector3(0.05 * sin(t * 2.7) * wave, 0.05 * sin(t * 1.1), 0.06 * other)
	p.v = v


static func sail(p: Pose, t: float, turn: float, speed: float) -> void:
	## Sitting at the stern with a hand on the tiller, leaning into turns.
	var v: PackedVector3Array = p.v
	var lean: float = clampf(turn * 0.22, -0.28, 0.28)
	var hop: float = sin(t * 2.1) * 0.006 * clampf(speed / 9.0, 0.2, 1.4)
	v[Pose.HIP_P] = Vector3(0, -0.41 + hop, 0.06)
	v[Pose.HIP_R] = Vector3(0.05, 0, lean * 0.4)
	v[Pose.SPINE] = Vector3(-0.05 - clampf(speed / 16.0, 0.0, 1.0) * 0.12, 0, lean * 0.5)
	v[Pose.CHEST] = Vector3(-0.02, -0.16, lean * 0.4)
	v[Pose.HEAD] = Vector3(0.10, 0.16 + lean * 0.7, -lean * 0.6)
	v[Pose.FOOT_L] = Vector3(-0.17, 0.0, -0.44)
	v[Pose.FOOT_R] = Vector3(0.14, 0.0, -0.33)
	v[Pose.TREAD_L] = Vector3(0.18, 0.15, 0)
	v[Pose.TREAD_R] = Vector3(0.0, -0.15, 0)
	v[Pose.KNEE] = Vector3(0.35, 0.30, 0)
	v[HR] = Vector3(0.29 - lean * 0.35, -0.23, 0.13)
	v[Pose.POLE_R] = Vector3(0.9, 0.1, 0.7)
	v[HL] = Vector3(-0.14, -0.20 + hop, -0.32)
	v[Pose.POLE_L] = Vector3(-0.9, 0.0, 0.5)
	v[Pose.CURL] = Vector3(0.45, 0.9, 0)
	p.v = v


static func down(p: Pose, t: float) -> void:
	## Drops to her knees, then folds forward onto one hand.
	var a: float = smoothstep(0.0, 0.35, t)
	var b: float = smoothstep(0.30, 0.85, t)
	var v: PackedVector3Array = p.v
	v[Pose.HIP_P] = Vector3(0, -0.44 * a - 0.09 * b, 0.05 * a)
	v[Pose.HIP_R] = Vector3(-0.15 * a - 0.40 * b, 0.10 * b, 0.08 * b)
	v[Pose.SPINE] = Vector3(-0.10 * a - 0.42 * b, 0, 0.05 * b)
	v[Pose.CHEST] = Vector3(-0.10 * a - 0.32 * b, 0.10 * b, 0)
	v[Pose.HEAD] = Vector3(-0.30 * a - 0.35 * b, 0.15 * b, 0.12 * b)
	v[Pose.FOOT_L] = Vector3(-0.12, 0.02 * a, 0.40 * a)
	v[Pose.FOOT_R] = Vector3(0.13, 0.02 * a, 0.36 * a)
	v[Pose.TREAD_L] = Vector3(-1.35 * a, 0, 0)
	v[Pose.TREAD_R] = Vector3(-1.35 * a, 0, 0)
	v[Pose.KNEE] = Vector3(0.12, 0.22, 0)
	v[HL] = Vector3(-0.27, -0.27, -0.05).lerp(Vector3(-0.18, -0.10, -0.38), b)
	v[HR] = Vector3(0.27, -0.27, -0.05).lerp(Vector3(0.20, 0.0, -0.38), b)
	v[Pose.CURL] = Vector3(0.15, 0.15, 0)
	p.v = v
