class_name Steam
## Soft puffs for vents, hot glass and the kiln. One mesh and one material for all of them.

static var _puff: Mesh


static func make(amount: int, life: float, rise: float, big: float = 0.5) -> CPUParticles3D:
	var p: CPUParticles3D = CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = rise * 0.7
	p.initial_velocity_max = rise * 1.3
	p.gravity = Vector3(0.25, 0.3, 0.1)
	p.scale_amount_min = big * 0.6
	p.scale_amount_max = big * 1.3
	var grow: Curve = Curve.new()
	grow.add_point(Vector2(0, 0.2))
	grow.add_point(Vector2(0.4, 0.9))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	p.color_ramp = fade
	p.mesh = _mesh()
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _mesh() -> Mesh:
	if _puff == null:
		var q: QuadMesh = QuadMesh.new()
		q.size = Vector2(1.6, 1.6)
		q.material = Art.shader("steam")
		_puff = q
	return _puff
