class_name EelActing
extends RefCounted
## Turns what the Eel is doing into jaw, tail, eyes and lean.

var eel: LocksmithEel
var _glide: Spring.Glide = Spring.Glide.new()
var _lift: Spring = Spring.new()
var _slap: Spring = Spring.new()
var _roll: Spring = Spring.new()
var _pitch: Spring = Spring.new()


func _init(owner: LocksmithEel) -> void:
	eel = owner
	_glide.catch_up = 10.0


func pose(state: Boss.State, move: String, time: float, delta: float) -> void:
	var model: EelModel = eel.model
	var tune: Dictionary = eel.tune
	var gape: float = 0.12
	var lift: float = 0.0
	var slap: float = 0.0
	var eyes: float = 0.9
	var roll: float = 0.0
	match state:
		Boss.State.INTRO: gape = 0.5 * absf(sin(time * 5.0))
		Boss.State.TELL:
			if move == "breach":
				gape = 0.75 * time / eel.tell_for("breach")
				eyes = 0.9 + 0.5 * sin(time * 20.0)
			elif move == "tail":
				lift = smoothstep(0.0, 0.6, time)
				slap = -0.12 * smoothstep(0.7, 1.0, time / eel.slow(tune["tail_tell_s"]))
		Boss.State.ACT:
			if move == "breach":
				gape = 0.95 if time < float(tune["breach_s"]) * 0.9 else 0.2
			elif move == "tail":
				slap = clampf(time / (float(tune["tail_act_s"]) * 0.55), 0.0, 1.0)
				slap = lerpf(-0.12, 1.0, slap * slap)
				lift = 1.0 - smoothstep(float(tune["tail_act_s"]) + 0.3, float(tune["tail_act_s"]) + float(tune["tail_rest_s"]), time)
		Boss.State.EXPOSED:
			gape = 0.02 if eel.caught else 0.6
			roll = 0.1 * sin(time * 11.0) * maxf(0.2, 1.0 - time / 2.0)
			eyes = 0.35
		Boss.State.CAPPED, Boss.State.HALF_BREAK: gape = 0.8
		Boss.State.RELEASED:
			gape = 0.35
			eyes = 1.1
	model.roll = _roll.to(roll, 24.0, delta)
	model.pitch = _pitch.to(0.0, 14.0, delta, 0.6)
	model.gape = gape
	model.tail_lift = clampf(_lift.to(lift, 11.0, delta), 0.0, 1.0)
	if state != Boss.State.TELL and move != "tail" and _lift.x > 0.03:
		# The tail slides back into the water as it lies. It does not rear up again.
		slap = _slap.x
	model.tail_slap = _slap.to(slap, 60.0, delta)
	model.set_eyes(eyes)
	model.show_clasp(eel.is_exposed(), time)
	# When it tears itself off the rail it has to get a ton of brass going first.
	var loose: bool = state in [Boss.State.CAPPED, Boss.State.HALF_BREAK]
	model.follow(eel.head + _glide.follow(eel.head, delta, 8.0 if loose else 12.0, 4.0 if loose else 0.3, 2.0 if loose else 0.7), delta)
