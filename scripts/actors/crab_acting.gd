class_name CrabActing
extends RefCounted
## Turns what the Inward Light is doing into claws, eyelids, lean and light.

var light: InwardLight
var _gaze: Spring = Spring.new()


func _init(owner: InwardLight) -> void:
	light = owner


func pose(delta: float) -> void:
	var model: CrabModel = light.model
	model.move(light.spot, light.yaw, delta)
	model.crouch = 0.0
	model.duck = 0.0
	model.spin = 0.4
	model.tilt = 0.0
	model.striking = light.state == Boss.State.ACT and light._move == "claw"
	model.grip = [0.3, 0.3] as Array[float]
	var narrow: float = 0.2
	var power: float = 0.8
	var look: float = light.beam_deg
	match light.state:
		Boss.State.INTRO:
			# It hides first. Then one eye.
			model.duck = 1.0 - smoothstep(1.2, 2.4, light.time)
			narrow = 1.0 - smoothstep(0.6, 2.0, light.time)
			look = light.deg_of(light.world.player.global_position)
		Boss.State.PATTERN: look = light.deg_of(light.world.player.global_position)
		Boss.State.TELL:
			var t: float = light.time / maxf(light.tell_for(light._move), 0.1) if light._move in ["beam", "claw"] else light.time / 1.4
			match light._move:
				"beam":
					narrow = lerpf(0.0, 0.8, t)
					power = 0.5 + 1.3 * t * (0.85 + 0.15 * sin(light.time * 26.0))
				"claw":
					model.reach[_side(light._aim)] = light.spot.lerp(light._aim, 0.6 + 0.25 * t) + Vector3.UP * lerpf(2.5, 6.5, smoothstep(0.0, 0.8, t))
					model.grip = [0.9 * t, 0.9 * t] as Array[float]
					model.crouch = 0.4 * t
					look = light.deg_of(light._aim)
				"scuttle":
					model.crouch = 0.9 * t
					model.tilt = 0.1 * sin(light.time * 18.0) * t
				"glass":
					model.tilt = 0.09 * sin(light.time * 22.0)
					narrow = 0.9
		Boss.State.ACT:
			match light._move:
				"beam":
					narrow = 0.55
					power = 1.9
					if light._held >= 0.0:
						narrow = 0.9 if fmod(light._held, 0.9) < 0.12 else 0.25
						power = 0.7
						look = light.yard.ANGLES[light._last_screen]
				"claw":
					var down: float = clampf(light.time / float(light.tune["claw_act_s"]), 0.0, 1.0)
					model.reach[_side(light._aim)] = light._aim + Vector3.UP * lerpf(6.0, 0.7, down * down)
					model.crouch = 0.7 * down
				"scuttle": model.tilt = 0.12
		Boss.State.EXPOSED:
			# Dazzled: it covers its face and forgets the key in its back.
			model.crouch = 1.0
			model.duck = 1.0
			model.spin = 7.0
			narrow = 1.0
			power = 0.3
			model.show_clasp(true)
		Boss.State.CAPPED, Boss.State.HALF_BREAK:
			model.tilt = 0.16 * sin(light.time * 16.0) * maxf(0.0, 1.0 - light.time / 1.5)
			model.duck = 1.0 - smoothstep(0.6, 1.6, light.time)
		Boss.State.RELEASED:
			narrow = 0.1
			model.warm = 1.0
			look = rad_to_deg(PI / 2.0 + light.yaw)
			model.duck = 0.0 if light._set_free else 0.6
	model.narrow = lerpf(model.narrow, narrow, 1.0 - exp(-10.0 * delta))
	model.power = lerpf(model.power, power, 1.0 - exp(-14.0 * delta))
	if light.state != Boss.State.DORMANT:
		var gaze: float = Geo.yaw_to(light.arena_centre, light.yard.at_angle(look, 5.0))
		if light.state == Boss.State.ACT:
			model.eye_yaw = lerp_angle(model.eye_yaw, gaze, 1.0 - exp(-30.0 * delta))
			_gaze.snap(model.eye_yaw)
		else:
			_gaze.x = model.eye_yaw
			model.eye_yaw = _gaze.turn(gaze, 14.0, delta)
	model.pose(delta)


func _side(at: Vector3) -> int:
	## The claw on the side of a point: 0 left, 1 right.
	return 1 if Geo.flat(at - light.spot).dot(light.model.global_basis.x) > 0.0 else 0
