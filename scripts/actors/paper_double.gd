class_name PaperDouble
extends Node3D
## A copy of Iri that walks from the launch ring to one balcony. Only the true one leaves prints behind.

const PRINTS: int = 26

var truth: bool = false
var _from: Vector3
var _to: Vector3
var _legs: Array[Node3D] = []
var _figure: Node3D
var _prints: MultiMeshInstance3D
var _stride: float = 0.0


func _ready() -> void:
	_figure = Node3D.new()
	add_child(_figure)
	var k: MeshKit = MeshKit.new(6)
	CopyArt.double_body(k)
	_figure.add_child(k.node())
	for s: float in [-1.0, 1.0]:
		var l: MeshKit = MeshKit.new(7)
		CopyArt.double_leg(l)
		var n: MeshInstance3D = l.node(null, false)
		n.position = Vector3(s * 0.12, 0.66, 0)
		_figure.add_child(n)
		_legs.append(n)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = CopyArt.footprint()
	mm.instance_count = PRINTS
	mm.visible_instance_count = 0
	_prints = MultiMeshInstance3D.new()
	_prints.multimesh = mm
	_prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prints.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 3, 40))
	add_child(_prints)


func send(from: Vector3, to: Vector3, is_true: bool) -> void:
	## Both points are in the hall's space, as this node sits at its origin.
	_from = from
	_to = to
	truth = is_true
	visible = true
	var flat: Vector3 = Geo.flat(to - from)
	var side: Vector3 = Vector3(-flat.z, 0, flat.x).normalized() * 0.17
	var turn: Basis = Basis(Vector3.UP, atan2(-flat.x, -flat.z))
	for i: int in PRINTS:
		var at: Vector3 = Geo.flat(from).lerp(Geo.flat(to), (i + 1.5) / (PRINTS + 1.0) * 0.96)
		_prints.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * 1.25), at + side * (1.0 if i % 2 == 0 else -1.0) + Vector3.UP * 0.035))
	walk(0.0, 0.0)


func walk(v: float, delta: float) -> void:
	## 0 at the launch, 1 on the balcony. They climb the last stretch as if there were a stair.
	var going: bool = v < 1.0
	_stride += delta * (9.0 if going else 0.0)
	var at: Vector3 = Geo.flat(_from).lerp(Geo.flat(_to), v)
	at.y = _to.y * smoothstep(0.62, 1.0, v)
	_figure.position = at + Vector3.UP * absf(sin(_stride)) * 0.06
	var to: Vector3 = _to - _from
	_figure.rotation.y = atan2(-to.x, -to.z) if going else atan2(to.x, to.z)
	for i: int in 2:
		_legs[i].rotation.x = sin(_stride + PI * i) * (0.7 if going else 0.0)
	_prints.multimesh.visible_instance_count = int(v * PRINTS) if truth else 0


func fold(v: float) -> void:
	## Collapses into a flat sheet.
	_figure.scale = Vector3(1.0 + v * 0.5, maxf(1.0 - v, 0.01), 1.0 + v * 0.5)
