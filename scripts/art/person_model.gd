class_name PersonModel
extends Node3D
## A townsperson. PersonModel.make("Sela"), make({...}) or make("Worker 3"): a name without a look gets a
## steady one of its own. Feet at the origin, facing -Z. The model animates itself; move the node to walk it.

const TURN_LIMIT: float = 1.15

static var _built: Dictionary = {}

var look: Dictionary = {}
var rig: HumanRig
var face: FaceModel
var clip: String = "idle"
var _pose: Pose = Pose.new()
var _shown: Pose = Pose.new()
var _final: Pose = Pose.new()
var _gap: Pose = Pose.new()
var _plant: FootPlant = FootPlant.new()
var _doing: String = ""
var _gait: IriGait = IriGait.new()
var _time: float = 0.0
var _blend: float = 1.0
var _gaze: Variant = null
var _turn: Vector2 = Vector2.ZERO
var _was: Vector3 = Vector3.ZERO
var _speed: float = 0.0
var _blink: float = 1.0
var _late: float = 0.0
var _skip: int = 0


static func make(who: Variant) -> PersonModel:
	var m: PersonModel = PersonModel.new()
	m.look = look_for(who) if who is String else (who as Dictionary)
	return m


static func look_for(id: String) -> Dictionary:
	var looks: Dictionary = Data.file("people_looks_r1")["looks"]
	if not looks.has(id):
		return varied(id)
	var own: Dictionary = looks[id].duplicate()
	own["name"] = id
	return own


static func varied(id: String) -> Dictionary:
	## The same name always gives the same person. Names with "Worker" get work clothes, "Child" a child.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(id)
	var file: Dictionary = Data.file("people_looks_r1")
	var out: Dictionary = {}
	for key: String in file["mix"]:
		var from: Array = file["mix"][key]
		if from[0] is float or from[0] is int:
			out[key] = rng.randf_range(from[0], from[1])
		else:
			out[key] = from[rng.randi() % from.size()]
	if "worker" in id.to_lower():
		for key: String in file["work"]:
			out[key] = file["work"][key][rng.randi() % file["work"][key].size()]
	if "child" in id.to_lower():
		out["age"] = "child"
		out["prop"] = ""
		out["hat"] = ""
		out["apron"] = ""
	if out["age"] == "older":
		out["hair_colour"] = "hair_grey"
	if float(out["curve"]) > 0.4 or out["age"] == "child":
		out["beard"] = ""
	elif out["hair"] in ["bun", "long"]:
		out["hair"] = "short"
	if out["top"] == "dress" and float(out["curve"]) < 0.5:
		out["top"] = "coat"
	if out["top"] == "coat":
		out["apron"] = ""
	out["smile"] = rng.randf_range(0.2, 1.5)
	return out


func _ready() -> void:
	# People with the same look share one mesh.
	var key: String = JSON.stringify(look)
	if not _built.has(key):
		var body: PersonBody = PersonBody.new(look)
		var made: HumanRig = body.build()
		_built[key] = {"mesh": body.kit.mesh(Art.shader("figure")), "face": body.face, "skin": body.skin_of(), "dims": made.dims, "triangles": body.kit.triangles() + int(body.face.surface_get_array_index_len(0) / 3.0)}
		made.free()
	rig = HumanRig.make(_built[key]["dims"])
	add_child(rig)
	var k: float = float(look.get("height", 1.0)) * (0.64 if look.get("age", "") == "child" else 1.0)
	rig.scale = Vector3.ONE * k
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = _built[key]["mesh"]
	rig.add_child(m)
	m.skin = rig.create_skin_from_rest_transforms()
	m.skeleton = NodePath("..")
	m.extra_cull_margin = 0.8
	face = FaceModel.make(_built[key]["face"], _built[key]["skin"], rig)
	face.extra_cull_margin = 0.8
	set_meta("triangles", _built[key]["triangles"])
	_time = float(hash(key) % 1000) * 0.037
	_was = global_position
	# Everyone walks a little differently: older people take shorter steps and swing their arms less.
	var old: float = 1.0 if look.get("age", "") == "older" else 0.0
	var own: float = float(hash(key + "gait") % 100) / 100.0
	_gait.reach = lerpf(0.94, 1.05, own) - 0.13 * old
	_gait.swing = lerpf(0.75, 1.15, float(hash(key + "arms") % 100) / 100.0) - 0.30 * old
	_gait.sway = lerpf(0.8, 1.35, clampf(float(look.get("curve", 0.5)), 0.0, 1.0))
	_step(0.0)


static func release_all() -> void:
	_built.clear()


func play(id: String) -> void:
	## idle, talk, wave, work, sit or walk.
	clip = id


func eye_height() -> float:
	return rig.spot[HumanRig.HEAD].y * rig.scale.y + 0.10


func look_at_point(p: Variant) -> void:
	## Turns the head, then the shoulders, towards a place. Null looks ahead again.
	_gaze = p


func _physics_process(delta: float) -> void:
	_late += delta
	# Far people move at a lower rate.
	var cam: Camera3D = get_viewport().get_camera_3d()
	var far: float = cam.global_position.distance_to(global_position) if cam != null else 0.0
	_skip += 1
	if far > 60.0 and _skip % 12 != 0 or far > 26.0 and _skip % 3 != 0:
		return
	_step(_late, far < 26.0)
	_late = 0.0


func _step(delta: float, near: bool = true) -> void:
	_time += delta
	var moved: Vector3 = global_position - _was
	_was = global_position
	if delta > 0.0:
		_speed = lerpf(_speed, minf(Vector2(moved.x, moved.z).length() / delta, 6.0), 1.0 - exp(-10.0 * delta))
	var k: float = rig.scale.x
	# Standing still in a walk loop falls back to idle, so nobody marches on the spot.
	var id: String = "idle" if clip == "walk" and _speed < 0.12 else clip
	var changed: bool = id != _doing
	if changed and id == "walk":
		# The foot that is behind takes the first step.
		var into: Transform3D = rig.global_transform.affine_inverse()
		_gait.start(0 if (into * _plant.at_world[0]).z > (into * _plant.at_world[1]).z else 1, _speed / k)
	_doing = id
	if id == "walk":
		_gait.advance(_speed / k, delta)
	_pose.stand()
	PersonClips.fill(_pose, id, _time, look, _gait, _speed / k)
	_look_round(delta)
	if changed:
		# Starts from what is on screen and lets the difference fade, so nothing snaps or lags.
		_blend = 1.0 if delta > 0.0 else 0.0
		for i: int in Pose.COUNT:
			_gap.v[i] = _shown.v[i] - _pose.v[i]
	_blend = maxf(_blend - delta / 0.40, 0.0)
	var w: float = _blend * _blend * (3.0 - 2.0 * _blend)
	_shown.copy(_pose)
	if w > 0.0:
		for i: int in Pose.COUNT:
			_shown.v[i] += _gap.v[i] * w
	_final.copy(_shown)
	if near:
		_plant.settle(_final, rig.global_transform, FootPlant.STEPS if id == "walk" else (FootPlant.FREE if id == "sit" else FootPlant.STAND), _gait, delta)
	else:
		_plant.forget()
	rig.hold(_final)
	_blink -= delta
	if _blink < -0.14:
		_blink = randf_range(1.5, 5.0)
	var shut: float = 1.0 - absf(_blink + 0.07) / 0.07 if _blink < 0.0 else 0.0
	# People who chat in the background move their lips as they like. In a conversation the lips follow the words.
	var mouth: float = maxf(sin(_time * 11.0) * sin(_time * 3.1), 0.0) * 0.9 if clip == "talk" else 0.0
	if near:
		face.act(shut, Vector2(clampf(_turn.x * -0.5, -0.7, 0.7), 0), 0.25 * maxf(sin(_time * 0.7), 0.0), mouth, delta)


func _look_round(delta: float) -> void:
	var want: Vector2 = Vector2.ZERO
	if _gaze is Vector3:
		var to: Vector3 = global_transform.affine_inverse() * (_gaze as Vector3) - Vector3(0, 1.45 * rig.scale.y, 0)
		var yaw: float = atan2(-to.x, -to.z)
		if absf(yaw) < 2.2:
			want = Vector2(clampf(yaw, -TURN_LIMIT, TURN_LIMIT), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.45, 0.5))
	_turn = _turn.lerp(want, 1.0 - exp(-5.0 * delta))
	if _turn.length() < 0.01:
		return
	_pose.v[Pose.HEAD] = Vector3(_turn.y * 0.8 + _pose.v[Pose.HEAD].x * 0.5, _turn.x * 0.68, _pose.v[Pose.HEAD].z)
	_pose.v[Pose.CHEST].y += _turn.x * 0.20
	_pose.v[Pose.SPINE].y += _turn.x * 0.12
