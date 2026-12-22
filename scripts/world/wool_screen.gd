class_name WoolScreen
extends Node3D
## A thick wool curtain in a wooden frame. It muffles any horn that runs into it.
## Its face looks along local -Z.

const HALF: float = 2.3
const TALL: float = 2.7

## Swings freely until a thread ties it to the floor weight.
var free: bool = false
var tied: bool = false
var _hinge: Node3D
var _wool: MeshInstance3D
var _lean: float = 0.0
var _dent: float = 0.0
var _sway: float = 0.0


func _ready() -> void:
	_hinge = Node3D.new()
	add_child(_hinge)
	var k: MeshKit = MeshKit.new(14)
	for s: float in [-1.0, 1.0]:
		k.cyl(Vector3(s * (HALF + 0.12), 0, 0), Vector3(s * (HALF + 0.12), TALL + 0.3, 0), 0.11, 0.09, Art.c("fold_plum"), 7)
		k.ball(Vector3(s * (HALF + 0.12), TALL + 0.36, 0), Vector3.ONE * 0.15, Art.c("brass"), 8, 5)
		k.beam(Vector3(s * (HALF + 0.12), 0.1, -0.7), Vector3(s * (HALF + 0.12), 0.1, 0.7), 0.16, 0.16, Art.c("wood_dark"))
	k.cyl(Vector3(-HALF - 0.12, TALL + 0.1, 0), Vector3(HALF + 0.12, TALL + 0.1, 0), 0.07, 0.07, Art.c("wood"), 6)
	_hinge.add_child(k.node())
	_wool = _make_wool().node(Art.own("fold_cloth"))
	_wool.material_override = _wool.mesh.surface_get_material(0)
	_hinge.add_child(_wool)


func _make_wool() -> MeshKit:
	## Thick folds, with a stitched hem and a muffled-horn badge.
	var k: MeshKit = MeshKit.new(15)
	var n: int = 14
	for i: int in n:
		var x0: float = lerpf(-HALF, HALF, float(i) / n)
		var x1: float = lerpf(-HALF, HALF, float(i + 1) / n)
		var z0: float = 0.16 if i % 2 == 0 else -0.16
		var col: Color = Art.c("fold_wool") if i % 2 == 0 else Art.c("fold_wool").darkened(0.12)
		k.sheet(Vector3(x1, 0.12, -z0), Vector3(x0, 0.12, z0), Vector3(x0, 0.5, z0), Vector3(x1, 0.5, -z0), Art.c("fold_wool_dark"))
		k.sheet(Vector3(x1, 0.5, -z0), Vector3(x0, 0.5, z0), Vector3(x0, TALL + 0.06, z0), Vector3(x1, TALL + 0.06, -z0), col)
	k.ring(Vector3(0, 1.6, -0.24), Vector3.FORWARD, 0.62, 0.09, Art.c("fold_plum_deep"), 18, 5)
	k.push(Transform3D(Basis(Vector3.FORWARD, 0.78), Vector3(0, 1.6, -0.24)))
	k.box(Vector3.ZERO, Vector3(1.24, 0.14, 0.1), Art.c("fold_plum_deep"))
	k.pop()
	return k


func ready_to_muffle() -> bool:
	return is_visible_in_tree() and (not free or tied)


func face() -> Vector3:
	return -global_basis.z


func meets(from: Vector3, dir: Vector3) -> float:
	## Distance along a run at which it enters the wool, or -1.
	var into: float = -dir.dot(face())
	if into < 0.45:
		return -1.0
	var gap: float = Geo.flat(from - global_position).dot(face())
	var along: float = gap / into
	if along <= 0.0:
		return -1.0
	var hit: Vector3 = Geo.flat(from + dir * along - global_position)
	return along if absf(hit.dot(global_basis.x)) < HALF + 0.35 else -1.0


func take_blow(hard: bool) -> void:
	_dent = 1.0
	_sway = 1.0 if not hard else 0.25


func set_free(on: bool) -> void:
	free = on
	tied = false


func _process(delta: float) -> void:
	_dent = move_toward(_dent, 0.0, delta * 1.4)
	_sway = move_toward(_sway, 0.0, delta * 0.5)
	var t: float = Time.get_ticks_msec() / 1000.0
	var want: float = 0.34 + 0.12 * sin(t * 1.7) if free and not tied else 0.0
	_lean = lerpf(_lean, want, 1.0 - exp(-4.0 * delta))
	_hinge.rotation.x = _lean + sin(t * 6.0) * 0.7 * _sway
	_wool.scale = Vector3(1.0, 1.0, 1.0 + 1.4 * _dent)
	_wool.position.z = 0.35 * _dent


func flash(v: float) -> void:
	(_wool.material_override as ShaderMaterial).set_shader_parameter("flash", v)
