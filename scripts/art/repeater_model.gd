class_name RepeaterModel
extends Node3D
## A swallow kite with a parrot's face, tied to a peg. While it repeats something it shows a second outline.

const HIGH: float = 2.7

var kite: Node3D
var ghost: Node3D
var _jaw: Node3D
var _tie: MeshInstance3D
var _t: float = 0.0
var _up: float = 1.0


func _ready() -> void:
	var peg: MeshKit = MeshKit.new(2)
	peg.cyl(Vector3(0, 0, 0), Vector3(0.08, 0.75, 0), 0.09, 0.07, Art.c("wood"), 6)
	peg.ring(Vector3(0.08, 0.66, 0), Vector3.UP, 0.16, 0.05, Art.c("brass"), 12, 5)
	peg.ball(Vector3(0, 0.06, 0), Vector3(0.42, 0.14, 0.42), Art.c("slate"), 8, 4)
	add_child(_own(peg))
	kite = Node3D.new()
	add_child(kite)
	var k: MeshKit = MeshKit.new(3)
	FoldKit.kite(k, 0.95, Art.c("fold_sky"), Art.c("fold_plum"), 2)
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.2, 0.28, 0.16), Vector3(0.12, 0.14, 0.08), Art.c("cream"), 8, 5)
		k.ball(Vector3(s * 0.2, 0.28, 0.24), Vector3(0.05, 0.07, 0.03), Art.c("ink"), 6, 4)
	k.push(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.12, 0.16)))
	k.box(Vector3(0, 0, 0.12), Vector3(0.2, 0.09, 0.3), Art.c("apricot"), null, 0.6)
	k.pop()
	for i: int in 4:
		k.sheet(Vector3(-0.11, -0.95 - i * 0.3, 0), Vector3(0.11, -0.95 - i * 0.3, 0), Vector3(0.0, -1.18 - i * 0.3, 0.05), Vector3(0.0, -1.18 - i * 0.3, -0.05), Art.c("cream") if i % 2 else Art.c("fold_plum"))
	kite.add_child(_own(k))
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, 0.04, 0.16)
	var j: MeshKit = MeshKit.new(4)
	j.box(Vector3(0, -0.02, 0.1), Vector3(0.16, 0.06, 0.22), Art.c("apricot").darkened(0.2))
	_jaw.add_child(_own(j))
	kite.add_child(_jaw)
	ghost = Node3D.new()
	add_child(ghost)
	var g: MeshKit = MeshKit.new(5)
	var out: Array[Vector2] = [Vector2(0, 0.7), Vector2(-1.1, 0.35), Vector2(-0.35, -0.1), Vector2(-0.4, -0.9), Vector2(0, -0.35), Vector2(0.4, -0.9), Vector2(0.35, -0.1), Vector2(1.1, 0.35)]
	for size: float in [1.22, 1.5]:
		for i: int in out.size():
			var a: Vector2 = out[i] * size
			var b: Vector2 = out[(i + 1) % out.size()] * size
			g.beam(Vector3(a.x, a.y, -0.06), Vector3(b.x, b.y, -0.06), 0.05, 0.05, Art.c("cream"))
	ghost.add_child(_own(g))
	ghost.visible = false
	_tie = MeshInstance3D.new()
	var line: MeshKit = MeshKit.new(6)
	line.cyl(Vector3(0, 0, 0), Vector3(0, 0, -1), 0.03, 0.03, Art.c("cream"), 5)
	_tie.mesh = line.commit()
	add_child(_tie)


func _own(k: MeshKit) -> MeshInstance3D:
	var n: MeshInstance3D = k.node()
	n.material_override = Art.own("solid")
	return n


func pose(state: String, time: float, tell: float, delta: float) -> void:
	_t += delta
	var down: bool = state == "EXPOSED"
	var free: bool = state == "RELEASED"
	_up = lerpf(_up, 0.0 if down else 1.0, 1.0 - exp(-(9.0 if down else 3.0) * delta))
	var taut: bool = state in ["TELL", "ACT"]
	var sway: Vector3 = Vector3(sin(_t * 1.3) * 0.5, sin(_t * 2.1) * 0.15, 0.4 + cos(_t * 1.1) * 0.2) * (0.15 if taut else 1.0)
	kite.position = Vector3(0, lerpf(0.55, HIGH, _up), 0.9) + sway * _up
	if free:
		kite.position += Vector3(0, time * time * 1.4, time * 1.5)
	kite.rotation = Vector3(lerpf(-1.45, -0.25, _up) + (0.25 if taut else 0.0), PI, sin(_t * 1.7) * 0.2 * _up + (sin(_t * 22.0) * 0.12 if down else 0.0))
	_jaw.rotation.x = 0.15 + (0.55 * absf(sin(time * 9.0)) if taut else 0.0)
	ghost.visible = taut
	ghost.transform = kite.transform
	if state == "TELL":
		ghost.scale = Vector3.ONE * lerpf(1.6, 1.0, time / tell)
	_tie.visible = not down and not free
	var from: Vector3 = Vector3(0.08, 0.68, 0)
	var to: Vector3 = kite.position - from
	_tie.transform = Transform3D(Basis.looking_at(to.normalized(), Vector3.RIGHT) * Basis.from_scale(Vector3(1.6 if taut else 1.0, 1.6 if taut else 1.0, to.length())), from)
