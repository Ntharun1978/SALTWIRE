class_name YardVents
## The two steam vents of the sand yard, their rings, the cold wall and the drifting steam.


static func build(t: CinderTwins) -> void:
	t._wall = ThreadRing.make("COLD_WALL", "signal", ["MB_VENT_1", "MB_VENT_2"], "drum")
	t.region.add_child(t._wall)
	t._wall.global_position = t.region.pt("COLD_WALL")
	for id: String in ["MB_VENT_1", "MB_VENT_2"]:
		var r: ThreadRing = ThreadRing.make(id, "signal", ["COLD_WALL"], "drum")
		r.is_source = true
		r.enabled = func() -> bool: return t._venting >= 0.0
		t.region.add_child(r)
		r.global_position = t.region.pt(id)
		t._vents.append(r)
	for a: float in [0.4, 1.7, 2.9, 4.1, 5.4]:
		t._steam.append(_puff(t.region, Steam.make(9, 3.4, 0.35, 2.4), t.arena_centre + Vector3(cos(a), 0.05, sin(a)) * 7.0))
	for r: ThreadRing in t._vents:
		t._steam.append(_puff(t.region, Steam.make(12, 1.3, 2.6, 0.9), r.global_position + Vector3.UP * 0.4))
	t.frost = FrostWall.new()
	t.region.add_child(t.frost)
	t.frost.global_position = t.region.pt("COLD_WALL") + Vector3(0, 0, -0.42)


static func _puff(region: Node3D, s: CPUParticles3D, at: Vector3) -> CPUParticles3D:
	region.add_child(s)
	s.global_position = at
	return s


static func fog(t: CinderTwins, on: bool) -> void:
	for s: CPUParticles3D in t._steam:
		s.emitting = on
