class_name BellLaunch
extends Node3D
## The supply launch. It follows the first invitation Bellwake ever sent, and brings medicine and lamp oil.

const START: Vector3 = Vector3(30, -290, 0)
const BERTH: Vector3 = Vector3(9.3, -41, 0)
const WAY: Array[Vector3] = [Vector3(8, -165, 0), Vector3(5, -90, 0), Vector3(8.6, -60, 0), BERTH]

var region: RegionBellwake
var moored: bool = false
var _way: Array[Vector3] = []
var _bob: float = 0.0
var _crates: Node3D
var _hull: Node3D


func _ready() -> void:
	_hull = Node3D.new()
	add_child(_hull)
	var k: MeshKit = MeshKit.new(17)
	BoatKit.launch(k)
	_hull.add_child(k.node(region.glow.own("bell_town")))
	_crates = Node3D.new()
	_hull.add_child(_crates)
	var c: MeshKit = MeshKit.new(18)
	for i: int in 7:
		crate(c, Vector3(-0.8 + (i % 3) * 0.8, 1.05 + (0.62 if i > 5 else 0.0), 1.0 + (i / 3) * 0.95 if i < 6 else 1.4), 0.1 * (i % 3 - 1))
	_crates.add_child(c.node())
	visible = false


static func crate(k: MeshKit, at: Vector3, yaw: float) -> void:
	## Pale wood with a lilac drop, so medicine reads at a glance.
	k.at(at, yaw)
	k.box(Vector3.ZERO, Vector3(0.72, 0.6, 0.72), Color(Art.c("wood_light"), 0.9))
	for y: float in [-0.24, 0.24]:
		k.box(Vector3(0, y, 0), Vector3(0.77, 0.08, 0.77), Color(Art.c("wood"), 0.9))
	for turn: int in 4:
		k.push(Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3(0, 0, 0.37)))
		k.box(Vector3.ZERO, Vector3(0.3, 0.3, 0.02), Art.c("cream"))
		k.box(Vector3.ZERO, Vector3(0.2, 0.07, 0.04), Art.c("teal"))
		k.box(Vector3.ZERO, Vector3(0.07, 0.2, 0.04), Art.c("teal"))
		k.pop()
	k.pop()


func moor() -> void:
	visible = true
	moored = true
	_way.clear()
	_place(BERTH, 0.0)


func sail() -> void:
	visible = true
	moored = false
	_way = WAY.duplicate()
	_place(START, 0.0)


func has_crates() -> bool:
	return moored and QuestBook.is_open("Q_41")


func _place(at: Vector3, face: float) -> void:
	global_position = region.enu(at.x, at.y, 0)
	rotation.y = face


func _process(delta: float) -> void:
	_bob += delta
	_hull.position.y = sin(_bob * 1.1) * 0.07
	_hull.rotation.z = sin(_bob * 0.8) * 0.02
	if _way.is_empty():
		return
	var to: Vector3 = Geo.flat(region.enu(_way[0].x, _way[0].y, 0) - global_position)
	if to.length() < 1.2:
		_way.remove_at(0)
		moored = _way.is_empty()
		return
	var slow: float = 1.0 if _way.size() > 1 else clampf(to.length() / 14.0, 0.18, 0.6)
	global_position += to.normalized() * minf(float(region.spec["launch_mps"]) * slow * delta, to.length())
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-1.4 * delta))


func clear_crates() -> void:
	_crates.visible = false
