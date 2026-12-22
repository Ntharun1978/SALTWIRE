class_name KilnFire
## Meshes for Glassmother's breath: the flame, the moving shadow under it and a gob of glass.


static func flame(ghost: float) -> MeshInstance3D:
	var k: MeshKit = MeshKit.new()
	k.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	k.lathe([Vector2(0.45, 0.0), Vector2(0.85, 0.12), Vector2(1.15, 0.35), Vector2(1.4, 0.65), Vector2(1.55, 1.0)], 16, [Color.WHITE])
	k.pop()
	var m: ShaderMaterial = Art.own("flame")
	m.set_shader_parameter("ghost", ghost)
	var n: MeshInstance3D = k.node(m, false)
	n.top_level = true
	n.visible = false
	n.sorting_offset = 3.0
	return n


static func shadow() -> MeshInstance3D:
	## The moving shadow under the real neck. The image has none.
	var k: MeshKit = MeshKit.new()
	k.sheet(Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(1.7, 0, -1), Vector3(-1.7, 0, -1), Color.WHITE)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(Art.c("basalt"), 0.62)
	var n: MeshInstance3D = k.node(m, false)
	n.top_level = true
	n.visible = false
	n.sorting_offset = 1.0
	return n


static func gob() -> MeshInstance3D:
	var k: MeshKit = MeshKit.new()
	k.ball(Vector3.ZERO, Vector3(0.42, 0.42, 0.42), Art.mat("molten", Art.GLOW), 10, 7)
	k.ball(Vector3(0, 0.1, 0), Vector3(0.3, 0.45, 0.3), Art.mat("molten_core", Art.GLOW), 8, 5)
	var n: MeshInstance3D = k.node(Art.own("glaze"))
	n.top_level = true
	n.visible = false
	return n
