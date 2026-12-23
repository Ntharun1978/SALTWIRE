class_name Npc
extends Node3D
## A townsperson who stands, talks or walks a path. They never block Iri or a bridge.

var who: String = ""
var model: PersonModel
var path: Array[Vector3] = []
var speed: float = 1.7
var _pace: float = 0.0
var rest_clip: String = "idle"
var talk: Interactable
signal arrived


static func make(name_id: String, at: Vector3, face_yaw: float, clip: String = "idle") -> Npc:
	var n: Npc = Npc.new()
	n.who = name_id
	n.name = name_id.replace(" ", "")
	n.position = at
	n.rotation.y = face_yaw
	n.rest_clip = clip
	return n


func _ready() -> void:
	add_to_group("people")
	model = PersonModel.make(who)
	add_child(model)
	model.play(rest_clip)


func on_talk(action: Callable, when: Callable, key: String = "step_talk") -> void:
	talk = Interactable.make(key, 2.6, action, when)
	talk.priority = 1
	add_child(talk)


func walk(points: Array, pace: float = 1.7) -> void:
	path.assign(points)
	speed = pace
	model.play("walk")


func _physics_process(delta: float) -> void:
	if path.is_empty():
		_pace = 0.0
		_notice()
		return
	var to: Vector3 = Geo.flat(path[0] - global_position)
	if to.length() < 0.25:
		path.remove_at(0)
		if path.is_empty():
			model.play(rest_clip)
			arrived.emit()
		return
	# Gets going and slows down like a person, and slows for a sharp corner instead of walking sideways.
	var left: float = to.length() if path.size() == 1 else 9.0
	var askew: float = absf(angle_difference(rotation.y, atan2(-to.x, -to.z)))
	var want: float = minf(speed, maxf(sqrt(2.0 * 2.2 * maxf(left - 0.2, 0.0)), 0.35)) * lerpf(1.0, 0.25, smoothstep(0.5, 1.7, askew))
	_pace = move_toward(_pace, want, (2.6 if want > _pace else 4.5) * delta)
	var step: Vector3 = to.normalized() * minf(_pace * delta, to.length())
	var next: Vector3 = global_position + step
	var floor_y: Variant = _floor(next)
	if floor_y == null:
		return
	global_position = Vector3(next.x, lerpf(global_position.y, floor_y, 1.0 - exp(-14.0 * delta)), next.z)
	var turn: float = angle_difference(rotation.y, atan2(-to.x, -to.z))
	rotation.y += clampf(turn * (1.0 - exp(-8.0 * delta)), -4.6 * delta, 4.6 * delta)


func _floor(at: Vector3) -> Variant:
	## Solid ground or a thread bridge. Null over a gap, so walkers wait for the bridge.
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 1.1, 1 | (1 << 10))
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	return null if hit.is_empty() else hit["position"].y


func _notice() -> void:
	if App.world == null or App.world.player == null:
		return
	var p: Vector3 = App.world.player.global_position
	model.look_at_point(p + Vector3.UP * 1.4 if p.distance_to(global_position) < 6.0 else null)


func speak(on: bool) -> void:
	if path.is_empty():
		model.play("talk" if on else rest_clip)
