class_name BellMarket
extends Node3D
## The market raft: stalls, the bakery whose flue runs up the tower, the wall of counterfeit parcels,
## the sick bay, the envelope lamps and the people who live between them.

const PLANK: float = BoatKit.PLANK

var region: RegionBellwake
var people: Dictionary = {}
var _kit: MeshKit = MeshKit.new(23)
var _voices: float = 6.0
var _thin: float = 0.0
var _hum: float = 2.0
var _said: Dictionary = {}


func _ready() -> void:
	_pier()
	_bakery()
	_parcels()
	_sick_bay()
	_envelopes()
	_street_lamps()
	_people()
	add_child(_kit.node(region.paint))


func c(id: String, code: float = PLANK) -> Color:
	return Color(Art.c(id), code)


func at(e: float, n: float, up: float = 0.0) -> Vector3:
	return region.enu(e, n, float(region.spec["deck_up"]) + up)


func _pole_lamp(e: float, n: float, high: float = 3.2, warm: bool = false) -> void:
	_kit.cyl(at(e, n), at(e, n, high), 0.07, 0.05, c("bell_timber"), 6)
	_kit.beam(at(e, n, high - 0.1), at(e, n, high - 0.1) + Vector3(0.5, 0.12, 0), 0.06, 0.06, c("bell_timber"))
	region.town.lamp(at(e, n, high - 0.4) + Vector3(0.5, 0, 0), 2.0, warm, true)


func _string(a: Vector3, b: Vector3, n: int, sag: float) -> void:
	## A rope of paper lanterns across a street.
	var pts: PackedVector3Array = LinkStrip.arc(a, b, sag, n + 1)
	for i: int in n + 1:
		_kit.beam(pts[i], pts[i + 1], 0.03, 0.03, c("bell_tar"))
	for i: int in range(1, n + 1):
		region.town.lamp(pts[i] - Vector3.UP * 0.4, 1.25, i % 2 == 0, true)


func _pier() -> void:
	for n: float in [-46.8, -35.2]:
		for e: float in [-5.4, 5.4]:
			_kit.cyl(at(e, n, -2.6), at(e, n, 0.9), 0.2, 0.17, c("bell_timber"), 7)
			_kit.ring(at(e, n, 0.55), Vector3.UP, 0.22, 0.05, c("bell_canvas", 1.0), 10, 5)
	_pole_lamp(-5.2, -40.0, 3.4)
	_pole_lamp(4.4, -45.6, 3.4)
	# The town gate has no name on it. Three pipes, two short and one long, are sign enough.
	for s: float in [-1.0, 1.0]:
		_kit.box(at(s * 4.6, -33.0, 2.5), Vector3(0.46, 5.0, 0.46), c("bell_timber"))
		region.solids.solid(at(s * 4.6, -33.0, 2.5), Vector3(0.5, 5.0, 0.5), Basis.IDENTITY, false)
	_kit.box(at(0, -33.0, 5.1), Vector3(10.6, 0.4, 0.5), c("bell_timber"))
	_kit.sheet(at(-4.9, -33.0, 5.3), at(4.9, -33.0, 5.3), at(3.8, -33.0, 6.5), at(-3.8, -33.0, 6.5), Art.c("hull_lilac"))
	for i: int in 3:
		_kit.cyl(at(-0.7 + i * 0.7, -32.7, 4.9), at(-0.7 + i * 0.7, -32.7, 4.9 - [0.7, 0.9, 1.5][i]), 0.13, 0.13, c("brass", 0.5), 8)
	_string(at(-4.6, -33, 4.9), at(-20, -24, 5.2), 6, 0.05)
	_string(at(4.6, -33, 4.9), at(20, -24, 5.2), 6, 0.05)


func _bakery() -> void:
	## Two floors, a round oven and a baker on the roof. The striped flue climbs the tower and feeds the vents.
	var p: Vector3 = region.pt("BAKERY")
	_kit.at(p + Vector3(6.4, 0, -1.0))
	_kit.box(Vector3(0, 1.6, 0), Vector3(7.6, 3.2, 6.0), c("plaster_b", 0.6))
	_kit.box(Vector3(0, 3.3, 0), Vector3(8.4, 0.24, 6.8), c("wood_light"))
	_kit.box(Vector3(-3.84, 1.1, 0.6), Vector3(0.1, 2.2, 1.2), c("teal"))
	for x: float in [-2.2, 0.2, 2.6]:
		BoatKit.window(_kit, Vector3(x, 1.7, 3.0), Vector3.BACK, 1.3, 1.1)
	BoatKit.window(_kit, Vector3(-3.8, 1.9, -1.4), Vector3.LEFT, 1.2, 1.1)
	for s: float in [-1.0, 1.0]:
		_kit.beam(Vector3(-4.1, 4.2, s * 3.2), Vector3(4.1, 4.2, s * 3.2), 0.08, 0.08, c("bell_timber"))
		for x: float in [-4.1, 0.0, 4.1]:
			_kit.beam(Vector3(x, 3.4, s * 3.2), Vector3(x, 4.2, s * 3.2), 0.08, 0.08, c("bell_timber"))
	# Loaves on boards, and the horn she shouts through.
	for i: int in 8:
		_kit.ball(Vector3(-2.8 + (i % 4) * 0.6, 3.75, 1.6 + (i / 4) * 0.5), Vector3(0.24, 0.15, 0.17), Art.c("apricot").darkened(0.15), 7, 4)
	_kit.box(Vector3(-1.9, 3.52, 1.85), Vector3(2.6, 0.1, 1.3), c("wood"))
	_kit.pop()
	region.solids.solid(p + Vector3(6.4, 1.7, -1.0), Vector3(7.8, 3.5, 6.2), Basis.IDENTITY, false)
	region.town.lamp(p + Vector3(2.1, 2.7, 0.9), 2.6, true, true)
	region.town.lamp(p + Vector3(4.2, 4.6, 1.8), 2.4, true, true)
	# The flue: over the roofs, then up the east side of the tower.
	var pts: PackedVector3Array = [p + Vector3(8.6, 2.8, -2.6), p + Vector3(8.6, 6.2, -3.0), region.enu(28.8, 14, 9.0), region.enu(23.2, 46, 9.6), region.enu(21.7, 56, 11.0), region.enu(21.4, 58.6, 13.4)]
	_striped(pts, 0.46)
	_striped([region.enu(21.4, 58.6, 13.4), region.enu(21.4, 60.5, 15.6), region.enu(21.4, 70.0, 16.8), region.enu(21.2, 71.2, 17.6)], 0.4)


func _striped(path: PackedVector3Array, r: float) -> void:
	var curve: Curve3D = Curve3D.new()
	for q: Vector3 in path:
		curve.add_point(q)
	var n: int = maxi(int(curve.get_baked_length() / 1.3), 2)
	for i: int in n:
		var a: Vector3 = curve.sample_baked(curve.get_baked_length() * i / n)
		var b: Vector3 = curve.sample_baked(curve.get_baked_length() * (i + 1) / n)
		_kit.cyl(a, b, r, r, c("hull_cream" if i % 2 == 0 else "hull_rose", 1.0), 9)


func _parcels() -> void:
	## A windbreak of four hundred identical parcels, each with somebody's own handwriting on it.
	var k: MeshKit = MeshKit.new(77)
	k.box(Vector3.ZERO, Vector3(0.78, 0.5, 0.62), Color(1, 1, 1, 1))
	k.box(Vector3(0, 0, 0), Vector3(0.06, 0.52, 0.64), Color(0.55, 0.5, 0.52, 1))
	k.quad(Vector3(0.06, 0.02, 0.314), Vector3(0.32, 0.02, 0.314), Vector3(0.32, 0.18, 0.314), Vector3(0.06, 0.18, 0.314), Art.c("cream"))
	var items: Array = []
	var p: Vector3 = region.pt("PARCEL_WALL") + Vector3(0, 0, -1.7)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 400
	var kraft: Color = Art.c("apricot")
	var tones: Array[Color] = [kraft.darkened(0.38), kraft.darkened(0.30), kraft.darkened(0.46), Art.c("paper").darkened(0.25)]
	for row: int in 9:
		for col: int in 21:
			if row > 6 and (col * 7 + row * 3) % 5 < row - 6:
				continue
			var q: Vector3 = p + Vector3(-8.2 + col * 0.82 + (row % 2) * 0.3, 0.26 + row * 0.51, rng.randf_range(-0.06, 0.06))
			items.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.07, 0.07)), q), tones[rng.randi() % 4]])
	var m: MultiMeshInstance3D = BellTown.many(k.commit(region.paint), items)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	region.solids.solid(p + Vector3(0.2, 2.2, -0.27), Vector3(17.4, 4.4, 1.1), Basis.IDENTITY, false)
	region.town.lamp(p + Vector3(-5.5, 5.1, 0.6), 2.0, false, true)
	region.town.lamp(p + Vector3(5.8, 5.1, 0.6), 2.0, false, true)


func _sick_bay() -> void:
	## An awning on a coal barge, two cots and a table for bottles.
	var p: Vector3 = region.pt("NURSE")
	_kit.at(p + Vector3(2.6, 0, 0.2))
	for x: float in [-1.6, 2.4]:
		for z: float in [-1.6, 1.6]:
			_kit.beam(Vector3(x, 0, z), Vector3(x, 2.7, z), 0.1, 0.1, c("bell_timber"))
	_kit.sheet(Vector3(-1.9, 2.6, 1.9), Vector3(2.7, 2.6, 1.9), Vector3(2.7, 3.3, 0), Vector3(-1.9, 3.3, 0), Art.c("porcelain"))
	_kit.sheet(Vector3(-1.9, 3.3, 0), Vector3(2.7, 3.3, 0), Vector3(2.7, 2.6, -1.9), Vector3(-1.9, 2.6, -1.9), Art.c("porcelain"))
	_kit.box(Vector3(-0.2, 0.45, -1.1), Vector3(2.4, 0.9, 0.7), c("wood_light"))
	for i: int in 9:
		_kit.cyl(Vector3(-1.2 + i * 0.25, 0.9, -1.1), Vector3(-1.2 + i * 0.25, 1.12 + 0.05 * (i % 3), -1.1), 0.07, 0.05, Art.c("glass_cup") if i % 2 else Art.c("teal"), 6)
	_kit.box(Vector3(1.5, 0.4, 0.8), Vector3(1.9, 0.2, 0.8), Art.c("cream"))
	_kit.box(Vector3(2.2, 0.56, 0.8), Vector3(0.4, 0.14, 0.6), Art.c("porcelain"))
	_kit.pop()
	region.solids.solid(p + Vector3(2.4, 0.5, -0.9), Vector3(2.4, 1.0, 0.7))
	region.town.lamp(p + Vector3(1.6, 2.4, 1.2), 2.4, false, true)


func _envelopes() -> void:
	## Lamps folded from letters nobody wrote.
	var p: Vector3 = region.pt("CHILDREN")
	for i: int in 26:
		var a: float = i * 2.4
		var r: float = 1.2 + 0.36 * i / 2.0
		var q: Vector3 = p + Vector3(cos(a) * minf(r, 2.5), 0, sin(a) * r)
		_envelope(q + Vector3.UP * 0.18, a)
		if i % 2 == 0:
			region.town.lamp(q + Vector3.UP * 0.3, 0.8, i % 4 == 0)
	# Some already float up on threads.
	for i: int in 14:
		var q: Vector3 = p + Vector3(-1.6 + (i % 4) * 1.1, 2.2 + i * 0.42, 3.0 - i * 0.55)
		_envelope(q, i * 1.3)
		_kit.beam(q - Vector3.UP * 0.2, Vector3(q.x, p.y, q.z), 0.012, 0.012, c("bell_canvas", 1.0))
		region.town.lamp(q, 1.0, i % 3 == 0)


func _envelope(q: Vector3, a: float) -> void:
	_kit.at(q, a)
	_kit.box(Vector3.ZERO, Vector3(0.36, 0.26, 0.2), Color(Art.c("bell_hearth"), 0.2), null, 0.8)
	_kit.tri(Vector3(-0.18, 0.13, 0.105), Vector3(0, -0.02, 0.115), Vector3(0.18, 0.13, 0.105), Art.c("paper"))
	_kit.pop()


func _street_lamps() -> void:
	for i: int in 6:
		_string(at(-3.6, 0.5 + i * 6.4, 4.6), at(3.6, 2.5 + i * 6.4, 4.8), 4, 0.07)
	for i: int in 3:
		_string(at(-19, -8 - i * 9.0, 5.4), at(19, -10 - i * 8.0, 5.4), 12, 0.035)
	for q: Array in [[-19, -8], [19, -10], [-19, -17], [19, -18], [-19, -26], [19, -26]]:
		_kit.cyl(at(q[0], q[1]), at(q[0], q[1], 5.5), 0.1, 0.07, c("bell_timber"), 6)
		region.solids.pillar(at(q[0], q[1]), 5.0, 0.14)


# People

func _people() -> void:
	_add("Nurse", region.pt("NURSE"), PI * 0.8, "work")
	_add("Baker", region.pt("BAKERY") + Vector3(3.2, 3.42, 0.4), PI / 2.0, "wave")
	_add("Net mender", at(-1.0, -36.4), PI, "idle")
	_add("Festival child", region.pt("CHILDREN") + Vector3(0.6, 0, 0.5), -0.6, "sit")
	_add("Child 2", region.pt("CHILDREN") + Vector3(-1.0, 0, -0.9), 2.0, "sit")
	_add("Child 3", region.pt("CHILDREN") + Vector3(0.9, 0, -1.6), 2.8, "work")
	_add("Sailor", at(-9.8, -7.6), PI, "work")
	_add("Sailor 2", at(-14.4, -26.6), 0.4, "talk")
	_add("Stallholder", at(-7.4, -27.0), -PI / 2.0, "work")
	_add("Stallholder 2", at(-7.4, -14.6), -PI / 2.0, "wave")
	_add("Stallholder 3", at(7.6, -27.4), PI / 2.0, "work")
	_add("Neighbour", at(14.6, -14.6), 0.0, "sit")
	_add("Neighbour 2", at(13.4, -12.6), -PI / 2.0, "sit")
	_add("Neighbour 3", at(-13.0, -25.8), 2.4, "talk")
	_add("Porter", at(-17.0, -14.0), 0.0)
	_add("Porter 2", at(0.8, 30.0), 0.0)
	_loop(people["Porter"], [at(-17, -14), at(-4, -26), at(0, -14), at(0, 10), at(0, 30), at(0, 10), at(0, -14)])
	_loop(people["Porter 2"], [at(0.8, 30), at(1, 41), at(-20, 42), at(-31, 34), at(-31, 14), at(-31, 34), at(-20, 42), at(1, 41)])


func _thin_out() -> void:
	## People cost a draw call each, and one more for their shadow. Far ones are not worth either.
	var eye: Vector3 = App.world.player.global_position
	for n: Node in get_tree().get_nodes_in_group("people"):
		if not (n is Npc and region.is_ancestor_of(n)):
			continue
		var d: float = n.global_position.distance_to(eye)
		n.model.visible = d < 48.0
		for m: Node in n.model.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d < 11.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add(who: String, where: Vector3, yaw: float, clip: String = "idle") -> void:
	var n: Npc = Npc.make(who, where, yaw, clip)
	people[who] = n
	add_child(n)
	if clip == "sit":
		var high: float = 0.3 if "hild" in who else 0.44
		_kit.box(where + Vector3.UP * high / 2.0, Vector3(0.46, high, 0.46), c("wood"))


func _loop(n: Npc, way: Array) -> void:
	n.walk(way, 1.5)
	n.arrived.connect(func() -> void: n.walk(way, 1.5))


func _process(delta: float) -> void:
	## Community voices replace the sorting rhythm. One line at a time, only near the person.
	_thin -= delta
	if _thin <= 0.0:
		_thin = 0.5
		_thin_out()
		_hum -= 0.5
		if _hum <= 0.0 and App.world.player.global_position.distance_to(at(0, -18)) < 24.0:
			_hum = 45.0
			Audio.play("crowd_murmur", at(-6, -20))
	_voices -= delta
	if _voices > 0.0 or Dialogue.current != "" or not App.world.player.is_settled():
		return
	_voices = 1.0
	var spots: Dictionary = {
		"PIER": region.pt("DOCK"), "BAKERY": region.pt("BAKERY"), "NURSE": region.pt("NURSE"), "CHILDREN": region.pt("CHILDREN"),
		"WALL": region.pt("PARCEL_WALL"), "STREET": at(0, 14), "TEO": region.pt("TEO"),
	}
	for id: String in spots:
		var lines: Array = Data.file("strings")["voices"][id]
		var said: int = _said.get(id, 0)
		if said < lines.size() and App.world.player.global_position.distance_to(spots[id]) < 11.0:
			if id == "TEO" and not QuestBook.is_done("Q_42"):
				continue
			_said[id] = said + 1
			_voices = 16.0
			Events.toast.emit(lines[said])
			return
