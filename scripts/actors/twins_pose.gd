class_name TwinsPose
extends RefCounted
## How both hares hold themselves. The image copies the real one exactly, which is what makes it an image.

var b: CinderTwins


func _init(boss: CinderTwins) -> void:
	b = boss


func run(delta: float) -> void:
	if not b.visible:
		b.image.tick(delta, false)
		return
	b.yaw = lerp_angle(b.yaw, b._turn[0], 1.0 - exp(-9.0 * delta))
	b.rotation.y = b.yaw
	b.image.rotation.y = lerp_angle(b.image.rotation.y, b._turn[1], 1.0 - exp(-9.0 * delta))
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
		var t: float = minf(b._flight, 1.0)
		want.merge({"stretch": sin(minf(t * 1.25, 1.0) * PI), "stand": 0.0, "stamp": 0.0, "crouch": 0.0, "tip": lerpf(0.45, -0.40, t), "ears": 1.0}, true)
		rate = 18.0
	b.model.drive(want, delta, rate, b.is_exposed())
	b.image.model.drive(want, delta, rate, b.is_exposed() and b.half == 1)
	var seen: bool = b.is_exposed() and b.half == 2
	b.model.frost(1.0 if seen else 0.0)
	if seen:
		b.frost.draw_hare(b.global_position)
