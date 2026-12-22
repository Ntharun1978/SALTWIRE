class_name MailDrop
extends Node3D
## One folded boat leaves the flight, hangs over Iri and dives. The circle fills while it aims.

var world: Node
var time: float = -1.0
var _spec: Dictionary
var _tell: float = 1.4
var _at: Vector3
var _from: Vector3
var _mark: FloorMark
var _boat: MeshInstance3D
var _floor: float = 0.0
var _landed: bool = false


static func make(in_world: Node, spec: Dictionary) -> MailDrop:
	var d: MailDrop = MailDrop.new()
	d.world = in_world
	d._spec = spec
	return d


func _ready() -> void:
	_mark = FloorMark.make("circle", Vector2.ONE * float(_spec["r"]) * 2.0)
	add_child(_mark)
	var k: MeshKit = MeshKit.new(3)
	k.push(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 2.1), Vector3.ZERO))
	HallArt.boat(k, Art.c("paper"))
	k.pop()
	_boat = k.node()
	_boat.top_level = true
	add_child(_boat)
	stop()


func send(floor_y: float, tell_s: float, start: Vector3) -> void:
	_floor = floor_y
	_tell = tell_s
	_from = start
	time = 0.0
	_landed = false
	_boat.visible = true
	Audio.play("tell_boat", start)
	_aim()


func stop() -> void:
	time = -1.0
	_boat.visible = false
	_mark.visible = false


func is_busy() -> bool:
	return time >= 0.0


func _aim() -> void:
	_at = Vector3(world.player.global_position.x, _floor, world.player.global_position.z)


func tick(delta: float) -> void:
	if time < 0.0:
		return
	time += delta
	if time < _tell * float(_spec["lock"]):
		_aim()
	var fill: float = time / _tell
	if not _landed:
		_mark.show_at(_at, 0.0, fill)
	var hang: Vector3 = _at + Vector3(0, 6.2, 0)
	var dive: float = clampf((fill - 0.86) / 0.14, 0.0, 1.0)
	if dive <= 0.0:
		# A lazy circle that tightens, then a held breath, then the dive.
		var swing: float = (1.0 - clampf(fill * 1.25, 0.0, 1.0)) * 5.0
		var goal: Vector3 = hang + Vector3(cos(time * 5.0), 0.2, sin(time * 5.0)) * swing
		_place(_from.lerp(goal, smoothstep(0.0, 0.45, fill)), Vector3(0.7 * fill, time * -5.0, 0))
	elif not _landed:
		_place(hang.lerp(_at + Vector3.UP * 0.3, dive * dive), Vector3(PI / 2.0, _boat.rotation.y, 0))
	if fill >= 1.0 and not _landed:
		_landed = true
		_mark.visible = false
		Audio.play("boat_land", _at)
		Burst.at(world, _at + Vector3.UP * 0.2, "paper")
		Events.shake.emit(0.12)
		var p: Player = world.player
		if Geo.flat_distance(p.global_position, _at) < float(_spec["r"]) and p.global_position.y - _floor < 1.4:
			p.combat.hurt(_spec["damage"])
	if _landed:
		# It crumples and slides away.
		var out: float = clampf((time - _tell) / 0.7, 0.0, 1.0)
		_boat.scale = Vector3(1.0 + out * 0.4, maxf(1.0 - out * 1.1, 0.02), 1.0 + out * 0.4)
		if out >= 1.0:
			stop()


func _place(at: Vector3, turn: Vector3) -> void:
	_boat.global_position = at
	_boat.scale = Vector3.ONE
	_boat.rotation = turn
