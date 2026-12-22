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
	var k: MeshKit = MeshKit.new(9)
	var brass: Color = Art.mat("brass", Art.BRASS)
	var dark: Color = Art.mat("brass_dark", Art.BRASS)
	# Three worn steps, a fluted stem and a bell mouth with a ring of rivets.
	k.lathe([Vector2(0.92, -0.1), Vector2(0.92, 0.10), Vector2(0.70, 0.12), Vector2(0.70, 0.22), Vector2(0.50, 0.24)], 8, [Art.c("stone_dark"), Art.c("stone"), Art.c("stone_dark"), Art.c("stone")], false)
	k.lathe([Vector2(0.44, 0.22), Vector2(0.42, 0.34), Vector2(0.26, 0.44), Vector2(0.17, 0.62), Vector2(0.15, 0.95), Vector2(0.22, 1.10), Vector2(0.40, 1.24), Vector2(0.45, 1.33), Vector2(0.41, 1.38), Vector2(0.30, 1.32)], 14, [dark, dark, brass, brass, brass, brass, brass, brass, dark, dark])
	for y: float in [0.60, 1.02]:
		k.ring(Vector3(0, y, 0), Vector3.UP, 0.20, 0.035, dark, 14, 5)
	for i: int in 10:
		var a: float = TAU * i / 10.0
		k.ball(Vector3(cos(a) * 0.44, 1.30, sin(a) * 0.44), Vector3.ONE * 0.034, dark, 5, 3)
		k.beam(Vector3(cos(a) * 0.17, 0.62, sin(a) * 0.17), Vector3(cos(a) * 0.155, 0.98, sin(a) * 0.155), 0.03, 0.03, dark)
	k.ball(Vector3(0, 1.36, 0), Vector3(0.27, 0.15, 0.27), Art.c("indigo"), 12, 5)
	k.ring(Vector3(0, 1.42, 0), Vector3.UP, 0.17, 0.016, Art.mat("glow", Art.GLOW), 14, 4)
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
		# A petal of beaten brass, creased along the middle.
		for side: float in [-1.0, 1.0]:
			var low: Vector3 = Vector3(side * 0.22, 0, 0.0)
			var mid: Vector3 = Vector3(side * 0.20, 0.26, 0.035)
			var high: Vector3 = Vector3(side * 0.11, 0.46, 0.0)
			var tip: Vector3 = Vector3(0.0, 0.62, -0.12)
			var tone: Color = Art.mat("brass", Art.BRASS)
			if side > 0.0:
				m.sheet(Vector3(0, 0, 0.05), low, mid, Vector3(0, 0.27, 0.09), tone)
				m.sheet(Vector3(0, 0.27, 0.09), mid, high, tip, tone)
			else:
				m.sheet(low, Vector3(0, 0, 0.05), Vector3(0, 0.27, 0.09), mid, tone.darkened(0.06))
				m.sheet(mid, Vector3(0, 0.27, 0.09), tip, high, tone.darkened(0.06))
		var leaf: MeshInstance3D = m.node(null, false)
		leaf.visibility_range_end = 70.0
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
