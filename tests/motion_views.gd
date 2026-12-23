extends "res://tests/figure_views.gd"
## Strips of moving moments, for judging motion: tools/shots.sh motion.jump motion.leap and so on.


func _strip(times: Array, yaw: float, act: Callable, wide: float = 0.86, fov: float = 24.0, high: float = 0.95) -> void:
	## The same action stopped at different times, each one played from the start.
	await _studio(Vector3(0, high + 0.05, -9.0), Vector3(0, high, 0), fov)
	for i: int in times.size():
		var m: Puppet = _iri(Vector3((times.size() - 1) * wide * 0.5 - i * wide, 0, 0), yaw, "shuttle", 0.6)
		m.set_meta("vy", 0.0)
		var t: float = 0.0
		while t < float(times[i]):
			act.call(m, t)
			m.run(1.0 / 60.0)
			t += 1.0 / 60.0
		var by: Vector3 = Geo.flat(m.global_position - m.model.global_position)
		m.model.global_position += by


func _hop(m: Puppet, t: float, speed: float, from: float) -> void:
	## A jump at `from` seconds with the game's own numbers.
	var dir: Vector3 = Vector3(0, 0, -1).rotated(Vector3.UP, m.model.rotation.y) * speed
	var vy: float = m.get_meta("vy")
	var frame: float = 1.0 / 60.0
	if absf(t - from) < frame * 0.5:
		vy = 6.67
		m.floor_on = false
		m.to(Player.State.AIR)
		m.velocity = Vector3(dir.x, vy, dir.z)
		m.model.cue("jump")
	elif not m.floor_on:
		vy -= 18.5 * (1.35 if vy < 0.0 else 1.0) * frame
		if m.model.global_position.y + vy * frame <= 0.0:
			m.velocity = Vector3(dir.x, vy, dir.z)
			m.model.anim._fall = vy
			m.model.global_position.y = 0.0
			vy = 0.0
			m.floor_on = true
			m.to(Player.State.GROUND)
			m.model.cue("land")
	m.set_meta("vy", vy)
	m.velocity = Vector3(dir.x, vy, dir.z)


func jump() -> void:
	await _strip([0.0, 0.03, 0.06, 0.09, 0.13, 0.18, 0.36, 0.5, 0.66, 0.74, 0.8, 1.0], 65, func(m: Puppet, t: float) -> void: _hop(m, t, 0.0, 0.0), 0.72, 28, 1.35)


func leap() -> void:
	await _strip([0.98, 1.03, 1.06, 1.09, 1.13, 1.18, 1.36, 1.5, 1.66, 1.74, 1.8, 1.9], 90, func(m: Puppet, t: float) -> void: _hop(m, t, 5.5, 1.0), 0.86, 30, 1.35)


func _pace(m: Puppet, want: float, rate: float) -> void:
	var dir: Vector3 = Vector3(0, 0, -1).rotated(Vector3.UP, m.model.rotation.y)
	m.velocity = m.velocity.move_toward(dir * want, rate / 60.0)


func start() -> void:
	await _strip([0.0, 0.05, 0.1, 0.16, 0.22, 0.3, 0.38, 0.46, 0.55], 90, func(m: Puppet, _t: float) -> void: _pace(m, 5.5, 22.0))


func stop() -> void:
	await _strip([0.98, 1.05, 1.1, 1.16, 1.22, 1.3, 1.4, 1.55, 1.8], 90, func(m: Puppet, t: float) -> void: _pace(m, 5.5 if t < 1.0 else 0.0, 24.0))


func turn_run() -> void:
	## Runs and turns half round, seen from the front.
	await _strip([0.98, 1.04, 1.08, 1.12, 1.18, 1.24, 1.32, 1.42, 1.6], 0, func(m: Puppet, t: float) -> void:
		if t > 1.0:
			m.model.rotation.y = move_toward(m.model.rotation.y, PI * 0.5, 9.0 / 60.0)
		_pace(m, 5.5, 26.0))


func idle() -> void:
	await _strip([0.1, 1.5, 3.0, 5.0, 7.0, 9.0, 11.0, 13.0], 20, func(_m: Puppet, _t: float) -> void: pass)


func walk_front() -> void:
	await _cycle(1.8, 8)


func run_front() -> void:
	await _cycle(5.5, 8)


func jog() -> void:
	await _cycle(3.4, 90)
