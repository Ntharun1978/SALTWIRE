class_name RainrootSide
extends Node
## The two side stories and three discoveries of Rainroot. Both stories work before or after the guardian.

var world: Node
var region: RegionRainroot
var jaya: Npc
var gardener: Npc
var _boards: Dictionary = {}
var _flowers: Node3D
var _rope: LinkStrip
var _pollen: CPUParticles3D


func at(id: String) -> Vector3:
	return Data.point("rainroot", id)


func _ready() -> void:
	jaya = Npc.make("Jaya", at("JAYA"), deg_to_rad(40), "work")
	region.add_child(jaya)
	jaya.on_talk(_talk_jaya, func() -> bool: return QuestBook.is_open("S_A1") and (not Dialogue.heard("SA1_START") or _has_boards()))
	for id: String in ["BOARD_LOW", "BOARD_HIGH"]:
		_boards[id] = _board(id)
	gardener = Npc.make("Gardener", at("GARDENER"), deg_to_rad(110), "work")
	region.add_child(gardener)
	gardener.on_talk(func() -> void: Dialogue.request("SA2_START"), func() -> bool: return QuestBook.is_open("S_A2") and not Dialogue.heard("SA2_START"))
	_make_garden()
	for id: String in ["DISC_CROWN_NEST", "DISC_FERRY_PUNCH", "DISC_GOURD_RAIN"]:
		_discovery(id)
	Events.thread_linked.connect(_on_linked)
	Events.scene_finished.connect(_on_scene)
	_refresh()


func _has_boards() -> bool:
	return QuestBook.puzzle("board_low", false) and QuestBook.puzzle("board_high", false)


func _board(id: String) -> Node3D:
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(4)
	for x: float in [-0.5, 0.5]:
		k.cyl(Vector3(x, 0, 0), Vector3(x, 1.5, 0), 0.06, 0.05, Art.c("wood_dark"), 6)
	k.box(Vector3(0, 1.2, 0.05), Vector3(1.5, 0.45, 0.07), Art.c("wood_light") if id == "BOARD_HIGH" else Art.c("stone_dark"))
	for i: int in (4 if id == "BOARD_LOW" else 7):
		k.box(Vector3(-0.5 + i * 0.16, 1.2, 0.1), Vector3(0.05, 0.24, 0.02), Art.c("ink"))
	n.add_child(k.node())
	region.add_child(n)
	n.global_position = region.on_ground(Data.file("layout_r1")["rainroot"][id][0], Data.file("layout_r1")["rainroot"][id][1])
	n.rotation.y = 0.7
	var key: String = id.to_lower()
	n.add_child(Interactable.make("step_take", 2.2, func() -> void:
		QuestBook.set_puzzle(key, true)
		Events.toast.emit(Data.text(key))
		if _has_boards():
			Dialogue.request("SA1_BOARDS")
		_refresh(), func() -> bool: return QuestBook.is_open("S_A1") and Dialogue.heard("SA1_START") and not QuestBook.puzzle(key, false)))
	return n


func _talk_jaya() -> void:
	Dialogue.request("SA1_END" if _has_boards() else "SA1_START")


func _on_scene(id: String) -> void:
	match id:
		"SA1_END":
			QuestBook.complete("S_A1")
			_refresh()
		"SA2_END":
			QuestBook.complete("S_A2")
			_refresh()


func _refresh() -> void:
	for id: String in _boards:
		_boards[id].visible = not QuestBook.puzzle(id.to_lower(), false)
	var open_flowers: bool = QuestBook.puzzle("rope_tied", false)
	_rope.visible = open_flowers
	for n: Node in _flowers.get_children():
		n.scale = Vector3.ONE * (1.0 if open_flowers else 0.35)


# The impatient garden

func _make_garden() -> void:
	_flowers = Node3D.new()
	region.add_child(_flowers)
	for i: int in 26:
		var near: Vector3 = at("PLANTER_RING_1") if i % 2 else at("PLANTER_RING_2")
		var a: float = i * 2.399
		var r: float = 0.9 + 0.09 * i
		var k: MeshKit = MeshKit.new(i)
		k.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.05, 0.4, 0), Vector3(0.12, 0.8, 0.04)]), [0.03, 0.02], 4, [Art.c("leaf")])
		for j: int in 6:
			var b: float = TAU * j / 6.0
			var d: Vector3 = Vector3(cos(b), 0.35, sin(b))
			k.sheet(Vector3(0.12, 0.8, 0.04), Vector3(0.12, 0.8, 0.04) + d.rotated(Vector3.UP, 0.4) * 0.17, Vector3(0.12, 0.8, 0.04) + d * 0.3, Vector3(0.12, 0.8, 0.04) + d.rotated(Vector3.UP, -0.4) * 0.17, Art.c("lilac") if i % 3 else Art.c("cream"))
		var n: Node3D = k.node(null, false)
		_flowers.add_child(n)
		n.global_position = near + Vector3(cos(a) * r, 0, sin(a) * r)
		n.global_position.y = world.ground_height(n.global_position)
	_rope = LinkStrip.new(0.14)
	region.add_child(_rope)
	_rope.lay(LinkStrip.arc(at("PLANTER_RING_1") + Vector3.UP * 1.1, at("PLANTER_RING_2") + Vector3.UP * 1.1, 0.06, 16), false)
	_rope.set_reveal(1.0)
	# Pollen drifts from the gardener towards the first planter.
	_pollen = CPUParticles3D.new()
	_pollen.amount = 90
	_pollen.lifetime = 5.0
	_pollen.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_pollen.emission_sphere_radius = 1.2
	_pollen.direction = Geo.flat(at("PLANTER_RING_1") - at("GARDENER")).normalized()
	_pollen.initial_velocity_min = 1.6
	_pollen.initial_velocity_max = 2.4
	_pollen.gravity = Vector3(0, 0.03, 0)
	_pollen.spread = 9.0
	var s: SphereMesh = SphereMesh.new()
	s.radius = 0.018
	s.height = 0.036
	s.radial_segments = 8
	s.rings = 4
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Art.c("cream")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.material = m
	_pollen.mesh = s
	region.add_child(_pollen)
	_pollen.global_position = at("GARDENER") + Vector3.UP * 1.1


func _on_linked(from: String, _to: String, kind: String) -> void:
	if kind != "rope" or not from.begins_with("PLANTER") or QuestBook.puzzle("rope_tied", false):
		return
	QuestBook.set_puzzle("rope_tied", true)
	Audio.play("bridge_cross", at("PLANTER_RING_1"))
	_refresh()
	Dialogue.request("SA2_START")
	Dialogue.request("SA2_END")


# Discoveries

func _discovery(id: String) -> void:
	var n: Node3D = Node3D.new()
	DiscoveryArt.build(n, id)
	region.add_child(n)
	n.global_position = at(id)
	if id != "DISC_CROWN_NEST":
		n.global_position.y = world.ground_height(at(id))
	n.add_child(Interactable.make("step_listen" if id == "DISC_GOURD_RAIN" else "step_look", 2.2, func() -> void:
		QuestBook.add_discovery(id)
		Audio.play("motif_1", n.global_position)
		Events.toast.emit(Data.text(id)), func() -> bool: return not QuestBook.has_discovery(id)))


func goal(id: String) -> Variant:
	match id:
		"S_A1":
			if not Dialogue.heard("SA1_START") or _has_boards():
				return at("JAYA")
			return at("BOARD_LOW") if not QuestBook.puzzle("board_low", false) else at("BOARD_HIGH")
		"S_A2": return at("PLANTER_RING_1") if Dialogue.heard("SA2_START") else at("GARDENER")
	return null


func goal_line(id: String) -> String:
	match id:
		"S_A1": return Data.text("sa1_goal_2") if _has_boards() else ""
		"S_A2": return Data.text("sa2_goal_1") if Dialogue.heard("SA2_START") else ""
	return ""
