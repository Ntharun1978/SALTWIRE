class_name KiteDrops
extends Node3D
## Small kites that leave the Ray and dive one after another. Each has its own circle on the floor.

var boss: ChorusRay
var _marks: Array[FloorMark] = []
var _kites: Array[Node3D] = []
var _spots: Array[Vector3] = []
var _count: int = 0
var _landed: int = 0
var _time: float = -1.0


func _ready() -> void:
	top_level = true
	for i: int in 4:
		var m: FloorMark = FloorMark.make("circle", Vector2.ONE * float(boss.tune["kite_r"]) * 2.0)
		add_child(m)
		_marks.append(m)
		var k: MeshKit = MeshKit.new(i)
		k.push(Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO))
		FoldKit.kite(k, 1.3, Art.c("fold_cream"), Art.c("fold_plum") if i % 2 else Art.c("fold_sky"), 2)
		k.pop()
		var n: MeshInstance3D = k.node()
		add_child(n)
		n.visible = false
		_kites.append(n)


func start(count: int) -> void:
	stop()
	_count = count
	_time = 0.0


func stop() -> void:
	_time = -1.0
	_landed = 0
	_spots.clear()
	for i: int in _marks.size():
		_marks[i].visible = false
		_kites[i].visible = false


func done() -> bool:
	return _time < 0.0 or _landed >= _count


func spot(i: int) -> Variant:
	## The live circle of one kite, or null.
	return _spots[i] if i < _spots.size() and i >= _landed else null


func _physics_process(raw: float) -> void:
	if _time < 0.0:
		return
	_time += raw * boss.pace()
	var length: float = boss.tell_for("kite")
	var p: Player = boss.world.player
	for i: int in _count:
		var t: float = (_time - i * float(boss.tune["kite_gap_s"])) / length
		if t < 0.0:
			continue
		if i >= _spots.size():
			# Picks the place Iri is heading for, and never moves it again.
			_spots.append(boss.bowl.floor_at(p.global_position + Geo.flat(p.velocity) * 0.35))
			Audio.play("tell_kite", _spots[i])
		if t < 1.0:
			_marks[i].show_at(_spots[i], 0.0, t)
			_kites[i].visible = true
			_kites[i].global_position = _spots[i] + Vector3(sin(t * 9.0 + i) * (1.0 - t) * 2.0, 0.8 + 9.0 * (1.0 - t * t), 0)
			_kites[i].rotation.y = t * 7.0 + i
		elif i == _landed:
			_landed += 1
			_marks[i].visible = false
			_kites[i].visible = false
			Audio.play("step_wood", _spots[i])
			if Geo.flat_distance(p.global_position, _spots[i]) < float(boss.tune["kite_r"]) and p.global_position.y - boss.arena_centre.y < 1.8:
				p.combat.hurt(boss.tune["kite_damage"])
