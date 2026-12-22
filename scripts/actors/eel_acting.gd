class_name EelActing
extends RefCounted
## Turns what the Eel is doing into jaw, tail, eyes and lean.

var eel: LocksmithEel


func _init(owner: LocksmithEel) -> void:
	eel = owner


func pose(state: Boss.State, move: String, time: float, delta: float) -> void:
	var model: EelModel = eel.model
	var tune: Dictionary = eel.tune
	var gape: float = 0.12
	var lift: float = 0.0
	var slap: float = 0.0
	var eyes: float = 0.9
	model.pitch = lerpf(model.pitch, 0.0, 1.0 - exp(-8.0 * delta))
	match state:
		Boss.State.INTRO: gape = 0.5 * absf(sin(time * 5.0))
		Boss.State.TELL:
			if move == "breach":
				gape = 0.75 * time / eel.tell_for("breach")
				eyes = 0.9 + 0.5 * sin(time * 20.0)
			elif move == "tail":
				lift = clampf(time / 0.6, 0.0, 1.0)
				slap = -0.12 * smoothstep(0.7, 1.0, time / eel.slow(tune["tail_tell_s"]))
		Boss.State.ACT:
			if move == "breach":
				gape = 0.95 if time < float(tune["breach_s"]) * 0.9 else 0.2
				model.pitch = 0.0
			elif move == "tail":
				slap = clampf(time / (float(tune["tail_act_s"]) * 0.55), 0.0, 1.0)
				lift = 1.0 - smoothstep(float(tune["tail_act_s"]) + 0.3, float(tune["tail_act_s"]) + float(tune["tail_rest_s"]), time)
		Boss.State.EXPOSED:
			gape = 0.02 if eel.caught else 0.6
			model.roll = 0.1 * sin(time * 11.0) * maxf(0.2, 1.0 - time / 2.0)
			eyes = 0.35
		Boss.State.CAPPED, Boss.State.HALF_BREAK: gape = 0.8
		Boss.State.RELEASED:
			gape = 0.35
			eyes = 1.1
	if state != Boss.State.EXPOSED:
		model.roll = lerpf(model.roll, 0.0, 0.1)
	model.gape = gape
	model.tail_lift = move_toward(model.tail_lift, lift, delta * 3.0)
	model.tail_slap = lerpf(model.tail_slap, slap, 1.0 - exp(-30.0 * delta))
	model.set_eyes(eyes)
	model.show_clasp(eel.is_exposed(), time)
	model.follow(eel.head, delta)
