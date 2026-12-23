class_name MotherPose
extends RefCounted
## How Glassmother holds herself: height, neck, door, lids and breath for every state and move.

var b: Glassmother
var _taps: float = 0.0
var _turn: Spring = Spring.new()
var _begun: bool = false


func _init(boss: Glassmother) -> void:
	b = boss


func run(delta: float) -> void:
	var eye: Vector3 = b.world.player.global_position + Vector3.UP
	var look: float = Geo.yaw_to(b.global_position, eye)
	var want: Dictionary = {"height": 2.9, "glow": 0.35}
	var tip: Vector3 = Vector3(0.6 * sin(b.time * 1.1), 4.4 + 0.3 * sin(b.time * 1.9), -4.1)
	var rate: float = 5.0
	match b.state:
		Boss.State.DORMANT:
			look = Geo.yaw_to(b.arena_centre, b.region.pt("GB_PAD"))
			if b.is_free():
				want = {"height": 1.75, "wide": 0.5, "door": 1.0, "glow": 0.75, "lids": 0.45}
				tip = Vector3(1.9, 5.6, -1.9)
			else:
				# She rocks the bowl and hums. The neck lies round it like an arm.
				want = {"height": 2.0, "rock": 0.5, "lids": 0.8, "glow": 0.15}
				tip = Vector3(2.5, 3.6, -1.7)
		Boss.State.INTRO:
			var up: float = smoothstep(0.3, 1.2, b.time)
			want = {"height": lerpf(2.0, 3.5, up), "glow": 0.8 * up, "swell": 0.4 * up, "lids": 1.0 - up}
			tip = Vector3(0, 5.4 * up + 1.0, -3.4)
		Boss.State.TELL, Boss.State.ACT:
			var pose: Array = _fight_pose(want, tip)
			tip = pose[0]
			rate = pose[1]
			if b._move == "fan":
				look = b._aim
		Boss.State.EXPOSED:
			# Shocked cold. She sinks onto her elbows and the door hangs open.
			look = b._aim
			want = {"height": 1.62, "wide": 0.9, "door": 1.0, "glow": 0.9, "tilt": 0.10, "lids": 0.55 + 0.3 * sin(b.time * 9.0)}
			tip = Vector3(2.5, 0.9 + 0.1 * sin(b.time * 6.0), -3.6)
		Boss.State.CAPPED:
			want = {"height": 3.3, "rock": 0.7, "glow": 0.2}
			tip = Vector3(-1.2, 5.2, -2.6)
		Boss.State.HALF_BREAK:
			want = {"height": 3.4, "rock": 1.0, "swell": 0.5, "glow": 0.9}
			tip = Vector3(1.8 * sin(b.time * 3.0), 5.5, -2.8)
		Boss.State.RELEASED:
			want = {"height": 2.2, "door": 0.6, "glow": 0.6, "rock": 0.4, "lids": 0.6}
			tip = Vector3(1.9, 4.8, -2.1)
	if not _begun:
		_begun = true
		_turn.snap(b.yaw)
	b.yaw = _turn.turn(look, 7.2, delta)
	b.rotation.y = b.yaw
	b.seat.settle(b, b.model, delta, 40.0, 5.0, 0.35)
	b.model.reach = tip
	var taps: int = b.model.drive(want, eye, delta, rate)
	_taps = maxf(_taps - delta, 0.0)
	if taps > 0 and _taps <= 0.0 and b.state != Boss.State.DORMANT:
		_taps = 0.16
		Audio.play("bowl_tap", b.global_position, 0.7)


func _fight_pose(want: Dictionary, tip: Vector3) -> Array:
	var t: float = b.time / b.tell_length() if b.state == Boss.State.TELL else 1.0
	match b._move:
		"fan":
			if b.state == Boss.State.TELL:
				# In goes the breath: up and back, everything swells, then the neck drops to the start of the sweep.
				var down: float = smoothstep(0.55, 0.95, t)
				want.merge({"swell": minf(t * 1.6, 1.0), "tilt": -0.14 * (1.0 - down), "glow": 0.4 + t, "height": lerpf(3.4, 2.4, down)}, true)
				return [Vector3(0, 5.2, -3.0).lerp(_flat_reach(b._aim + b._side * b._half_arc(), 1.5), down), 9.0]
			var s: float = clampf(b.time / float(b.tune["sweep_s"]), 0.0, 1.0)
			want.merge({"swell": 1.0 - s, "glow": 1.2, "height": 2.3, "wide": 0.4}, true)
			return [_flat_reach(b._aim + b._side * b._half_arc() * (1.0 - 2.0 * s), 1.5), 24.0]
		"gobs":
			want.merge({"swell": 0.7 * t if b.state == Boss.State.TELL else 0.2, "tilt": -0.1, "glow": 0.8}, true)
			return [Vector3(0, 5.6, -3.2), 8.0]
		"slam":
			want.merge({"height": 3.3 if b.state == Boss.State.TELL else 2.5, "tilt": -0.05}, true)
			return [Vector3(-1.4, 5.0, -3.0), 7.0]
		"rest":
			# Out of breath.
			want.merge({"height": 2.4, "glow": 0.2, "lids": 0.45, "swell": 0.25 * maxf(sin(b.time * 5.0), 0.0)}, true)
			return [Vector3(0.7, 2.2 + 0.2 * sin(b.time * 5.0), -4.6), 4.0]
	return [tip, 5.0]


func _flat_reach(a: float, high: float) -> Vector3:
	var dir: Vector3 = Basis(Vector3.UP, -b.yaw) * Geo.yaw_dir(a)
	return dir * 4.6 + Vector3.UP * high
