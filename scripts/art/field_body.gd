class_name FieldBody
extends Node3D
## What the bodies of creatures and bosses share: how they ride on their rules, and how their legs are drawn.

## The ground under the feet, and how the body moves, turns and is pushed, seen from the body itself.
var slope: Vector3 = Vector3.UP
var going: Vector3 = Vector3.ZERO
var push: Vector3 = Vector3.ZERO
var turning: float = 0.0
var legs: Legs


func ride(up: Vector3, glide: Spring.Glide, turn: float) -> void:
	var back: Basis = global_basis.orthonormalized().inverse()
	slope = up
	going = back * glide.speed
	push = (back * glide.push).limit_length(40.0)
	turning = turn


func foot_points() -> PackedVector3Array:
	return legs.world_feet(global_transform) if legs != null and legs.foot.size() > 0 and legs.foot[0].is_finite() else PackedVector3Array()


func _own(k: MeshKit) -> MeshInstance3D:
	var n: MeshInstance3D = k.node()
	n.material_override = Art.own("solid")
	return n


func _many(k: MeshKit, count: int, reach: float = 2.0, material: ShaderMaterial = null) -> MultiMesh:
	## The same piece several times in one draw call.
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = MultiMesh.new()
	n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	n.multimesh.mesh = k.commit()
	n.multimesh.instance_count = count
	n.material_override = material if material != null else Art.own("solid")
	n.custom_aabb = AABB(Vector3(-reach, -0.6, -reach), Vector3(reach * 2.0, reach + 1.2, reach * 2.0))
	add_child(n)
	return n.multimesh


func _step_legs(trunk: Transform3D, delta: float) -> void:
	legs.floor_normal = slope
	legs.step(global_transform, trunk, delta)


func _flat_foot(i: int, tilt: float = 0.0) -> Transform3D:
	## A foot that points where it was set down. While it swings, the toe hangs.
	var t: float = legs.air[i]
	var droop: float = (sin(PI * t) * (0.7 - t) * 1.2 if t >= 0.0 else 0.0) * (1.0 - legs.aloft[i])
	var turn: Basis = Basis(Vector3.UP, legs.heading[i] - global_rotation.y)
	return Transform3D(turn * Basis(Vector3.RIGHT, -droop + tilt), legs.foot[i])
