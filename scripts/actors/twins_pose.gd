class_name TwinsPose
extends RefCounted
## How both hares hold themselves. The image copies the real one exactly, which is what makes it an image.

var b: CinderTwins
## Seconds since the last landing.
var _down: float = 9.0
var _shadow: Spring.Seat = Spring.Seat.new()


func _init(boss: CinderTwins) -> void:
	b = boss
	b.seat.glide.catch_up = 10.0
	_shadow.glide.catch_up = 10.0


func run(delta: float) -> void:
	if not b.visible:
		b.image.tick(delta, false)
		return
	b.yaw = lerp_angle(b.yaw, b._turn[0], 1.0 - exp(-9.0 * delta))
	b.rotation.y = b.yaw
	b.image.rotation.y = lerp_angle(b.image.rotation.y, b._turn[1], 1.0 - exp(-9.0 * delta))
	for m: HareModel in [b.model, b.image.model]:
		if not m.legs.ground.is_valid():
			m.legs.ground = func(_at: Vector3) -> float: return b.arena_centre.y
	b.seat.settle(b, b.model, delta, 16.0, 13.0, 0.2, 0.8)
	_shadow.settle(b.image, b.image.model, delta, 16.0, 13.0, 0.2, 0.8)
	b.image.tick(delta, not (b.is_exposed() and b.half == 2) and b.state != Boss.State.RELEASED)
	var want: Dictionary = {"lungs": 0.5 + 0.2 * sin(b.time * 2.4), "ears": 0.0}
	var rate: float = 9.0
	match b.state:
		Boss.State.DORMANT: want = {"crouch": 1.0, "head": 0.4, "ears": 0.9, "lungs": 0.5 + 0.45 * sin(b.time * 1.6)}
		Boss.State.INTRO: want = {"stand": smoothstep(0.2, 0.6, b.time), "ears": -0.3, "lungs": 1.0, "beat": 1.0 if b.time > 1.0 else 0.0}
		Boss.State.TELL:
			var t: float = b.time / b.tell_length()
			if b._move == "thump":
				want = {"stand": 0.35, "stamp": t, "beat": 0.6, "ears": -0.2, "lungs": 0.8}
			elif b._move == "cross":
				want = {"crouch": 0.7, "tip": -0.1, "head": 0.3, "ears": 1.2, "lungs": 0.4 + t, "stamp": 0.35}
			else:
				want = {"crouch": 1.0, "tip": -0.16 * t, "ears": 0.7, "lungs": 0.3 + 1.1 * t}
		Boss.State.EXPOSED:
			# Winded. The bellows work hard, and the chest hangs open.
			want = {"crouch": 0.55, "tip": 0.12, "head": 0.25, "ears": 0.55, "lungs": 0.7 + 0.6 * sin(b.time * 8.0)}
		Boss.State.CAPPED: want = {"stand": 0.5, "ears": -0.4, "lungs": 1.2}
		Boss.State.HALF_BREAK: want = {"stand": 1.0, "beat": 1.0, "ears": -0.4, "lungs": 1.2}
		Boss.State.RELEASED: want = {"crouch": 0.8, "head": 0.2, "ears": 0.5, "lungs": 0.5}
	if b._flight >= 0.0:
		_down = 0.0
		want = _leap_pose(minf(b._flight, 1.0))
		rate = 20.0
	elif b.state == Boss.State.RELEASED and b.global_position.y > b.arena_centre.y + 0.25:
		want = _leap_pose(0.5)
	else:
		_down += delta
		# The landing runs through the whole animal: down into the shoulders, then the haunches swing under it.
		var give: float = exp(-5.5 * _down)
		if give > 0.02:
			want["crouch"] = maxf(want.get("crouch", 0.0), 0.95 * give)
			want["tip"] = float(want.get("tip", 0.0)) - 0.22 * exp(-10.0 * _down)
			want["hinds"] = 1.0 if _down < 0.05 else 0.0
			want["kick"] = 0.5 if _down < 0.05 else -0.6
			rate = 13.0
	b.model.drive(want, delta, rate, b.is_exposed())
	b.image.model.drive(want, delta, rate, b.is_exposed() and b.half == 1)
	var seen: bool = b.is_exposed() and b.half == 2
	b.model.frost(1.0 if seen else 0.0)
	if seen:
		b.frost.draw_hare(b.global_position)


func _leap_pose(t: float) -> Dictionary:
	## A hare leaves the ground with both hind legs, doubles up in the air, and comes down on its forelegs.
	var push: float = 1.0 - smoothstep(0.22, 0.45, t)
	var reach: float = smoothstep(0.50, 0.82, t)
	return {
		"tip": lerpf(0.42, -0.42, smoothstep(0.05, 0.9, t)), "head": 0.05, "lungs": 0.5 + 0.6 * push,
		"ears": 1.0 - 0.35 * reach, "stretch": push - 0.55 * (1.0 - push) * (1.0 - reach) + 0.45 * reach,
		"hinds": 0.0 if t < 0.07 else 1.0, "kick": push * 1.05 - 0.75 * (1.0 - push) * (1.0 - reach) + 0.25 * reach,
		"fores": 1.0 if t < 0.93 else 0.0, "arms": -0.4 * push + reach,
	}
