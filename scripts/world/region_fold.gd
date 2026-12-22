class_name RegionFold
extends Region
## The Fold: the landing, two ways up the cliff, the bandstand, the wind organs, the horn and the amphitheatre.

const BRIDGE_WIDE: float = 5.0
const PARAPET_GAPS: Array = [[0.28, 0.37], [0.63, 0.72]]

var sound_gate: FoldGate
var organ_gate: FoldGate
var stair: BellStair
var bridge_gust: GustLane
var stage: BandStage
var bowl: RayBowl
var dressing: FoldDressing
var restored: bool = false


func _init() -> void:
	area = "fold"


func ring_spec() -> Dictionary:
	return {
		"PRACTICE_HORN": ["signal", "bell", ""], "PRACTICE_WOOL": ["signal", "bell", ""],
		"HORN_RING": ["signal", "bell", ""], "WOOL_RING": ["signal", "bell", ""],
		"SHORT_TOP": ["bridge", "ring", "BR_C_SHORTCUT"], "SHORT_LOW": ["bridge", "ring", "BR_C_SHORTCUT"],
	}


func site(id: String) -> Vector3:
	return Terrain.site(id, "fold")


func berth() -> Dictionary:
	return {"pos": enu(-203.5, 137.5, 0), "yaw": deg_to_rad(45), "step": enu(-199.0, 133.6, 1.0)}


func _layout() -> void:
	var wood: Color = Art.c("wood_light")
	solids.plank(enu(-188.5, 124.0, 1.9), enu(-192, 127, 1.02), 4.0, wood)
	solids.plank(enu(-192, 127, 1.0), enu(-200.5, 135, 1.0), 4.0, wood, 0.5)
	_build_bridge()
	var ahead: float = Geo.yaw_to(enu(-76, 20, 0), enu(-62, 12, 0))
	sound_gate = FoldGate.make(solids, site("SOUND_GATE"), ahead, 7.0, QuestBook.is_done("Q_C1"))
	add_child(sound_gate)
	organ_gate = FoldGate.make(solids, site("ORGAN_GATE"), Geo.yaw_to(enu(32, -33.5, 0), enu(54, -43.5, 0)), 4.0, QuestBook.puzzle("organ_solved", false))
	add_child(organ_gate)
	stair = BellStair.make(enu(-9.4, -10.7, 16), enu(6.0, -19.9, 26), pt("BELL_HOOK"), QuestBook.is_done("B_MC"))
	add_child(stair)
	# Ladders back up for anyone who steps off a cliff.
	_ladder("LADDER_B", Vector2(-38, 6))
	_ladder("LADDER_H", Vector2(64, -48))
	_build_balcony()
	FoldProps.arch(self, pt("DISC_CLIFF_ARCH"))
	stage = BandStage.new()
	stage.region = self
	add_child(stage)
	bowl = RayBowl.new()
	bowl.region = self
	add_child(bowl)


func _ladder(id: String, middle: Vector2) -> void:
	var top: Vector3 = site(id)
	var out: Vector3 = Geo.flat(top - enu(middle.x, middle.y, 0)).normalized()
	var foot: Vector3 = Vector3(top.x, terrain.height_at(top), top.z)
	add_child(Ladder.make(foot, top.y - foot.y, out))
	solids.plank(top - out * 0.45, top - out * 5.6, 2.6, Art.c("wood"))


func bridge_ends() -> Array[Vector3]:
	var a: Vector3 = pt("BRIDGE_N")
	var b: Vector3 = pt("BRIDGE_S")
	var dir: Vector3 = Geo.flat(b - a).normalized()
	return [a + dir * 6.5, b]


func bridge_point(along: float, across: float) -> Vector3:
	## `along` runs from 0 in the north to 1. Negative `across` is the windward side with the parapet.
	var ends: Array[Vector3] = bridge_ends()
	var dir: Vector3 = Geo.flat(ends[1] - ends[0]).normalized()
	return ends[0].lerp(ends[1], along) + dir.cross(Vector3.UP) * -across


func behind_parapet(at: Vector3) -> bool:
	var ends: Array[Vector3] = bridge_ends()
	var line: Vector3 = Geo.flat(ends[1] - ends[0])
	var off: Vector3 = Geo.flat(at - ends[0])
	var along: float = off.dot(line) / line.length_squared()
	var across: float = off.dot(line.normalized().cross(Vector3.UP)) * -1.0
	for gap: Array in PARAPET_GAPS:
		if along > gap[0] and along < gap[1]:
			return false
	return across < -0.55 and along > -0.02 and along < 1.02


func _build_bridge() -> void:
	var ends: Array[Vector3] = bridge_ends()
	var dir: Vector3 = (ends[1] - ends[0]).normalized()
	solids.plank(ends[0] - dir * 1.0, ends[1] + dir * 1.0, BRIDGE_WIDE, Art.c("wood"), 0.4)
	var turn: Basis = Basis.looking_at(dir)
	var length: float = ends[0].distance_to(ends[1])
	var from: float = 0.0
	for gap: Array in PARAPET_GAPS + [[1.0, 1.0]]:
		var mid: Vector3 = bridge_point((from + gap[0]) / 2.0, -BRIDGE_WIDE / 2.0 + 0.2) + Vector3.UP * 0.5
		var size: Vector3 = Vector3(0.4, 1.0, length * (gap[0] - from))
		solids.kit.push(Transform3D(turn, mid))
		solids.kit.box(Vector3.ZERO, size, Art.c("fold_paper"), Art.c("fold_plum"))
		solids.kit.pop()
		solids.solid(mid, size, turn, false)
		from = gap[1]
	bridge_gust = GustLane.make(length, BRIDGE_WIDE + 1.6, Callable(), behind_parapet)
	add_child(bridge_gust)
	bridge_gust.global_position = (ends[0] + ends[1]) / 2.0
	# The wind crosses from the parapet side.
	var side: Vector3 = bridge_point(0.5, 1.0) - bridge_point(0.5, 0.0)
	bridge_gust.rotation = Basis.looking_at(side, turn.y).get_euler()
	for x: float in [-0.48, -0.16, 0.16, 0.48]:
		bridge_gust.add_sock(Vector3(length * x, 0, BRIDGE_WIDE / 2.0 + 0.25), 3.4)


func _build_balcony() -> void:
	var top: Vector3 = pt("BALCONY")
	var foot: Vector3 = site("BALCONY_FOOT")
	var dir: Vector3 = Geo.flat(top - foot).normalized()
	solids.plank(foot - dir * 0.6, top - dir * 3.0, 2.6, Art.c("wood_light"), 0.3)
	solids.block(top - Vector3.UP * 0.25, Vector3(7, 0.5, 7), Art.c("wood"), Geo.yaw_to(foot, top), true, Art.c("wood_light"))
	for x: float in [-2.8, 2.8]:
		for z: float in [-2.8, 2.8]:
			var p: Vector3 = top + Basis(Vector3.UP, Geo.yaw_to(foot, top)) * Vector3(x, 0, z)
			solids.kit.cyl(Vector3(p.x, terrain.height_at(p) - 0.5, p.z), p, 0.22, 0.18, Art.c("fold_plum"), 7)


func set_restored(on: bool) -> void:
	restored = on
	dressing.set_restored(on)


func _dress() -> void:
	dressing = FoldDressing.new()
	dressing.region = self
	add_child(dressing)
	terrain.add_child(FoldLandmark.make(self))
