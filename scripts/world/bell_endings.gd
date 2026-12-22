class_name BellEndings
extends Node3D
## What each answer leaves on the water. Built ahead, hidden until the epilogue calls set_ending on the region.

var region: RegionBellwake
var _sets: Dictionary = {}


func _ready() -> void:
	for id: String in ["A", "B", "C"]:
		_sets[id] = Node3D.new()
		add_child(_sets[id])
	_private_ferry()
	_exchange_barge()
	_carriers()
	show_only("")


func show_only(id: String) -> void:
	for key: String in _sets:
		_sets[key].visible = key == id
		_sets[key].process_mode = Node.PROCESS_MODE_INHERIT if key == id else Node.PROCESS_MODE_DISABLED


func _lit() -> ShaderMaterial:
	## Lamps that burn whatever the town does.
	var m: ShaderMaterial = Art.own("bell_town")
	m.set_shader_parameter("mouth", Vector2(region.middle().x, region.middle().z))
	m.set_shader_parameter("wave", 3.0)
	return m


func _boat(parent: Node3D, k: MeshKit, at: Vector3, yaw: float, lamp: Vector3) -> Node3D:
	var n: Node3D = Node3D.new()
	n.add_child(k.node(_lit()))
	var h: MeshInstance3D = BellTown.halo(4.5)
	h.position = lamp
	h.material_override.set_shader_parameter("wave", 3.0)
	n.add_child(h)
	parent.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	return n


func _private_ferry() -> void:
	## A: a small ferry with drawn curtains waits off the pier.
	var k: MeshKit = MeshKit.new(51)
	BoatKit.launch(k)
	for s: float in [-1.0, 1.0]:
		k.sheet(Vector3(s * 1.5, 1.0, 0.0), Vector3(s * 1.5, 1.0, 3.6), Vector3(s * 1.1, 2.6, 3.6), Vector3(s * 1.1, 2.6, 0.0), Art.c("hull_lilac"))
	_boat(_sets["A"], k, region.enu(-10.5, -56, 0), 0.0, Vector3(0, 4.2, -1.7))


func _exchange_barge() -> void:
	## B: letters from people Iri helped hang on lines beside the northern buoy.
	var k: MeshKit = BoatKit.mesh(BellwakePlan.Kind.BARGE)
	for l: int in 2:
		var y: float = 3.7 - l * 0.75
		k.beam(Vector3(-1.6, y, -5.4), Vector3(1.6, y, 5.2), 0.03, 0.03, Art.c("bell_tar"))
		for i: int in 13:
			var t: float = (i + 0.5) / 13.0
			var p: Vector3 = Vector3(lerpf(-1.6, 1.6, t), y - 0.22, lerpf(-5.4, 5.2, t))
			k.at(p, 1.27)
			k.sheet(Vector3(-0.24, -0.17, 0), Vector3(0.24, -0.17, 0), Vector3(0.24, 0.17, 0), Vector3(-0.24, 0.17, 0), Art.c(["paper", "cream", "hull_mint", "hull_rose"][i % 4]))
			k.pop()
	for z: float in [-5.4, 5.2]:
		k.cyl(Vector3(signf(z) * 1.6, 0.4, z), Vector3(signf(z) * 1.6, 4.2, z), 0.07, 0.05, Color(Art.c("wood"), 0.9), 6)
	_boat(_sets["B"], k, region.pt("BUOY_WEST") + Vector3(9.5, 0, -5.0), 0.5, Vector3(0, 2.0, -2.4))


func _carriers() -> void:
	## C: four small boats with one coloured sail each, for four carriers. They light one after another.
	var marks: Array = HomeSeason.SAILS.values()
	for i: int in 4:
		var k: MeshKit = BoatKit.mesh(BellwakePlan.Kind.ROW)
		k.cyl(Vector3(0, 0.5, -0.4), Vector3(0, 4.6, -0.4), 0.06, 0.04, Color(Art.c("wood"), 0.9), 6)
		k.sheet(Vector3(0.05, 1.2, -0.3), Vector3(0.05, 1.2, 1.9), Vector3(0.05, 4.4, -0.3), Vector3(0.05, 4.4, -0.3), Art.c(marks[i][1]))
		k.ball(Vector3(0, 1.5, -1.9), Vector3(0.2, 0.24, 0.2), Color(Art.c("bell_window"), BoatKit.GLASS), 8, 5)
		var b: Node3D = _boat(_sets["C"], k, region.enu([-7.5, 7.5, -8.5, 8.5][i], -76 - i * 11, 0), 0.0, Vector3(0, 1.5, -1.9))
		b.name = "Carrier%d" % (i + 1)


func light_carriers(seconds_apart: float = 1.2) -> void:
	## "Four small boats light the harbour in sequence."
	for i: int in 4:
		var b: Node3D = _sets["C"].get_node("Carrier%d" % (i + 1))
		for m: MeshInstance3D in b.get_children():
			var t: Tween = create_tween()
			t.tween_property(m.material_override if m.material_override != null else m.mesh.surface_get_material(0), "shader_parameter/wave", 3.0, 1.0).from(0.0).set_delay(i * seconds_apart)
