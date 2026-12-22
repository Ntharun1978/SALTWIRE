class_name Misprint
extends Creature
## Wet newsprint folded into a dog. Its shadow slides off first and lies down where the dog is going to land.
## Next to it lies an empty sheet: that is the place to be. Landing flat leaves it stuck for a moment.

var _printed: FloorMark
var _blank: MeshInstance3D
var _shadow: MeshInstance3D
var _from: Vector3
var _land: Vector3
var _side: float = 1.0
var _hit: bool = false
var _model: MisprintModel


func _make_body() -> Node3D:
	tell_s = float(spec["tell_s"])
	_printed = FloorMark.make("lane", Vector2(tune["page_w"], tune["page_h"]))
	add_child(_printed)
	_blank = _flat(Vector2(tune["page_w"], tune["page_h"]), Color(Art.c("news"), 0.92))
	_shadow = _flat(Vector2(0.75, 1.5), Color(Art.c("news_ink"), 0.75))
	_model = MisprintModel.new()
	return _model


func _flat(size: Vector2, col: Color) -> MeshInstance3D:
	var n: MeshInstance3D = MeshInstance3D.new()
	var p: PlaneMesh = PlaneMesh.new()
	p.size = size
	n.mesh = p
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.top_level = true
	n.visible = false
	add_child(n)
	return n


func _exposed_length() -> float:
	return float(tune["exposed_s"])


func _approach(to: Vector3, delta: float) -> void:
	## Trots round Iri like a dog that wants a game, never straight at her.
	var gap: float = to.length()
	var want: float = float(tune["ring_m"])
	var round_her: Vector3 = to.normalized().rotated(Vector3.UP, _side * PI / 2.0)
	var dir: Vector3 = round_her + to.normalized() * clampf((gap - want) * 0.6, -1.0, 1.4)
	_face(dir if _rest > 0.4 else to, delta)
	_move(dir.normalized() * float(tune["trot"]), delta)
	if is_on_wall():
		_side = -_side
	if gap < want + 1.5 and _rest <= 0.0 and director.ask_turn(self, tell_length()):
		_go(State.TELL)


func _entered(next: State) -> void:
	for n: Node3D in [_printed, _blank, _shadow]:
		n.visible = false
	if next == State.TELL:
		_side = -_side
		_from = global_position
		Audio.play("tell_paper", global_position)
	elif next == State.ACT:
		_hit = false
		_from = global_position
		Audio.play("paper_pounce", global_position)


func _tell(to: Vector3, delta: float) -> void:
	var t: float = time / tell_length()
	if t < float(tune["aim_lock"]):
		_land = world.player.global_position
	var dir: Vector3 = Geo.flat(_land - global_position)
	_face(dir if dir.length() > 0.2 else to, delta, 14.0)
	_move(Vector3.ZERO, delta)
	var turn: float = atan2(-dir.x, -dir.z)
	var across: Vector3 = Vector3(cos(turn), 0, -sin(turn)) * _side
	_land.y = world.ground_height(_land)
	_printed.show_at(_land, turn, t)
	var beside: Vector3 = _land + across * (float(tune["page_w"]) + 0.25)
	_lay(_blank, Vector3(beside.x, world.ground_height(beside) + 0.08, beside.z), turn, 1.0)
	_lay(_shadow, _from.lerp(_land, smoothstep(0.05, 0.6, t)) + Vector3.UP * 0.1, turn, 1.0)
	if t >= 1.0:
		_go(State.ACT)


func _lay(n: MeshInstance3D, at: Vector3, turn: float, size: float) -> void:
	n.visible = true
	n.global_position = at
	n.rotation = Vector3(0, turn, 0)
	n.scale = Vector3.ONE * size


func leap() -> float:
	return clampf(time / float(tune["leap_s"]), 0.0, 1.0)


func _act(_delta: float) -> void:
	global_position = _from.lerp(_land, leap())
	if leap() >= 1.0:
		var p: Player = world.player
		var to: Vector3 = Geo.flat(p.global_position - _land).rotated(Vector3.UP, -yaw)
		if not _hit and absf(to.x) < float(tune["page_w"]) / 2.0 and absf(to.z) < float(tune["page_h"]) / 2.0 and p.global_position.y - _land.y < 1.0:
			_hit = p.combat.hurt(spec["damage"])
		_go(State.EXPOSED)


func _pose(delta: float) -> void:
	_model.pose(State.keys()[state], time, tell_length(), Geo.flat(velocity).length(), leap(), delta)
