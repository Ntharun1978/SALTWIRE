class_name RegionBellwake
extends Region
## Bellwake: a raft of decks between hundreds of lashed boats, a bell tower and the road up to the sorting hall.
## The place is closed until Iri answers the whistle. The town itself hangs beside the region, like far ground does.

const PLANK: float = BoatKit.PLANK

var spec: Dictionary = BellwakePlan.spec()
var glow: BellGlow = BellGlow.new()
var paint: ShaderMaterial
var town: BellTown
var reveal: BellReveal
var market: BellMarket
var climb: BellClimb
var brace: BellBrace
var endings: BellEndings
var hearth: BellLamplight
## The sorting hall, once its script exists.
var hall: Node3D = null
## The great bell, which swings when it answers.
var bell: MeshInstance3D
var _turned: float = -99.0


func _init() -> void:
	area = "bellwake"


func ring_spec() -> Dictionary:
	return {
		"CABLE_RING_LOW": ["bridge", "bell", ""], "CABLE_RING_HIGH": ["bridge", "bell", ""],
		"BEAM_RING": ["shade", "bird", ""], "MIRROR_RING": ["shade", "bird", ""],
	}


func is_open() -> bool:
	return QuestBook.puzzle("bell_reply", false)


func set_awake(on: bool) -> void:
	super.set_awake(on and is_open())


func berth() -> Dictionary:
	return {"pos": enu(-9.0, -41, 0), "yaw": 0.0, "step": pt("DOCK")}


func turn_back(at: Vector3) -> Vector3:
	## The fog keeps everyone out until the whistle is answered.
	var away: Vector3 = Geo.flat(at - middle())
	if is_open() or away.length() > float(spec["veil_m"]):
		return Vector3.ZERO
	var now: float = float(SaveStore.state["playtime_s"])
	if now - _turned > 12.0:
		_turned = now
		Events.toast.emit(Data.text("veil_turn"))
	return away.normalized()


func music_level(at: Vector3) -> float:
	## The town's music stays behind on the landing. At the hall door only a sorting wheel is left.
	var door: float = Geo.flat_distance(at, pt("BF_PAD"))
	return 1.0 if at.y < 40.0 else smoothstep(4.0, 13.0, door)


func middle() -> Vector3:
	return enu(spec["centre"][0], spec["centre"][1], 0)


func outline() -> PackedVector3Array:
	var out: PackedVector3Array = []
	for i: int in 64:
		var a: float = TAU * i / 64.0
		out.append(middle() + Geo.to_world(cos(a), sin(a)) * BellwakePlan.edge(a))
	return out


func set_ending(ending: String) -> void:
	## "A" a private ferry, "B" an exchange barge at the northern buoy, "C" four carriers with lit boats, "" none.
	endings.show_only(ending)


func _layout() -> void:
	paint = glow.own("bell_town")
	town = BellTown.new()
	town.glow = glow
	get_parent().add_child(town)
	town.visible = is_open()
	_decks()
	_boat_walls()
	_tower_walls()


func _decks() -> void:
	## Rafts of planks on barrels. The boards run across each deck, so every street shows its direction.
	var k: MeshKit = MeshKit.new(11)
	k.jitter = 0.11
	var up: float = spec["deck_up"]
	for d: Array in spec["decks"]:
		var size: Vector2 = Vector2(d[2] - d[0], d[3] - d[1])
		var mid: Vector3 = enu((d[0] + d[2]) / 2.0, (d[1] + d[3]) / 2.0, up)
		solids.solid(mid - Vector3.UP * 1.3, Vector3(size.x, 2.6, size.y))
		# A fender of logs at the waterline: whoever falls in climbs out anywhere.
		solids.solid(Vector3(mid.x, -0.65, mid.z), Vector3(size.x + 1.2, 2.0, size.y + 1.2))
		k.push(Transform3D(Basis.IDENTITY, mid))
		for s: float in [-1.0, 1.0]:
			var x: float = s * (size.x / 2.0 + 0.3)
			var z: float = s * (size.y / 2.0 + 0.3)
			k.cyl(Vector3(x, -1.12, -size.y / 2.0 - 0.6), Vector3(x, -1.12, size.y / 2.0 + 0.6), 0.3, 0.3, Color(Art.c("bell_timber"), PLANK), 7)
			k.cyl(Vector3(-size.x / 2.0 - 0.6, -1.12, z), Vector3(size.x / 2.0 + 0.6, -1.12, z), 0.3, 0.3, Color(Art.c("bell_timber"), PLANK), 7)
		k.box(Vector3(0, -0.29, 0), Vector3(size.x, 0.5, size.y), Color(Art.c("bell_tar"), PLANK))
		var along: bool = size.y >= size.x
		var run: float = size.y if along else size.x
		var n: int = maxi(roundi(run / 0.72), 1)
		var across: float = size.x if along else size.y
		for i: int in n:
			_board(k, -run / 2.0 + (i + 0.5) * run / n, run / n - 0.06, across, along, i)
		for i: int in int(run / 4.0):
			for s: float in [-1.0, 1.0]:
				var q: float = -run / 2.0 + 2.0 + i * 4.0
				var side: Vector3 = Vector3(s * (size.x / 2.0 - 0.35), -1.15, q) if along else Vector3(q, -1.15, s * (size.y / 2.0 - 0.35))
				var axis: Vector3 = Vector3(0, 0, 0.62) if along else Vector3(0.62, 0, 0)
				k.cyl(side - axis, side + axis, 0.42, 0.42, Color(Art.c("bell_timber"), PLANK), 7)
		k.pop()
	var node: MeshInstance3D = k.node(paint, false)
	node.name = "Decks"
	add_child(node)


func _board(k: MeshKit, at: float, wide: float, across: float, along: bool, row: int) -> void:
	## One row of the deck, cut into lengths that never line up with the next row.
	var x: float = -across / 2.0
	var next: float = 2.0 + fmod(row * 2.7, 3.6)
	while x < across / 2.0 - 0.05:
		var end: float = minf(x + next, across / 2.0)
		var a: Vector2 = Vector2(x + 0.02, at - wide / 2.0)
		var b: Vector2 = Vector2(end - 0.02, at + wide / 2.0)
		var tone: Color = Color(Art.c("bell_deck"), PLANK).darkened(0.07 * (k.rng.randi() % 4))
		if along:
			k.quad(Vector3(a.x, 0, b.y), Vector3(b.x, 0, b.y), Vector3(b.x, 0, a.y), Vector3(a.x, 0, a.y), tone)
		else:
			k.quad(Vector3(a.y, 0, b.x), Vector3(b.y, 0, b.x), Vector3(b.y, 0, a.x), Vector3(a.y, 0, a.x), tone)
		x = end
		next = 4.2 + k.rng.randf() * 1.6


func _boat_walls() -> void:
	## Hulls can be climbed out of the water, houses are walls.
	for b: Dictionary in BellwakePlan.boats():
		var size: Array = BellwakePlan.SIZE[b["kind"]]
		var at: Transform3D = BellwakePlan.world_of(b)
		solids.solid(at * Vector3(0, -0.4, 0), Vector3(float(size[1]) * 0.9, 1.6, float(size[0]) * 0.92), at.basis)
		if size[2] > 0.0:
			var h: float = float(size[2])
			solids.solid(at * Vector3(0, 0.5 + h / 2.0, 0.9), Vector3(size[4], h, size[3]), at.basis, false)


func _tower_walls() -> void:
	var t: Array = spec["tower"]
	for e: float in [-1.0, 1.0]:
		for n: float in [-1.0, 1.0]:
			solids.solid(enu(t[0] + e * 11.8, t[1] + n * 11.8, 20), Vector3(4.6, 50, 4.6), Basis.IDENTITY, false)
	solids.pillar(enu(t[0], t[1], float(spec["bell_up"]) + 0.6), 12.0, float(spec["bell_r"]) * 0.7)
	solids.solid(enu(t[0], t[1], 49.8), Vector3(21.5, 12, 21.5), Basis.IDENTITY, false)


func _dress() -> void:
	market = BellMarket.new()
	brace = BellBrace.new()
	climb = BellClimb.new()
	endings = BellEndings.new()
	for part: Node3D in [market, brace, climb]:
		part.region = self
		add_child(part)
	endings.region = self
	get_parent().add_child(endings)
	_raise_tower()
	BellDressing.build(self)
	town.build()
	town.light_up()
	_hide_small_things_far_away()
	hearth = BellLamplight.new()
	hearth.region = self
	add_child(hearth)
	reveal = BellReveal.new()
	reveal.region = self
	get_parent().add_child(reveal)
	if ResourceLoader.exists("res://scripts/world/sorting_hall.gd"):
		hall = load("res://scripts/world/sorting_hall.gd").new()
		add_child(hall)
		hall.global_position = pt("BF_ARENA")


func _raise_tower() -> void:
	var foot: Vector3 = enu(spec["tower"][0], spec["tower"][1], 0)
	var tower: MeshInstance3D = BellTowerModel.tower().node(paint)
	town.add_child(tower)
	tower.global_position = foot
	bell = BellTowerModel.bell(spec["bell_r"]).node(paint)
	town.add_child(bell)
	bell.global_position = foot + Vector3.UP * (float(spec["bell_up"]) + float(spec["bell_r"]) * 2.0)
	var legs: MeshInstance3D = BellTowerModel.trestle(pt("BF_ARENA").y - 1.2).node(paint)
	town.add_child(legs)
	legs.global_position = Geo.flat(pt("BF_ARENA"))
	for i: int in 4:
		var a: float = PI / 2.0 * i
		town.lamp(foot + Vector3(cos(a) * 13.8, 43.2, sin(a) * 13.8), 4.5, i % 2 == 0)
		town.lamp(foot + Vector3(cos(a + PI / 4) * 16.4, 51.0, sin(a + PI / 4) * 16.4), 4.0, true)
	town.lamp(foot + Vector3.UP * 102.6, 9.0)
	town.lamp(foot + Vector3(0, 24.4, 0), 6.0, true)


func _hide_small_things_far_away() -> void:
	## Rings, ropes and winches are not seen from the harbour, but each would still cost a draw call.
	for n: Node in find_children("*", "MeshInstance3D", true, false):
		if n.mesh != null and n.mesh.get_aabb().get_longest_axis_size() < 7.0 and n.visibility_range_end == 0.0 and not market.is_ancestor_of(n):
			n.visibility_range_end = 85.0
