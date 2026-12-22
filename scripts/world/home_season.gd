class_name HomeSeason
extends Node3D
## How Spindle Quay changes with each recovered slip: sails, hand-sorted mail, harbour crates and the way north.

const SAILS: Dictionary = {"slip_name": ["fish", "sail_name"], "slip_memory": ["bowl", "sail_memory"], "slip_voice": ["bell", "sail_voice"], "slip_choice": ["ring", "sail_choice"]}

var region: Region
var _sails: Dictionary = {}
var _hands: Array[Npc] = []
var _tables: Node3D
var _crates: Node3D
var _wedge: MeshInstance3D
var _cup: Node3D


func _ready() -> void:
	_make_sails()
	_make_tables()
	_make_crates()
	_make_wedge()
	_make_cup()
	Events.quest_completed.connect(func(_id: String) -> void: refresh())
	Events.scene_finished.connect(func(_id: String) -> void: refresh())
	refresh()


func refresh() -> void:
	for slip: String in _sails:
		_sails[slip].visible = slip in SaveStore.state["slips"]
	var by_hand: bool = Dialogue.heard("RADIO_2")
	_tables.visible = by_hand
	for n: Npc in _hands:
		n.visible = by_hand
	_crates.visible = QuestBook.is_done("Q_C3")
	_wedge.visible = Dialogue.heard("RADIO_3") and not QuestBook.puzzle("bell_reply", false)
	_cup.visible = QuestBook.is_done("Q_B3")


func is_jammed() -> bool:
	return _tables.visible


func _make_sails() -> void:
	## One sail per slip on a line along the canal, where terrace, market and sea can all see them.
	var i: int = 0
	for slip: String in SAILS:
		var n: Node3D = Node3D.new()
		var k: MeshKit = MeshKit.new(30 + i)
		var col: Color = Art.c(SAILS[slip][1])
		k.cyl(Vector3(-1.5, 0, 0), Vector3(1.5, 0, 0), 0.05, 0.05, Art.c("wood"), 6)
		for s: int in 6:
			var w: float = lerpf(1.35, 0.35, s / 6.0)
			k.box(Vector3(0, -0.25 - s * 0.42, sin(s * 0.9) * 0.12), Vector3(w * 2.0, 0.44, 0.04), col.lightened(0.06 * (s % 2)))
		k.push(Transform3D(Basis.IDENTITY, Vector3(0, -0.95, 0.14)))
		Etch.draw(k, SAILS[slip][0], 0.4, Art.c("cream"))
		k.pop()
		n.add_child(k.node())
		add_child(n)
		n.global_position = region.enu(-13.6, -15.0 + i * 9.0, 9.4)
		n.rotation.y = PI / 2.0 + 0.1 * (i - 1.5)
		_sails[slip] = n
		i += 1
	var line: MeshKit = MeshKit.new()
	var pts: PackedVector3Array = []
	for s: int in 13:
		pts.append(region.enu(-13.6, -20.0 + s * 3.2, 9.95 - sin(PI * s / 12.0) * 0.45))
	line.tube(pts, PackedFloat32Array([0.03, 0.03]), 5, [Art.c("wood_dark")])
	for n: float in [-20.0, 18.4]:
		line.cyl(region.enu(-13.6, n, 2.0), region.enu(-13.6, n, 10.2), 0.12, 0.09, Art.c("wood"), 7)
	add_child(line.node())


func _make_tables() -> void:
	## After the confession the wheel stands still and people sort by hand.
	_tables = Node3D.new()
	add_child(_tables)
	var k: MeshKit = MeshKit.new(41)
	for i: int in 2:
		var at: Vector3 = region.enu(9.0 + i * 5.0, 8.0 + i * 1.6, 3.0)
		k.box(at + Vector3.UP * 0.86, Vector3(2.6, 0.1, 1.1), Art.c("wood_light"))
		for x: float in [-1.1, 1.1]:
			k.box(at + Vector3(x, 0.42, 0), Vector3(0.1, 0.84, 0.9), Art.c("wood"))
		for s: int in 14:
			k.push(Transform3D(Basis(Vector3.UP, k.rng.randf_range(-0.4, 0.4)), at + Vector3(k.rng.randf_range(-1.1, 1.1), 0.93 + 0.02 * (s % 4), k.rng.randf_range(-0.4, 0.4))))
			k.box(Vector3.ZERO, Vector3(0.3, 0.02, 0.2), Art.c("paper") if s % 3 else Art.c("cream"))
			k.pop()
		var n: Npc = Npc.make("Sorter %d" % (i + 1), at + Vector3(0.3 - i * 0.6, 0, -1.0), PI, "work")
		add_child(n)
		_hands.append(n)
	_tables.add_child(k.node())


func _make_crates() -> void:
	## Medicine and lamp oil, packed once somebody has heard what the town asked for.
	_crates = Node3D.new()
	add_child(_crates)
	var k: MeshKit = MeshKit.new(42)
	for i: int in 7:
		var at: Vector3 = region.enu(-54.5 + (i % 3) * 1.25, 19.6 + (i / 3) * 1.2, 1.4 + (0.8 if i == 6 else 0.0))
		k.at(at, 0.12 * (i % 3 - 1))
		k.box(Vector3.ZERO, Vector3(1.0, 0.8, 0.9), Art.c("wood_light"))
		k.box(Vector3.ZERO, Vector3(1.04, 0.12, 0.94), Art.c("wood"))
		k.box(Vector3(0, 0, 0.47), Vector3(0.34, 0.34, 0.02), Art.c("cream"))
		k.pop()
	_crates.add_child(k.node())


func _make_wedge() -> void:
	## A quiet gap in the northern fog. Nobody explains it yet.
	_wedge = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(300, 150)
	_wedge.mesh = q
	_wedge.material_override = Art.own("wedge")
	_wedge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It hangs over the northern sea, outside the Quay itself.
	_wedge.position = Geo.to_world(0, 760, 66)
	_wedge.rotation.y = 0.0
	add_child(_wedge)


func _make_cup() -> void:
	## Rumi's repaired cup on Sela's desk.
	_cup = Node3D.new()
	var k: MeshKit = MeshKit.new()
	k.lathe([Vector2(0.0, 0.0), Vector2(0.07, 0.01), Vector2(0.1, 0.1), Vector2(0.11, 0.18)], 12, [Art.c("glass_cup")], true)
	k.tube(PackedVector3Array([Vector3(0.1, 0.03, 0.02), Vector3(0.115, 0.1, 0.0), Vector3(0.11, 0.18, -0.03)]), PackedFloat32Array([0.008, 0.008]), 4, [Art.c("brass")])
	_cup.add_child(k.node())
	add_child(_cup)
	_cup.global_position = region.pt("SELA_DESK") + Vector3(-0.45, 1.06, -0.1)
