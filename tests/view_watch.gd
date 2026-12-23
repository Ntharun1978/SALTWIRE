class_name ViewWatch
extends Node
## Looks from the camera to Iri during a run and notes when a scenery mesh stands between them.
## Physics cannot tell: the camera already avoids everything that has a collision shape.

const EVERY: int = 6
## Long enough to be a nuisance. A post that slips past is not.
const TOO_LONG: float = 0.6

var found: Dictionary = {}
var _meshes: Array[MeshInstance3D] = []
var _solid: Dictionary = {}
var _clear: Dictionary = {}
var _since: int = 0
var _hidden: int = 0


func _physics_process(_delta: float) -> void:
	_since += 1
	if _since % EVERY != 0:
		return
	if App.world == null or App.world.player == null or not App.stack.is_empty() or Dialogue.is_blocking() or Travel.moving or not App.world.player.camera.shot.is_empty() or App.world.player.camera._shot_blend > 0.0:
		_hidden = 0
		return
	if _since % 120 == 0 or _meshes.is_empty():
		_gather()
	var p: Player = App.world.player
	var eye: Vector3 = p.camera.cam.global_position
	var head: MeshInstance3D = _between(eye, p.global_position + Vector3.UP * 1.45)
	var hips: MeshInstance3D = _between(eye, p.global_position + Vector3.UP * 0.8) if head != null else null
	_hidden = _hidden + 1 if hips != null else 0
	if _hidden * EVERY / 60.0 >= TOO_LONG:
		var key: String = "%s at %s" % [_name(head), Geo.from_world(head.global_transform * head.get_aabb().get_center()).snapped(Vector3.ONE)]
		if not found.has(key):
			found[key] = {"s": 0.0, "iri": Geo.from_world(p.global_position).snapped(Vector3.ONE * 0.1), "eye": Geo.from_world(eye).snapped(Vector3.ONE * 0.1), "boss": App.world.boss != null}
		found[key]["s"] += EVERY / 60.0


func _name(n: Node) -> String:
	var names: PackedStringArray = []
	while n != null and n != App.world:
		var s: Script = n.get_script()
		names.append(s.resource_path.get_file().get_basename() if s != null else n.name.validate_node_name().rstrip("0123456789"))
		n = n.get_parent()
	return "<".join(names)


func _gather() -> void:
	_meshes.clear()
	var stack: Array[Node] = [App.world]
	var eye: Vector3 = App.world.player.global_position
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == App.world.player or n == App.world.skiff or n is Boss or n is Creature:
			continue
		if n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() > 0 and not _see_through(n):
			var box: AABB = n.global_transform * n.get_aabb()
			if box.grow(45.0).has_point(eye):
				_meshes.append(n)
		stack.append_array(n.get_children())


func _see_through(n: MeshInstance3D) -> bool:
	var m: Material = n.material_override if n.material_override != null else n.get_active_material(0)
	if m is BaseMaterial3D:
		return m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	if m is ShaderMaterial and m.shader != null:
		if not _clear.has(m.shader):
			_clear[m.shader] = m.shader.code.contains("ALPHA =") or m.shader.code.contains("ALPHA=")
		return _clear[m.shader]
	return false


func _between(from: Vector3, to: Vector3) -> MeshInstance3D:
	for m: Variant in _meshes:
		if not is_instance_valid(m) or not m.is_visible_in_tree():
			continue
		var far: float = from.distance_to(m.global_transform * m.get_aabb().get_center())
		if far < m.visibility_range_begin or m.visibility_range_end > 0.0 and far > m.visibility_range_end:
			continue
		var back: Transform3D = m.global_transform.affine_inverse()
		var a: Vector3 = back * from
		var b: Vector3 = back * to
		if not m.get_aabb().intersects_segment(a, b):
			continue
		if not _solid.has(m.mesh):
			_solid[m.mesh] = m.mesh.generate_triangle_mesh()
		var t: TriangleMesh = _solid[m.mesh]
		if t != null and not t.intersect_segment(a, b).is_empty():
			return m
	return null


func report() -> void:
	var keys: Array = found.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return found[a]["s"] > found[b]["s"])
	for k: String in keys:
		print("VIEW %5.1f s  %s  Iri at %s from %s%s" % [found[k]["s"], k, found[k]["iri"], found[k]["eye"], "  in a boss fight" if found[k]["boss"] else ""])
	print("VIEW %d places hide Iri" % keys.size())


func worst_in_a_fight() -> String:
	## "" when no scenery hides Iri for more than a second in a boss fight.
	for k: String in found:
		if found[k]["boss"] and found[k]["s"] > 1.0:
			return "%s hides Iri for %.1f s in a boss fight" % [k, found[k]["s"]]
	return ""
