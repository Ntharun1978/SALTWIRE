class_name StampPost
extends Node3D
## A brass mouth that opens like a flower once stamped.

var post_id: String
var _petals: Array[Node3D] = []
var _open: float = 0.0


static func make(id: String) -> StampPost:
	var p: StampPost = StampPost.new()
	p.post_id = id
	p.name = id
	return p


func _ready() -> void:
	global_position = Travel.pad(post_id)
	var k: MeshKit = MeshKit.new()
	k.lathe([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.62, 0.16), Vector2(0.4, 0.24), Vector2(0.26, 0.5), Vector2(0.24, 1.05), Vector2(0.42, 1.25), Vector2(0.42, 1.36), Vector2(0.0, 1.36)], 12, [Art.c("stone_dark"), Art.c("stone_dark"), Art.c("brass_dark"), Art.c("brass_dark"), Art.c("brass"), Art.c("brass"), Art.c("brass")])
	k.ball(Vector3(0, 1.42, 0), Vector3(0.24, 0.16, 0.24), Art.c("ink"), 10, 5)
	add_child(k.node())
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	var s: CollisionShape3D = CollisionShape3D.new()
	var c: CylinderShape3D = CylinderShape3D.new()
	c.radius = 0.45
	c.height = 1.6
	s.shape = c
	s.position.y = 0.8
	body.add_child(s)
	add_child(body)
	for i: int in 6:
		var hinge: Node3D = Node3D.new()
		hinge.position = Vector3(0, 1.36, 0)
		hinge.rotation.y = TAU * i / 6.0
		var m: MeshKit = MeshKit.new()
		m.sheet(Vector3(-0.21, 0, 0), Vector3(0.21, 0, 0), Vector3(0.14, 0.42, 0), Vector3(-0.14, 0.42, 0), Art.c("brass"))
		m.sheet(Vector3(-0.14, 0.42, 0), Vector3(0.14, 0.42, 0), Vector3(0.0, 0.62, -0.12), Vector3(0.0, 0.62, -0.12), Art.c("brass"))
		var leaf: Node3D = m.node()
		hinge.add_child(leaf)
		add_child(hinge)
		_petals.append(leaf)
	var i: Interactable = Interactable.make("step_stamp", float(Data.tune("post", "stamp_m")), stamp, func() -> bool:
		return not QuestBook.has_post(post_id) and App.world != null and App.world.can_stamp(post_id))
	i.priority = 3
	add_child(i)
	_open = 1.0 if QuestBook.has_post(post_id) else 0.0
	_pose()


func stamp() -> void:
	QuestBook.add_post(post_id)
	App.world.player.combat.refill()
	App.world.player.visual.cue("cast")
	Audio.play("post_stamp", global_position)


func _process(delta: float) -> void:
	var want: float = 1.0 if QuestBook.has_post(post_id) else 0.0
	if _open != want:
		_open = move_toward(_open, want, delta * 1.6)
		_pose()


func _pose() -> void:
	for p: Node3D in _petals:
		var t: float = ease(_open, 0.4)
		p.position = Vector3(0, 0, 0.36)
		p.rotation.x = lerpf(-0.42, 1.05, t)
