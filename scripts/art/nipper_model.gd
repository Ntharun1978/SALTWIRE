class_name NipperModel
extends FieldBody
## Slate-blue crab, stapler claw in front, brass clasp on the back. Opens into a real stapler when released.

const UPPER: float = 0.36
const LOWER: float = 0.54

var _shell: Node3D = Node3D.new()
var _claw: Node3D = Node3D.new()
var _jaw: Node3D = Node3D.new()
var _eyes: Node3D = Node3D.new()
var _upper: MultiMesh
var _lower: MultiMesh
var _p: Spring.Many = Spring.Many.new({"y": 0.0, "z": 0.0, "tip": 0.0, "fold": 0.0, "air": 0.0})
var _bite: Spring = Spring.new(0.12)
var _sway: Spring.Place = Spring.Place.new()
var _look: Spring.Place = Spring.Place.new()
var _clock: float = randf() * 10.0


func _ready() -> void:
	add_child(_shell)
	var k: MeshKit = MeshKit.new()
	k.ball(Vector3(0, 0.46, 0.05), Vector3(0.52, 0.30, 0.46), Art.c("slate"), 10, 5, false)
	k.box(Vector3(0, 0.36, 0.0), Vector3(0.86, 0.12, 0.72), Art.c("slate_dark"))
	k.ring(Vector3(0, 0.62, 0.42), Vector3(0, 0.4, 1), 0.13, 0.04, Art.c("brass"), 12, 5)
	k.box(Vector3(0, 0.62, 0.42), Vector3(0.1, 0.1, 0.1), Art.c("brass"))
	_shell.add_child(_own(k))
	_eyes.position = Vector3(0, 0.62, -0.34)
	var e: MeshKit = MeshKit.new()
	for x: float in [-0.16, 0.16]:
		e.cyl(Vector3(x, 0, 0), Vector3(x * 1.2, 0.24, -0.08), 0.03, 0.03, Art.c("slate_dark"), 5)
		e.ball(Vector3(x * 1.2, 0.28, -0.08), Vector3.ONE * 0.075, Art.c("pearl"), 6, 4)
	_eyes.add_child(_own(e))
	_shell.add_child(_eyes)
	_grow_legs()
	_claw.position = Vector3(0, 0.42, -0.42)
	_shell.add_child(_claw)
	var low: MeshKit = MeshKit.new()
	low.box(Vector3(0, 0, -0.36), Vector3(0.24, 0.08, 0.72), Art.c("steel"))
	low.box(Vector3(0, 0.05, -0.68), Vector3(0.2, 0.06, 0.1), Art.c("slate_dark"))
	_claw.add_child(_own(low))
	var up: MeshKit = MeshKit.new()
	up.box(Vector3(0, 0.08, -0.36), Vector3(0.26, 0.14, 0.76), Art.c("slate"), null, 0.8)
	_jaw.add_child(_own(up))
	_claw.add_child(_jaw)


func _grow_legs() -> void:
	## Six legs that step in two sets of three, like a hermit crab: there is always a tripod under it.
	legs = Legs.new()
	legs.upper = UPPER
	legs.lower = LOWER
	legs.reach = 0.42
	legs.duty = 0.54
	legs.slow_s = 0.5
	legs.quick_s = 0.24
	legs.lift = 0.16
	legs.slack = 0.1
	legs.shuffle_s = 0.13
	legs.shuffle_most = 3
	for i: int in 6:
		var side: float = -1.0 if i < 3 else 1.0
		var row: int = i % 3
		# Each foot lands a little off the beat of its set, as in a real crab.
		legs.add(Vector3(side * 0.36, 0.38, -0.25 + row * 0.27), Vector3(side * (0.80 + 0.05 * (row % 2)), 0.0, -0.46 + row * 0.47), Vector3(side * 0.5, 1.0, 0.0), fposmod(0.5 * (i % 2) + 0.04 * (row - 1), 1.0))
	var m: MeshKit = MeshKit.new()
	m.cyl(Vector3.ZERO, Vector3(0, UPPER, 0), 0.05, 0.047, Art.c("slate"), 5)
	_upper = _many(m, 6, 1.6)
	m = MeshKit.new()
	m.cyl(Vector3.ZERO, Vector3(0, LOWER, 0), 0.045, 0.015, Art.c("steel"), 5)
	_lower = _many(m, 6, 1.6)


func pose(state: String, t: float, tell: float, strike: float, speed: float, delta: float) -> void:
	_clock += delta
	var calm: float = 0.0 if Settings.get_value("reduced_motion") else 1.0
	var want: Dictionary = {"y": 0.012 * sin(_clock * 2.6), "tip": clampf(push.z * 0.006, -0.12, 0.12)}
	var jaw: float = 0.12 + 0.05 * sin(_clock * 1.7)
	var quick: float = 22.0
	match state:
		"NOTICE":
			# Up on its toes to see.
			want["y"] = 0.13 * smoothstep(0.0, 0.2, t)
			want["tip"] = 0.12
			jaw = 0.5
		"TELL":
			# Three clicks, crouching further back on each one. The feet stay where they are.
			var part: float = t / tell * 3.0
			var back: float = (floorf(part) + smoothstep(0.0, 0.45, fposmod(part, 1.0))) / 3.0
			jaw = 0.75 * absf(cos(part * PI))
			want = {"y": -0.13 * back, "z": 0.30 * back, "tip": -0.18 * back}
			quick = 30.0
		"ACT":
			jaw = 0.9
			want = {"y": 0.10 * sin(minf(t / strike, 1.0) * PI), "z": -0.12, "tip": 0.2, "air": 1.0 if t < strike * 0.85 else 0.0}
			quick = 55.0
		"EXPOSED":
			# The claw is stuck in the ground, the clasp on its back is up. It heaves at it, rests, and heaves again.
			jaw = 0.0
			var heave: float = maxf(sin(t * 5.0), 0.0)
			want = {"y": 0.05 - 0.03 * heave, "z": 0.09 * heave, "tip": -0.36 + 0.10 * heave + 0.01 * calm * sin(t * 40.0) * heave}
		"RELEASED":
			# Folds flat into a desk stapler.
			var f: float = smoothstep(0.0, 1.2, t)
			want = {"y": -0.26 * f, "fold": f, "air": f}
			jaw = lerpf(0.6, 0.06, f)
	_p.to(want, quick, delta)
	_bite.to(jaw, 46.0, delta, 0.6)
	var lean: Vector3 = _sway.to(Vector3(legs.load_at.x * 0.1, absf(sin(legs.phase * TAU)) * 0.022 if speed > 0.3 else 0.0, legs.load_at.z * 0.08), 16.0, delta)
	_shell.position = Vector3(lean.x, _p.x["y"] + lean.y, float(_p.x["z"]) + lean.z)
	_shell.rotation = Vector3(_p.x["tip"], 0.0, -lean.x * 1.6 + clampf(-turning * 0.02, -0.08, 0.08))
	_jaw.rotation.x = _bite.x
	# The eyes and the heavy claw arrive later than the shell.
	var drag: Vector3 = _look.to(Vector3(clampf(push.z * 0.012, -0.5, 0.5) - _p.speed("tip") * 0.05, clampf(-turning * 0.05, -0.3, 0.3), clampf(-push.x * 0.012, -0.4, 0.4)), 17.0, delta, 0.32)
	_eyes.rotation = Vector3(drag.x + 0.06 * sin(_clock * 0.9), 0.0, drag.z + drag.y)
	_claw.rotation = Vector3(-drag.x * 0.35 - (0.05 * sin(_clock * 1.7) if state == "APPROACH" else 0.0), drag.y, 0.0)
	_lay_legs(_p.x["fold"], delta)


func _lay_legs(fold: float, delta: float) -> void:
	legs.flight = clampf(_p.x["air"], 0.0, 1.0)
	for i: int in 6:
		var side: float = -1.0 if i < 3 else 1.0
		var row: int = i % 3
		# In the air the legs trail behind. Folded away, they lie along the shell.
		legs.hang[i] = Vector3(side * 0.66, 0.2, -0.1 + row * 0.42).lerp(Vector3(side * 0.3, 0.1, -0.1 + row * 0.2), fold)
	_step_legs(_shell.transform, delta)
	var thin: float = lerpf(1.0, 0.4, clampf(fold, 0.0, 1.0))
	for i: int in 6:
		_upper.set_instance_transform(i, Legs.bone(legs.hip[i], legs.knee[i], UPPER, thin))
		_lower.set_instance_transform(i, Legs.bone(legs.knee[i], legs.foot[i], LOWER, thin))
