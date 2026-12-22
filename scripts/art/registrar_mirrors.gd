class_name RegistrarMirrors
extends Node3D
## What is left of the smile: three standing mirrors on the brass ring, each holding a small Iri.

var _glass: Array[MeshInstance3D] = []
var _arms: Array[Node3D] = []
var _time: float = 0.0
var _grow: float = 0.0
var _on: bool = false


func _ready() -> void:
	for i: int in 3:
		var arm: Node3D = Node3D.new()
		add_child(arm)
		var f: MeshKit = MeshKit.new(80 + i)
		CopyArt.mirror_frame(f)
		# A folded figure stands inside every glass, so the ring reads as three reflections.
		f.push(Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(0.95, 0.95, 0.12)), Vector3(0, -1.05, 0.05)))
		CopyArt.double_body(f)
		f.pop()
		arm.add_child(f.node(null, false))
		var g: MeshKit = MeshKit.new(90 + i)
		CopyArt.mirror(g)
		var glass: MeshInstance3D = g.node(Art.own("hall_mirror"), false)
		arm.add_child(glass)
		_glass.append(glass)
		_arms.append(arm)
	visible = false


func show_glass(on: bool) -> void:
	_on = on
	if on:
		visible = true
		for i: int in 3:
			crack(i, 0.0)


func crack(i: int, v: float) -> void:
	## A broken copy leaves its mirror blind.
	_glass[i].mesh.surface_get_material(0).set_shader_parameter("shine", 0.0)
	_arms[i].set_meta("tilt", v)


func pose(delta: float, _chosen: int) -> void:
	_time += delta
	_grow = move_toward(_grow, 1.0 if _on else 0.0, delta * 1.1)
	visible = _grow > 0.0
	for i: int in 3:
		var a: float = -1.05 + i * 1.05
		var tilt: float = float(_arms[i].get_meta("tilt", 0.0))
		var s: float = maxf(smoothstep(0.0, 1.0, _grow * 1.5 - i * 0.22), 0.01)
		_arms[i].position = Vector3(sin(a) * 3.1, 0.15 * sin(_time * 1.3 + i * 2.0) - tilt * 0.8, cos(a) * 1.5 - 0.6)
		_arms[i].rotation = Vector3(0.12 + tilt * 0.5, a * 0.55 + 0.12 * sin(_time * 0.8 + i), tilt * 0.35)
		_arms[i].scale = Vector3.ONE * s
