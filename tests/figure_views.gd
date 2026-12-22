extends Node3D
## Studio set-ups for characters. Run with tools/shots.sh figure.front figure.run and so on.

var cam: Camera3D
var stage: Node3D


func _studio(eye: Vector3, look: Vector3, fov: float = 30.0) -> void:
	if stage != null:
		stage.queue_free()
		await get_tree().process_frame
	stage = Node3D.new()
	add_child(stage)
	var sky: Dictionary = Data.file("colours_r1")["sky"]
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-42), deg_to_rad(-150), 0)
	sun.light_color = Color(sky["sun"])
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	stage.add_child(sun)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#7FA9AC")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(sky["ambient"])
	env.ambient_light_energy = 0.62
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_mesh.mesh = plane
	var k: MeshKit = MeshKit.new()
	k.jitter = 0.02
	for x: int in range(-20, 20):
		for z: int in range(-8, 8):
			var c: Color = Art.c("stone").darkened(0.12 if (x + z) % 2 == 0 else 0.06)
			k.quad(Vector3(x, 0, z + 1), Vector3(x + 1, 0, z + 1), Vector3(x + 1, 0, z), Vector3(x, 0, z), c)
	stage.add_child(k.node())
	cam = Camera3D.new()
	cam.fov = fov
	cam.near = 0.05
	stage.add_child(cam)
	cam.look_at_from_position(eye, look)
	cam.make_current()


func _iri(at: Vector3 = Vector3.ZERO, yaw_deg: float = 0.0) -> IriModel:
	var m: IriModel = IriModel.new()
	stage.add_child(m)
	m.position = at
	m.rotation.y = deg_to_rad(yaw_deg)
	return m


func turn() -> void:
	## Front, three-quarter, side and back.
	await _studio(Vector3(0, 1.05, -6.6), Vector3(0, 0.88, 0), 18)
	var m: IriModel
	for i: int in 4:
		m = _iri(Vector3(1.35 - i * 0.9, 0, 0), [0, 38, 90, 180][i])
	print("iri triangles ", m.get_meta("triangles"))


func face() -> void:
	await _studio(Vector3(-0.0, 1.50, -1.9), Vector3(0, 1.48, 0), 18)
	_iri(Vector3(0.15, 0, 0), 0)
	_iri(Vector3(-0.2, 0, 0), -40)


func back() -> void:
	await _studio(Vector3(0.0, 1.35, 3.0), Vector3(0, 1.1, 0), 24)
	_iri(Vector3(-0.35, 0, 0), 0)
	_iri(Vector3(0.35, 0, 0), 40)
