class_name DeepRooms
extends Node3D
## The rooms people live in on Lantern Deep: three kitchens under glass, and the wall of switches.

var region: RegionDeep
var kitchens: Array[Dictionary] = []
var _peep: MeshInstance3D


func build() -> void:
	_kitchens()
	_switch_wall()


func _process(delta: float) -> void:
	for d: Dictionary in kitchens:
		d["on"] = move_toward(d["on"], d["want"], delta * 1.8)
		d["lamp"].light_energy = 2.6 * d["on"]
		d["glass"].set_shader_parameter("power", 0.1 + 0.95 * d["on"])


# Rooms under glass

func _kitchens() -> void:
	var spots: Array[Vector3] = region.kitchens()
	for i: int in 3:
		var root: Node3D = Node3D.new()
		add_child(root)
		root.global_position = spots[i] - Vector3.UP * 2.3
		root.rotation.y = i * 0.9 + 0.4
		var k: MeshKit = MeshKit.new(i)
		DeepProps.kitchen(k, i)
		root.add_child(k.node(null, false))
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.position = Vector3(0, 1.8, 0)
		lamp.light_color = Art.c("lampwarm")
		lamp.omni_range = 4.4
		lamp.light_energy = 2.6
		root.add_child(lamp)
		var bulb: MeshKit = MeshKit.new()
		bulb.ball(Vector3(0.2, 1.75, 0.2), Vector3.ONE * 0.13, Art.c("lampglow"), 8, 5)
		var glass: ShaderMaterial = Art.own("lampglass")
		root.add_child(bulb.node(glass, false))
		var top: MeshInstance3D = CaveKit.pool(2.75, Art.c("slate"), 0.12)
		root.add_child(top)
		top.position.y = 2.3
		var edge: MeshKit = MeshKit.new(60 + i)
		edge.jitter = 0.12
		for j: int in 16:
			var a: float = TAU * j / 16.0
			edge.push(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 3.05, 2.38, sin(a) * 3.05)))
			edge.box(Vector3.ZERO, Vector3(0.95, 0.5 + 0.12 * (j % 3), 1.18), Art.c("nacre").darkened(0.1 + 0.08 * (j % 2)))
			edge.pop()
		root.add_child(edge.node())
		CaveKit.limit(root, 60.0)
		kitchens.append({"lamp": lamp, "glass": glass, "on": 1.0, "want": 1.0})


func look_in(at: Vector3, on: bool) -> void:
	## The thin beam that falls through the roof of the palm hall.
	if _peep == null:
		_peep = CaveKit.shaft(Vector3.ZERO, Vector3.DOWN * 12.0, 0.4, 1.7, Art.c("coldbeam"), 0.6)
		_peep.material_override.set_shader_parameter("fall", 0.25)
		add_child(_peep)
	_peep.visible = on
	var top: Vector3 = region.enu(-49, 43, 24)
	CaveKit.aim(_peep, to_local(top), to_local(at))
	_peep.scale = Vector3(1, top.distance_to(at) / 12.0, 1)


func set_kitchen(i: int, on: bool) -> void:
	kitchens[i]["want"] = 1.0 if on else 0.0


# The wall of switches

func _switch_wall() -> void:
	var k: MeshKit = MeshKit.new()
	k.jitter = 0.0
	DeepProps.switch(k)
	var mesh: Mesh = k.commit()
	var rows: int = 11
	var per: int = 62
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = rows * per
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	for i: int in rows * per:
		var col: int = i % per
		var row: int = int(i / float(per))
		var e: float = -36.4 + col * 0.44
		var tilt: Basis = Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05))
		mm.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * rng.randf_range(0.8, 0.98)), Geo.to_world(e, -36.56, 3.8 + row * 0.72 + 0.04 * sin(e * 1.3))))
		mm.set_instance_color(i, Color(Art.c("brass").lightened(0.15 + rng.randf() * 0.4).lerp(Art.c("coral"), 0.2 * rng.randf()), Art.BRASS))
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 55.0
	add_child(n)
	n.global_position = Data.origin(region.area)
	var w: MeshKit = MeshKit.new(13)
	for i: int in 12:
		var e: float = -36.6 + i * 2.44
		w.box(Geo.to_world(e, -36.48, 7.2), Vector3(0.12, 8.2, 0.16), Art.c("brass_dark"))
	for y: float in [3.25, 11.3]:
		w.box(Geo.to_world(-23, -36.46, y), Vector3(28.4, 0.22, 0.24), Art.c("brass"))
	# The counter, under its crust of salt.
	var c: Vector3 = Geo.to_world(-21, -36.1, 9.6)
	w.box(c, Vector3(3.4, 1.1, 0.5), Art.c("brass_dark"))
	w.box(c + Vector3(0, 0, -0.27), Vector3(2.9, 0.7, 0.08), Art.c("ink"))
	for i: int in 26:
		w.ball(c + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-0.5, 0.45), -0.02 + 0.28), Vector3(rng.randf_range(0.16, 0.42), rng.randf_range(0.12, 0.3), 0.14), Art.c("pearl").darkened(rng.randf() * 0.12), 6, 4, false)
	# The register under the last switch.
	var r: Vector3 = Geo.to_world(-10.6, -35.6, 3.0)
	w.box(r + Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 0.8), Art.c("reef_light"))
	w.push(Transform3D(Basis(Vector3.RIGHT, -0.25), r + Vector3(0, 1.0, 0)))
	w.box(Vector3.ZERO, Vector3(0.72, 0.16, 0.54), Art.c("plum").darkened(0.2))
	w.box(Vector3(0, 0, 0.02), Vector3(0.68, 0.1, 0.54), Art.c("paper"))
	for i: int in 9:
		w.ball(Vector3(-0.34 + 0.085 * i, 0.05, 0.27), Vector3(0.08, 0.07, 0.05), Art.c("pearl"), 5, 3, false)
	w.pop()
	var desk: MeshInstance3D = w.node()
	add_child(desk)
	desk.global_position = Data.origin(region.area)
