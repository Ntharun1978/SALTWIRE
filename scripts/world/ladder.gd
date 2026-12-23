class_name Ladder
extends Node3D
## A climbable ladder. Its rungs face away from the wall.

var rise: float = 4.0
var out: Vector3 = Vector3.BACK


static func make(foot: Vector3, height: float, away_from_wall: Vector3, when: Callable = Callable()) -> Ladder:
	var l: Ladder = Ladder.new()
	l.position = foot
	l.rise = height
	l.out = Geo.flat(away_from_wall).normalized()
	for low: bool in [true, false]:
		var i: Interactable = Interactable.make("step_climb", 1.5 if low else 1.9, Callable(), when)
		i.height = 1.4
		i.position = Vector3.UP * (0.3 if low else height) + (Vector3.ZERO if low else -l.out * 0.8)
		i.used.connect(func(p: Node) -> void: p.mover.start_climb(l))
		l.add_child(i)
	return l


func _ready() -> void:
	var k: MeshKit = MeshKit.new()
	k.push(Transform3D(Basis.looking_at(-out), Vector3.ZERO))
	for x: float in [-0.32, 0.32]:
		k.box(Vector3(x, rise / 2.0 + 0.3, 0.1), Vector3(0.10, rise + 0.6, 0.11), Art.c("wood"))
		k.box(Vector3(x, rise + 0.64, 0.1), Vector3(0.14, 0.08, 0.15), Art.c("wood_dark"))
	for i: int in int(rise / 0.38) + 1:
		var y: float = 0.2 + i * 0.38
		k.box(Vector3(0, y, 0.11), Vector3(0.6, 0.065, 0.085), Art.c("wood_light"))
		if i % 2 == 0:
			for x: float in [-0.32, 0.32]:
				k.box(Vector3(x, y, 0.1), Vector3(0.135, 0.10, 0.145), Art.c("rope"))
	k.pop()
	add_child(k.node())


func bottom() -> Vector3:
	return global_position


func top() -> Vector3:
	return global_position + Vector3.UP * rise


func climb_yaw() -> float:
	return atan2(out.x, out.z)


func at_height(y: float) -> Vector3:
	return Vector3(global_position.x, clampf(y, bottom().y, top().y), global_position.z) + out * 0.42


func exit_top() -> Vector3:
	return top() - out * 0.9 + Vector3.UP * 0.05
