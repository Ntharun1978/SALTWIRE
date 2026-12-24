class_name Film
extends Node
## Staging: conversation shots and boss entrances. It only looks. Nothing waits for it.

const NEAR: float = 9.0
## Metres of the world between the top and the foot of the picture where the speaker stands: head and chest for ordinary lines,
## closer when the face has more to say than the words.
const TALL: float = 1.30
const TALL_CLOSE: float = 0.98
const STRONG: Array[String] = ["sad", "startled", "laugh", "worry", "grave", "pain"]

var world: Node
var _mine: bool = false
var _side: float = 1.0
var _faces: Array[Node3D] = []
## A soft lamp beside the camera, so that a face can be read indoors and against the sun.
var _lamp: OmniLight3D = OmniLight3D.new()


func _ready() -> void:
	Events.line_shown.connect(_on_line)
	Events.scene_finished.connect(func(_id: String) -> void: _cut())
	Events.boss_changed.connect(_on_boss)
	_lamp.light_color = Color(1.0, 0.93, 0.84)
	_lamp.light_specular = 0.25
	_lamp.omni_range = 3.2
	_lamp.omni_attenuation = 0.6
	_lamp.visible = false
	add_child(_lamp)


# Conversations

func _on_line(who: String, _text: String) -> void:
	if not is_inside_tree() or Dialogue.is_bark(Dialogue.current) or world.player.skiff != null or world.in_combat():
		return
	if not _mine and not world.player.camera.shot.is_empty():
		return
	var other: Npc = _nearest(who)
	if other == null:
		if who != "Iri" and who != "Caption":
			_cut()
		return
	_frame_pair(other, who == "Iri")


func _nearest(who: String) -> Npc:
	## The named speaker, or for Iri's own lines whoever she is talking to.
	var best: Npc = null
	var best_d: float = NEAR
	var here: Vector3 = world.player.global_position
	for n: Npc in get_tree().get_nodes_in_group("people"):
		var d: float = n.global_position.distance_to(here)
		if d < best_d and n.is_visible_in_tree() and (n.who == who or (who == "Iri" and _in_scene(n.who))):
			best = n
			best_d = d
	return best


func _in_scene(who: String) -> bool:
	return Dialogue.lines.any(func(l: Array) -> bool: return l[0] == who)


func _frame_pair(other: Npc, on_iri: bool) -> void:
	## Over the shoulder of whoever listens, looking at whoever speaks.
	var iri: Vector3 = world.player.global_position + Vector3.UP * 1.46
	var them: Vector3 = other.global_position + Vector3.UP * other.model.eye_height()
	var face: Vector3 = iri if on_iri else them
	var back: Vector3 = them if on_iri else iri
	var line: Vector3 = Geo.flat(face - back)
	if line.length() < 0.6:
		return
	var dir: Vector3 = line.normalized()
	if not _mine:
		var cam: Vector3 = world.player.camera.cam.global_position - iri
		_side = signf(dir.cross(Vector3.UP).dot(cam)) * (-1.0 if on_iri else 1.0)
		_side = _side if _side != 0.0 else 1.0
	var out: Vector3 = dir.cross(Vector3.UP) * _side * (-1.0 if on_iri else 1.0)
	for tries: int in 2:
		var from: Vector3 = back - dir * 0.95 + out * 0.80 + Vector3.UP * 0.10
		if _sees(from, face):
			var tall: float = TALL_CLOSE if _mood() in STRONG else TALL
			# The words cover the lower third, so the face belongs in the upper half, and to the side the other does not stand on.
			var look: Vector3 = face - Vector3.UP * tall * 0.20 + out * tall * 0.10
			world.player.camera.shot = {"from": from, "look": look, "fov": clampf(rad_to_deg(2.0 * atan(tall * 0.5 / from.distance_to(face))), 14.0, 40.0)}
			_mine = true
			_lamp.global_position = face - dir * 1.3 + out * 0.9 + Vector3.UP * 0.45
			_lamp.light_energy = 0.55
			_lamp.visible = true
			other.speak(not on_iri)
			_turn(other)
			return
		out = -out
	_cut()


func _mood() -> String:
	return Feelings.of(Dialogue.current, Data.scene(Dialogue.current)["lines"].find(Dialogue.lines[Dialogue.line_index]))[0]


func _sees(from: Vector3, to: Vector3) -> bool:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(to, from + (from - to).normalized() * 0.25, 1)
	return world.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _turn(other: Npc) -> void:
	## Both look at each other while they talk.
	if world.player.state == Player.State.GROUND:
		world.player.yaw = Geo.yaw_to(world.player.global_position, other.global_position)
	for f: Node3D in _faces:
		if is_instance_valid(f) and f != other:
			f.speak(false)
	_faces = [other]


func _cut() -> void:
	_lamp.visible = false
	if _mine:
		world.player.camera.shot = {}
	_mine = false
	for f: Node3D in _faces:
		if is_instance_valid(f):
			f.speak(false)
	_faces.clear()


# Fights

func _on_boss(b: Node) -> void:
	_cut()
	if b != null and not Settings.get_value("reduced_motion"):
		var s: Dictionary = b.intro_shot()
		if not s.is_empty():
			world.player.camera.shot = s
			await get_tree().create_timer(minf(float(b.tune["intro_s"]) - 0.5, 2.2), false, true).timeout
			if is_inside_tree() and world.player.camera.shot == s:
				world.player.camera.shot = {}


func _process(delta: float) -> void:
	for f: Node3D in _faces:
		if is_instance_valid(f):
			f.rotation.y = lerp_angle(f.rotation.y, Geo.yaw_to(f.global_position, world.player.global_position), 1.0 - exp(-6.0 * delta))
	if world.player != null and not _faces.is_empty():
		world.player.visual.rotation.y = lerp_angle(world.player.visual.rotation.y, world.player.yaw, 1.0 - exp(-8.0 * delta))
