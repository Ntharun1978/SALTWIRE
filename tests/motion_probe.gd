class_name MotionProbe
extends Node
## Watches the parts of one animal on every physics frame. It answers two questions the eye cannot:
## how far a foot slides while it stands on the ground, and how hard a part is yanked when the state changes.

var stage: MotionStage
## Metres that feet slid while they stood, and the metres the animal travelled meanwhile.
var slid: float = 0.0
var stood: int = 0
## Metres slid in each state.
var slides: Dictionary = {}
var worst_slide: float = 0.0
var travelled: float = 0.0
## The largest change of speed of any part from one frame to the next, in m/s, by "OLD > NEW".
var pops: Dictionary = {}
## The part that jumped, for finding out why.
var culprits: Dictionary = {}
var worst_anywhere: float = 0.0
var worst_where: String = ""
## Frames in which each label was seen.
var seen: Dictionary = {}
var ground_tol: float = 0.025
var _feet: PackedVector3Array = []
var _parts: PackedVector3Array = []
var _speed: PackedVector3Array = []
var _was: String = ""
var _since: int = 99
var _change: String = ""
var _root: Vector3 = Vector3.INF
var _meshes: Array[Node] = []


func _init(s: MotionStage) -> void:
	stage = s
	process_physics_priority = 100


func _physics_process(_delta: float) -> void:
	if stage.model == null or not is_instance_valid(stage.model) or App.world == null:
		return
	var now: String = stage.label()
	seen[now] = seen.get(now, 0) + 1
	_since += 1
	if now != _was:
		_change = "%s > %s" % [_was, now]
		_was = now
		_since = 0
	_look_at_feet()
	_look_at_parts()


func _look_at_feet() -> void:
	if not stage.model.has_method("foot_points"):
		return
	var root: Vector3 = stage.model.global_position
	var feet: PackedVector3Array = stage.model.foot_points()
	var moved: float = Geo.flat_distance(root, _root) if _root != Vector3.INF else 0.0
	_root = root
	if feet.size() == _feet.size() and moved < 1.0:
		var any: bool = false
		for i: int in feet.size():
			var floor_y: float = _floor(feet[i], root)
			if feet[i].y - floor_y < ground_tol and _feet[i].y - floor_y < ground_tol:
				var d: float = Geo.flat_distance(feet[i], _feet[i])
				slid += d
				slides[_was] = slides.get(_was, 0.0) + d
				stood += 1
				worst_slide = maxf(worst_slide, d * 60.0)
				any = true
				if d > 0.008 and OS.has_environment("SLIDES"):
					print("    %s foot %d %.3f m, high %.3f, air %s, asked %.3f away, moving at %.2f" % [_was, i, d, feet[i].y - floor_y, stage.model.legs.air[i] if "legs" in stage.model else "", stage.model.legs.at[i].distance_to(feet[i]) if "legs" in stage.model else 0.0, moved * 60.0])
		if any:
			travelled += moved
	_feet = feet


func _floor(at: Vector3, root: Vector3) -> float:
	if stage.actor is CinderTwins:
		return stage.actor.arena_centre.y
	return stage.model.ground_at(at) if stage.model.has_method("ground_at") else root.y


func slide() -> float:
	## The mean speed of a standing foot in m/s. A real one stands still.
	return slid / maxi(stood, 1) * 60.0


func points() -> PackedVector3Array:
	var out: PackedVector3Array = stage.model.foot_points() if stage.model.has_method("foot_points") else PackedVector3Array()
	if _meshes.is_empty() or not is_instance_valid(_meshes[0]):
		_meshes = stage.model.find_children("*", "MeshInstance3D", true, false) + stage.model.find_children("*", "MultiMeshInstance3D", true, false)
	for n: Node3D in _meshes:
		var at: Transform3D = n.global_transform
		# What cannot be seen cannot jump. A part that has just been shown starts anew.
		var gone: Vector3 = Vector3.ZERO if n.is_visible_in_tree() else Vector3.INF
		if n is MultiMeshInstance3D:
			for i: int in n.multimesh.instance_count:
				out.append(at * n.multimesh.get_instance_transform(i).origin + gone)
		elif n.skin != null:
			var rig: Skeleton3D = n.get_parent()
			for i: int in rig.get_bone_count():
				out.append(rig.global_transform * rig.get_bone_global_pose(i).origin)
		elif n.mesh != null:
			var box: AABB = n.mesh.get_aabb()
			out.append(at * box.position + gone)
			out.append(at * box.end + gone)
	return out


func _look_at_parts() -> void:
	var parts: PackedVector3Array = points()
	var who: int = 0
	var speed: PackedVector3Array = []
	if parts.size() == _parts.size():
		for i: int in parts.size():
			speed.append((parts[i] - _parts[i]) * 60.0)
	if speed.size() > 0 and speed.size() == _speed.size():
		var most: float = 0.0
		for i: int in speed.size():
			if speed[i].is_finite() and _speed[i].is_finite() and speed[i].distance_to(_speed[i]) > most:
				most = speed[i].distance_to(_speed[i])
				who = i
		if most > worst_anywhere:
			worst_anywhere = most
			worst_where = "%s +%d, part %d of %d, %s then %s" % [_change, _since, who, speed.size(), _speed[who].snappedf(0.1), speed[who].snappedf(0.1)]
		if _since < 3 and most > pops.get(_change, 0.0):
			pops[_change] = most
			culprits[_change] = who
	_parts = parts
	_speed = speed


func worst_pop(without_strikes: bool = true) -> float:
	## The hardest yank at a change of state. A strike is meant to be sudden, so it can be left out.
	var most: float = 0.0
	for id: String in pops:
		if not without_strikes or not "ACT" in id:
			most = maxf(most, pops[id])
	return most


func report() -> String:
	var ids: Array = pops.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return pops[a] > pops[b])
	var top: PackedStringArray = []
	for id: String in ids.slice(0, 7):
		top.append("%s %.1f (part %d)" % [id, pops[id], culprits[id]])
	var by: PackedStringArray = []
	for id: String in slides:
		if slides[id] > 0.05:
			by.append("%s %.2f" % [id, slides[id]])
	return "slide mean %.2f m/s, worst %.1f m/s, %.2f m slid per foot per metre walked (%d m); pop %.1f m/s, with strikes %.1f, anywhere %.1f (%s)\n    slid: %s\n    pops: %s" % [slide(), worst_slide, slid / maxf(travelled, 0.01) / maxf(_feet.size(), 1), travelled, worst_pop(), worst_pop(false), worst_anywhere, worst_where, "; ".join(by), "; ".join(top)]
