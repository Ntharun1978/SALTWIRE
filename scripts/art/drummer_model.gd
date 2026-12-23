class_name DrummerModel
extends FieldBody
## A small barrel on two stout legs with a mallet in each fist. Its lid is its hat. Set free, it sits down as a drum.

const UPPER: float = 0.25
const LOWER: float = 0.26
const STAND: float = 0.42

var _barrel: Node3D = Node3D.new()
var _lid: Node3D = Node3D.new()
var _eyes: Node3D = Node3D.new()
var _arms: Array[Node3D] = []
var _bones: MultiMesh
var _shoes: MultiMesh
var _p: Spring.Many = Spring.Many.new({"y": STAND, "tip": 0.0, "roll": 0.0, "gone": 0.0}, {"y": STAND})
var _sway: Spring.Place = Spring.Place.new()
var _arm: Array[Spring] = [Spring.new(0.4), Spring.new(0.4)]
var _hat: Spring = Spring.new()
var _hop: Spring = Spring.new()
var _clock: float = randf() * 10.0


func _ready() -> void:
	add_child(_barrel)
	_barrel.position.y = 0.42
	var wood: Color = Art.c("wood_light")
	var hoop: Color = Art.c("brass")
	var k: MeshKit = MeshKit.new(4)
	k.lathe([Vector2(0.0, 0.0), Vector2(0.40, 0.0), Vector2(0.52, 0.30), Vector2(0.53, 0.52), Vector2(0.46, 0.92), Vector2(0.40, 0.90), Vector2(0.40, 0.72), Vector2(0.0, 0.72)], 12,
		[Art.c("wood_dark"), wood, wood, wood, wood, Art.c("wood_dark"), Art.c("wood_dark"), Art.c("lamp_warm")], false)
	for y: float in [0.12, 0.74]:
		k.ring(Vector3(0, y, 0), Vector3.UP, 0.455 + (0.02 if y > 0.5 else 0.0), 0.03, hoop, 16, 4)
	for i: int in 12:
		var a: float = TAU * (i + 0.5) / 12.0
		var out: Vector3 = Vector3(cos(a), 0, sin(a))
		k.cyl(out * 0.43 + Vector3.UP * 0.05, out * 0.53 + Vector3.UP * 0.42, 0.012, 0.012, Art.c("wood_dark"), 4)
	# The clasp glows inside, under the lid.
	k.ring(Vector3(0, 0.80, 0), Vector3.UP, 0.2, 0.05, hoop, 14, 5)
	_barrel.add_child(_own(k))
	_eyes.position = Vector3(0, 0.60, -0.50)
	var e: MeshKit = MeshKit.new()
	for s: float in [-1.0, 1.0]:
		e.ball(Vector3(s * 0.15, 0, 0), Vector3(0.085, 0.11, 0.05), Art.c("cream"), 8, 5)
		e.ball(Vector3(s * 0.15, -0.01, -0.045), Vector3(0.035, 0.05, 0.02), Art.c("news_ink"), 6, 4)
		e.beam(Vector3(s * 0.07, 0.15, -0.02), Vector3(s * 0.25, 0.19, -0.0), 0.04, 0.035, Art.c("wood_dark"))
	_eyes.add_child(_own(e))
	_barrel.add_child(_eyes)
	_lid.position = Vector3(0, 0.93, 0.42)
	var l: MeshKit = MeshKit.new()
	l.cyl(Vector3(0, 0, -0.42), Vector3(0, 0.07, -0.42), 0.50, 0.48, Art.c("wood"), 12, false)
	l.cyl(Vector3(0, 0.07, -0.42), Vector3(0, 0.085, -0.42), 0.40, 0.40, Art.c("cream"), 12, false)
	l.ring(Vector3(0, 0.13, -0.42), Vector3.RIGHT, 0.07, 0.022, hoop, 10, 4)
	_lid.add_child(_own(l))
	_barrel.add_child(_lid)
	for s: float in [-1.0, 1.0]:
		var arm: Node3D = Node3D.new()
		arm.position = Vector3(s * 0.52, 0.55, -0.02)
		var m: MeshKit = MeshKit.new()
		m.tube(PackedVector3Array([Vector3.ZERO, Vector3(s * 0.18, -0.12, -0.06), Vector3(s * 0.16, -0.10, -0.30)]), [0.07, 0.06, 0.055], 6, [Art.c("wood_dark")])
		m.cyl(Vector3(s * 0.16, -0.10, -0.24), Vector3(s * 0.12, 0.02, -0.92), 0.03, 0.03, Art.c("wood"), 6)
		m.ball(Vector3(s * 0.12, 0.03, -0.98), Vector3(0.15, 0.13, 0.15), Art.c("tile_cool"), 8, 6)
		arm.add_child(_own(m))
		_barrel.add_child(arm)
		_arms.append(arm)
	_grow_legs()


func _grow_legs() -> void:
	## Two short legs under a heavy barrel: it has to throw its weight over one foot to lift the other.
	legs = Legs.new()
	legs.upper = UPPER
	legs.lower = LOWER
	legs.reach = 0.40
	legs.duty = 0.58
	legs.slow_s = 0.55
	legs.quick_s = 0.3
	legs.lift = 0.12
	legs.slack = 0.08
	legs.shuffle_s = 0.18
	var g: MeshKit = MeshKit.new()
	g.cyl(Vector3(0, -0.02, 0), Vector3(0, 0.27, 0), 0.10, 0.085, Art.c("wood_dark"), 7)
	_bones = _many(g, 4, 1.6)
	g = MeshKit.new()
	g.box(Vector3(0, 0.05, -0.06), Vector3(0.20, 0.10, 0.32), Art.c("slate_dark"))
	_shoes = _many(g, 2, 1.6)
	for s: float in [-1.0, 1.0]:
		legs.add(Vector3(s * 0.21, 0.04, 0.0), Vector3(s * 0.23, 0.0, 0.0), Vector3(s * 0.3, 0.0, -1.0), 0.0 if s < 0.0 else 0.5)


func pose(state: String, t: float, tell: float, speed: float, delta: float) -> void:
	_clock += delta
	var walk: float = clampf(speed, 0.0, 1.0)
	var swing: float = cos((legs.phase - 0.3) * TAU) * walk
	var want: Dictionary = {"y": STAND - 0.03 * walk + 0.006 * sin(_clock * 2.2), "tip": -0.05 * walk + clampf(push.z * 0.012, -0.15, 0.15)}
	var arms: Array[float] = [0.35 + 0.35 * swing, 0.35 - 0.35 * swing]
	var lid: float = 0.0
	var quick: float = 17.0
	var grip: float = 0.55
	match state:
		"IDLE":
			# Keeps time quietly on its own knees.
			var beat: float = fposmod(t * 1.5, 4.0)
			arms = [0.5 + 0.35 * maxf(sin(beat * TAU), 0.0) * float(beat < 2.0), 0.5 + 0.35 * maxf(sin(beat * TAU), 0.0) * float(beat >= 2.0)]
		"NOTICE":
			want["y"] = STAND + 0.05 * absf(sin(t * 9.0))
			arms = [1.2, 1.2]
		"TELL":
			# Both mallets climb, then hang there for a breath. The barrel leans back under their weight.
			var f: float = smoothstep(0.0, 0.75, t / tell)
			var up: float = lerpf(0.2, 2.55, f) + 0.06 * sin(t * 30.0) * f
			arms = [up, up]
			want = {"y": STAND + 0.035 * f - 0.05 * sin(minf(t / tell / 0.3, 1.0) * PI), "tip": 0.17 * f}
			quick = 24.0
			grip = 0.9
		"ACT":
			# The mallets strike, spring back off the skin, and come to rest.
			var bounce: float = 0.75 * exp(-5.0 * t) * absf(sin(t * 13.0)) if t > 0.06 else 0.0
			arms = [-0.75 + bounce, -0.75 + bounce * 0.8]
			want = {"y": STAND - 0.09 * exp(-3.0 * t), "tip": -0.24 * exp(-2.0 * t)}
			quick = 45.0
			grip = 0.8
		"EXPOSED":
			# The lid has flown open and it sways about, seeing stars.
			lid = -1.9 + 0.1 * sin(t * 11.0)
			arms = [-0.3 + 0.2 * sin(t * 7.0), -0.3 - 0.2 * sin(t * 7.0)]
			want = {"y": STAND - 0.05, "roll": 0.14 * sin(t * 4.2), "tip": 0.06 * sin(t * 2.9)}
			quick = 14.0
			grip = 0.35
		"RELEASED":
			var f: float = smoothstep(0.0, 1.1, t)
			want = {"y": lerpf(STAND, 0.0, f), "gone": f}
			lid = -1.9 * (1.0 - f)
			arms = [lerpf(-0.3, -0.62, f), lerpf(-0.3, -0.62, f)]
	_p.to(want, quick, delta)
	var lean: Vector3 = _sway.to(Vector3(legs.load_at.x * (0.42 if walk > 0.1 else 0.2), absf(swing) * 0.03, 0.0), 15.0, delta)
	_barrel.position = Vector3(lean.x, float(_p.x["y"]) + lean.y, 0.0)
	_barrel.rotation = Vector3(_p.x["tip"], swing * 0.09, float(_p.x["roll"]) - lean.x * 1.5 + clampf(turning * walk * 0.03, -0.1, 0.1))
	# The lid is loose: it lifts a little whenever the barrel drops away under it.
	_lid.rotation.x = minf(_hat.to(lid, 19.0, delta, 0.3), 0.0)
	_lid.position.y = 0.93 + maxf(_hop.to(clampf(-(_p.speed("y") + _sway.v.y) * 0.10, 0.0, 0.10), 30.0, delta, 0.4), 0.0)
	_eyes.scale.y = 0.15 if fposmod(_clock, 3.1) < 0.12 or state == "RELEASED" else 1.0
	for i: int in 2:
		_arms[i].rotation.x = _arm[i].to(arms[i], quick * 1.4, delta, grip)
	_lay_legs(delta)


func _lay_legs(delta: float) -> void:
	_step_legs(_barrel.transform, delta)
	var small: float = maxf(1.0 - float(_p.x["gone"]), 0.02)
	for i: int in 2:
		_bones.set_instance_transform(i * 2, Legs.bone(legs.hip[i], legs.knee[i], UPPER, small))
		_bones.set_instance_transform(i * 2 + 1, Legs.bone(legs.knee[i], legs.foot[i] + Vector3.UP * 0.03, LOWER, small * 0.9))
		_shoes.set_instance_transform(i, _flat_foot(i).scaled_local(Vector3.ONE * small))
