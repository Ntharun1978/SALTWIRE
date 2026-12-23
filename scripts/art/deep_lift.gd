class_name DeepLift
## The glass lift: a brass birdcage with a floor worn by one pair of feet.


static func build(on: Node3D) -> void:
	var k: MeshKit = MeshKit.new(5)
	k.cyl(Vector3(0, -0.24, 0), Vector3(0, 0.0, 0), 1.9, 1.9, Art.c("brass_dark"), 16)
	k.cyl(Vector3(0, 0.0, 0), Vector3(0, 0.02, 0), 1.7, 1.7, Art.c("wood_light"), 16)
	for i: int in 10:
		var a: float = TAU * i / 10.0
		var d: Vector3 = Vector3(cos(a), 0, sin(a))
		if i in [1, 2, 6, 7]:
			continue
		k.tube(PackedVector3Array([d * 1.8, d * 1.85 + Vector3.UP * 2.4, d * 1.3 + Vector3.UP * 3.3, Vector3.UP * 3.8]), [0.05], 5, [Art.c("brass")])
	for y: float in [0.05, 2.4]:
		k.ring(Vector3(0, y, 0), Vector3.UP, 1.85, 0.07, Art.c("brass"), 22, 5)
	k.ball(Vector3(0, 3.9, 0), Vector3.ONE * 0.2, Art.c("brass"), 8, 5)
	k.ring(Vector3(0, 4.25, 0), Vector3.BACK, 0.2, 0.05, Art.c("brass_dark"), 12, 5)
	on.add_child(k.node())
	var glass: MeshInstance3D = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = 1.82
	c.bottom_radius = 1.78
	c.height = 2.3
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 20
	c.rings = 1
	glass.mesh = c
	glass.position.y = 1.2
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: ShaderMaterial = Art.own("tide_pool")
	mat.set_shader_parameter("tint", Art.c("coldbeam"))
	mat.set_shader_parameter("body", 0.1)
	glass.material_override = mat
	on.add_child(glass)
