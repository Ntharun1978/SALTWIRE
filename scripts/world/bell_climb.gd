class_name BellClimb
extends Node3D
## The climb from the market to the hall: Rootline, two heat vents, a glide under the bell, the bell rope and the
## searchlight. Every action ends on a ledge. Nothing here can hurt Iri, and two misses bring help.

const PLANK: float = BoatKit.PLANK
## Where help is offered, by the ledge Iri is trying to leave.
const LADDERS: Array[int] = [1, 2]

var region: RegionBellwake
var ledges: Array = []
## Highest ledge reached, counted from 1. 7 is the landing at the hall.
var best: int = 0
## Failed tries since the last new ledge.
var misses: int = 0
var eye: BellEye
var riding: bool = false
var _here: int = 0
var _left: int = 0
var _jumped: bool = false
var _help: Array[Node3D] = [null, null]
var _preview: MultiMeshInstance3D
var _lift: Node3D
var _rope: Node3D
var _kit: MeshKit = MeshKit.new(43)


func _ready() -> void:
	ledges = region.spec["ledges"]
	best = int(QuestBook.puzzle("bell_ledge", 0))
	for l: Dictionary in ledges:
		_ledge(l)
	_vents()
	_net()
	_gallery()
	_landing()
	add_child(_kit.node(region.paint))
	_make_help()
	_make_rope()
	_make_lift()
	eye = BellEye.new()
	eye.region = region
	eye.climb = self
	add_child(eye)
	_show_help()


func top_of(i: int) -> Vector3:
	## The place where Iri stands on ledge `i`, counted from 1.
	if i >= ledges.size():
		return region.pt("POST_E1") + Vector3(-2.0, 0, 1.5)
	return region.pt(ledges[i - 1]["id"])


func ledge_at(at: Vector3) -> int:
	for i: int in ledges.size():
		var r: Array = ledges[i]["rect"]
		var p: Vector3 = Geo.from_world(at - Data.origin("bellwake"))
		if p.x > r[0] - 0.3 and p.x < r[2] + 0.3 and p.y > r[1] - 0.3 and p.y < r[3] + 0.3 and absf(p.z - float(ledges[i]["up"])) < 0.6:
			return i + 1
	return 0


# Progress, misses and help

func _physics_process(_delta: float) -> void:
	var p: Player = App.world.player
	if not QuestBook.is_done("Q_42") or riding:
		return
	if p.state in [Player.State.AIR, Player.State.GLIDE]:
		if _here > 0 and not _jumped:
			_jumped = p.velocity.y > 1.0 or p.global_position.y < float(ledges[_here - 1]["up"]) - 1.0
			_left = _here
	elif p.is_on_floor() and p.state == Player.State.GROUND:
		_here = ledge_at(p.global_position)
		if _here > best:
			_reach(_here)
		elif _jumped and _left == best:
			_missed()
		_jumped = false


func _reach(i: int) -> void:
	best = i
	misses = 0
	QuestBook.set_puzzle("bell_ledge", i)
	QuestBook.set_puzzle("bell_misses", 0, false)
	App.world.safe_autosave()
	Dialogue.request(["Q43_CABLE", "Q43_FLUE", "Q43_BELL", "Q43_ROPE", "Q43_LAMP", "", "Q43_TOP"][i - 1])
	_show_help()


func _missed() -> void:
	## Hopping about on the ledge is not a try. A jump over the vent or a fall is.
	var on_vent: bool = App.world.player.air.draft_here("heat") != null
	if _here == _left and not on_vent:
		return
	count_miss()


func count_miss() -> void:
	misses += 1
	QuestBook.set_puzzle("bell_misses", misses)
	if misses == int(region.spec["help_after"]):
		if best in LADDERS:
			Events.toast.emit(Data.text("help_ladder"))
		elif best == 5:
			Events.toast.emit(Data.text("help_sail"))
	_show_help()


func helped(i: int) -> bool:
	## Help stays once it was offered, also after a relaunch.
	return best == i and maxi(misses, int(QuestBook.puzzle("bell_misses", 0))) >= int(region.spec["help_after"]) or QuestBook.puzzle("bell_help_%d" % i, false)


func _show_help() -> void:
	misses = int(QuestBook.puzzle("bell_misses", 0))
	for i: int in [1, 2, 3, 5]:
		if helped(i) and not QuestBook.puzzle("bell_help_%d" % i, false):
			QuestBook.set_puzzle("bell_help_%d" % i, true)
	for i: int in LADDERS:
		_help[i - 1].visible = helped(i)
	_preview.visible = helped(3)


func _make_help() -> void:
	var a: Ladder = Ladder.make(region.enu(19.4, 61.95, 14), 4.2, Vector3.BACK)
	var b: Ladder = Ladder.make(region.enu(15.8, 68.05, 18.2), 4.2, Vector3.FORWARD)
	for l: Ladder in [a, b]:
		add_child(l)
	_help = [a, b]
	# The way across, one paper lantern per half second of flight.
	var quad: MeshKit = MeshKit.new(1)
	quad.ball(Vector3.ZERO, Vector3(0.11, 0.11, 0.11), Color(Art.c("bell_lantern"), BoatKit.GLASS), 7, 5)
	var items: Array = []
	for i: int in 13:
		var t: float = i / 12.0
		var up: float = 22.4 + 1.5 + 0.9 * sin(minf(t * 4.0, 1.0) * PI) - 3.7 * t
		items.append([Transform3D(Basis.IDENTITY, region.enu(lerpf(9.0, -11.0, t), 62, up)), Color.WHITE])
	_preview = BellTown.many(quad.commit(region.paint), items)
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_preview)


# Ledges

func c(id: String, code: float = PLANK) -> Color:
	return Color(Art.c(id), code)


func _ledge(l: Dictionary) -> void:
	## A timber gallery on brackets. The open sides have a pale edge, the closed ones a rail.
	var r: Array = l["rect"]
	var size: Vector2 = Vector2(r[2] - r[0], r[3] - r[1])
	var mid: Vector3 = region.enu((r[0] + r[2]) / 2.0, (r[1] + r[3]) / 2.0, l["up"])
	region.solids.solid(mid - Vector3.UP * 0.25, Vector3(size.x, 0.5, size.y))
	_kit.push(Transform3D(Basis.IDENTITY, mid))
	var n: int = roundi(size.y / 0.6)
	for i: int in n:
		_kit.box(Vector3(0, -0.07, -size.y / 2.0 + (i + 0.5) * size.y / n), Vector3(size.x, 0.14, size.y / n - 0.05), c("bell_deck").darkened(0.05 * (i % 3)))
	for x: float in [-1.0, 0.0, 1.0]:
		_kit.box(Vector3(x * (size.x / 2.0 - 0.3), -0.32, 0), Vector3(0.34, 0.36, size.y), c("bell_timber"))
	var h: Vector3 = Vector3(size.x / 2.0, 0, size.y / 2.0)
	var sides: Dictionary = {"e": [Vector3(h.x, 0, h.z), Vector3(h.x, 0, -h.z)], "w": [Vector3(-h.x, 0, -h.z), Vector3(-h.x, 0, h.z)], "n": [Vector3(h.x, 0, -h.z), Vector3(-h.x, 0, -h.z)], "s": [Vector3(-h.x, 0, h.z), Vector3(h.x, 0, h.z)]}
	for s: String in sides:
		if s in l["rails"]:
			_rail(sides[s][0], sides[s][1], mid)
		else:
			_kit.beam(sides[s][0], sides[s][1], 0.16, 0.2, c("hull_cream"))
	_kit.pop()
	# Struts lean back to the tower.
	var tower: Vector3 = region.enu(region.spec["tower"][0], region.spec["tower"][1], float(l["up"]))
	for x: float in [-1.0, 1.0]:
		var from: Vector3 = mid + Vector3(x * (h.x - 0.6), -0.4, 0)
		var to: Vector3 = Geo.flat(tower - mid)
		if l["id"] != "LANDING":
			_kit.beam(from, mid + to.limit_length(minf(h.x, 5.0)) + Vector3(0, -5.4, x * 2.0), 0.3, 0.3, c("bell_timber"))
	var lamp: Vector3 = mid + Vector3(h.x - 0.4 if mid.x > 0.0 else -h.x + 0.4, 2.3, h.z - 0.4)
	_kit.beam(lamp - Vector3.UP * 2.3, lamp + Vector3.UP * 0.3, 0.09, 0.09, c("bell_timber"))
	region.town.lamp(lamp, 2.0, false, true)


func _rail(a: Vector3, b: Vector3, off: Vector3, high: float = 1.0, wall: bool = true) -> void:
	for y: float in [high, high * 0.55]:
		_kit.beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.09, 0.09, c("bell_timber"))
	var n: int = maxi(int(a.distance_to(b) / 2.0), 1)
	for i: int in n + 1:
		var q: Vector3 = a.lerp(b, float(i) / n)
		_kit.beam(q, q + Vector3.UP * (high + 0.1), 0.1, 0.1, c("bell_timber"))
	if wall:
		region.solids.solid(off + (a + b) / 2.0 + Vector3.UP * high / 2.0, Vector3(0.12, high, a.distance_to(b)), Basis.looking_at((b - a).normalized()), false)


func _vents() -> void:
	for v: Array in region.spec["vents"]:
		var at: Vector3 = region.enu(v[0], v[1], v[2])
		var u: Updraft = Updraft.make("heat", region.spec["vent_r"])
		add_child(u)
		u.global_position = at
		_kit.at(at)
		for i: int in 3:
			_kit.lathe([Vector2(1.72 - i * 0.5, 0.0), Vector2(1.72 - i * 0.5, 0.06), Vector2(1.46 - i * 0.5, 0.07), Vector2(1.46 - i * 0.5, 0.0)], 22, [c("hull_rose" if i % 2 == 0 else "hull_cream", 1.0)], false)
		_kit.pop()


func _net() -> void:
	## Teo's net. It gives a little, and a ladder leads back to the ledge.
	var n: Array = region.spec["net"]
	var a: Vector3 = region.enu(n[0] - 0.9, n[1], n[4])
	var b: Vector3 = region.enu(n[2] + 0.9, n[3], n[4])
	region.solids.solid((a + b) / 2.0 - Vector3.UP * 0.2, Vector3(b.x - a.x, 0.4, a.z - b.z))
	var rope: Color = c("bell_canvas", 1.0)
	var nx: int = 15
	for i: int in nx + 1:
		var t: float = float(i) / nx
		var x: float = lerpf(a.x, b.x, t)
		var z: float = lerpf(a.z, b.z, t)
		_kit.beam(Vector3(x, a.y - 0.05, a.z), Vector3(x, a.y - 0.05, b.z), 0.05, 0.05, rope)
		_kit.beam(Vector3(a.x, a.y - 0.03, z), Vector3(b.x, a.y - 0.03, z), 0.05, 0.05, rope)
	for e: float in [a.x, b.x]:
		_kit.cyl(Vector3(e, a.y, a.z), Vector3(e, a.y, b.z), 0.15, 0.15, c("bell_timber"), 7)
	for z: float in [a.z, b.z]:
		_kit.cyl(Vector3(a.x, a.y, z), Vector3(b.x, a.y, z), 0.15, 0.15, c("bell_timber"), 7)
	add_child(Ladder.make(region.enu(8.45, 65.5, n[4]), 22.4 - float(n[4]), Vector3.LEFT))
	add_child(Ladder.make(region.enu(-9.0, 69.4, 1.2), float(n[4]) - 1.2, Vector3.LEFT))


func _gallery() -> void:
	## A sloping bridge along the north face, in full view of the lamp.
	var a: Vector3 = region.enu(-9.6, 80, 34)
	var b: Vector3 = region.enu(9.6, 80, 40.6)
	var wide: float = region.spec["gallery_w"]
	region.solids.solid((a + b) / 2.0 - Basis.looking_at((b - a).normalized()).y * 0.2, Vector3(wide, 0.4, a.distance_to(b) + 0.4), Basis.looking_at((b - a).normalized()), false)
	var n: int = 32
	for i: int in n:
		var q: Vector3 = a.lerp(b, (i + 0.5) / n)
		_kit.push(Transform3D(Basis.looking_at((b - a).normalized()), q))
		_kit.box(Vector3(0, -0.07, 0), Vector3(wide, 0.14, a.distance_to(b) / n - 0.06), c("bell_deck").lightened(0.05 * (i % 2)))
		_kit.pop()
	for s: float in [-1.0, 1.0]:
		var side: Vector3 = Vector3(0, 0, s * wide / 2.0)
		_rail(a + side, b + side, Vector3.ZERO, 0.9)
	for i: int in 3:
		var q: Vector3 = a.lerp(b, 0.2 + i * 0.3)
		_kit.beam(q - Vector3.UP * 0.2, q + Vector3(0, -4.0, 4.6), 0.28, 0.28, c("bell_timber"))
	var r: Array = region.spec["ramp"]
	var lo: Vector3 = region.enu(r[0], r[1], r[2])
	var hi: Vector3 = region.enu(r[3], r[4], r[5])
	var turn: Basis = Basis.looking_at((hi - lo).normalized())
	region.solids.solid((lo + hi) / 2.0 - turn.y * 0.2, Vector3(r[6], 0.4, lo.distance_to(hi) + 0.1), turn, false)
	for i: int in 18:
		_kit.push(Transform3D(turn, lo.lerp(hi, (i + 0.5) / 18.0)))
		_kit.box(Vector3(0, -0.07, 0), Vector3(r[6], 0.14, lo.distance_to(hi) / 18.0 - 0.06), c("bell_deck").darkened(0.05 * (i % 2)))
		_kit.pop()
	for s: float in [-1.0, 1.0]:
		var side: Vector3 = Vector3(s * float(r[6]) / 2.0, 0, 0)
		_rail(lo + side, hi + side, Vector3.ZERO)


func _landing() -> void:
	## The last ledge, outside the hall, and the walkway to its door.
	var w: Array = region.spec["walkway"]
	var mid: Vector3 = region.enu((w[0] + w[2]) / 2.0, (w[1] + w[3]) / 2.0, w[4])
	var size: Vector2 = Vector2(w[2] - w[0], w[3] - w[1])
	region.solids.solid(mid - Vector3.UP * 0.2, Vector3(size.x, 0.4, size.y), Basis.IDENTITY, false)
	for i: int in 14:
		_kit.box(mid + Vector3(0, -0.08, size.y / 2.0 - (i + 0.5) * size.y / 14.0), Vector3(size.x, 0.14, size.y / 14.0 - 0.05), c("bell_deck"))
	for s: float in [-1.0, 1.0]:
		_rail(mid + Vector3(s * size.x / 2.0, 0, size.y / 2.0), mid + Vector3(s * size.x / 2.0, 0, -size.y / 2.0), Vector3.ZERO)
	# Tall posts carry the landing down to the sea.
	for e: float in [-13.0, 0.0, 13.0, 29.0]:
		_kit.beam(region.enu(e, 99, -4), region.enu(e, 99, 45.6), 1.1, 1.1, c("bell_timber"))
	for i: int in 3:
		var x: float = [-13.0, 0.0, 13.0][i]
		var y: float = [0.0, 13.0, 29.0][i]
		for up: float in [4.0, 24.0]:
			_kit.beam(region.enu(x, 99, up), region.enu(y, 99, up + 19.0), 0.36, 0.36, c("bell_tar"))
	for e: float in [-13.4, 12.0]:
		_rail(region.enu(e, 104, 46), region.enu(-3.1 if e < 0.0 else 29.8, 104, 46), Vector3.ZERO)
	_rail(region.enu(-13.8, 94, 46), region.enu(12.8, 94, 46), Vector3.ZERO)
	_rail(region.enu(17.2, 94, 46), region.enu(24.4, 94, 46), Vector3.ZERO)
	_rail(region.enu(3.1, 104, 46), region.enu(12.0, 104, 46), Vector3.ZERO)


# The bell rope and the lift

func _make_rope() -> void:
	_rope = Node3D.new()
	add_child(_rope)
	var foot: Vector3 = rope_foot()
	var k: MeshKit = MeshKit.new(3)
	k.cyl(foot + Vector3.UP * 0.4, Vector3(foot.x, region.enu(0, 0, 42.4).y, foot.z), 0.07, 0.07, c("bell_canvas", 1.0), 7)
	k.lathe([Vector2(0.09, 0.0), Vector2(0.17, 0.25), Vector2(0.17, 1.0), Vector2(0.08, 1.2)], 9, [c("hull_rose", 1.0)], true)
	_rope.add_child(k.node(region.paint))
	_rope.get_child(0).position = Vector3.ZERO
	var pull: Interactable = Interactable.make("step_hold_on", 2.4, _ride_rope, func() -> bool: return QuestBook.is_done("Q_42") and not riding)
	pull.priority = 1
	add_child(pull)
	pull.global_position = foot


func rope_foot() -> Vector3:
	return region.enu(-15.5, 66.0, 18.5)


func _ride_rope() -> void:
	## Six people below walk away with the other end, and the bell says so to the whole town.
	riding = true
	region.reveal.ring_bell()
	var a: Vector3 = App.world.player.global_position
	var top: Vector3 = top_of(5)
	await App.world.player.ride([a, rope_foot() + Vector3.UP * 1.2, Vector3(rope_foot().x, top.y + 1.4, rope_foot().z), top + Vector3.UP * 0.15] as Array[Vector3], 4.6)
	riding = false


func haul() -> void:
	## The rope crew brings Iri back to the highest ledge she has reached.
	riding = true
	Audio.play("bridge_cross", App.world.player.global_position, 0.8)
	var a: Vector3 = App.world.player.global_position
	var top: Vector3 = top_of(best)
	var side: Vector3 = region.enu(24.5, 58, 0)
	await App.world.player.ride([a, Vector3(side.x, a.y + 3.0, side.z), Vector3(side.x, top.y + 2.0, side.z), top + Vector3.UP * 0.15] as Array[Vector3], clampf(top.y / 7.0, 2.0, 5.5))
	riding = false


func _make_lift() -> void:
	## A rowing boat on a cable. Once lowered it runs both ways for good.
	var top: Vector3 = region.pt("LIFT_TOP")
	var low: Vector3 = region.pt("LIFT_LOW")
	_lift = Node3D.new()
	var k: MeshKit = BoatKit.mesh(BellwakePlan.Kind.ROW)
	for z: float in [-1.5, 1.5]:
		for x: float in [-0.7, 0.7]:
			k.beam(Vector3(x, 0.7, z), Vector3(0, 3.4, 0), 0.05, 0.05, c("bell_canvas", 1.0))
	k.lathe([Vector2(0.16, 3.3), Vector2(0.36, 3.5), Vector2(0.16, 3.7)], 10, [c("brass", 0.5)], true)
	k.ball(Vector3(0, 1.5, -2.0), Vector3(0.2, 0.24, 0.2), Color(Art.c("bell_lantern"), BoatKit.GLASS), 8, 5)
	_lift.add_child(k.node(region.paint))
	add_child(_lift)
	_lift.rotation.y = 0.0
	var cable: MeshKit = MeshKit.new(3)
	cable.tube(PackedVector3Array([low + Vector3.UP * 5.2, top + Vector3.UP * 3.6]), [0.05], 5, [c("bell_tar", 1.0)])
	for p: Array in [[low, 5.4], [top, 3.8]]:
		for x: float in [-1.7, 1.7]:
			cable.beam(p[0] + Vector3(x, 0, 0), p[0] + Vector3(x * 0.2, p[1], 0), 0.2, 0.2, c("bell_timber"))
		cable.ring(p[0] + Vector3.UP * p[1], Vector3.RIGHT, 0.5, 0.08, c("brass", 0.5), 14, 5)
	add_child(cable.node(region.paint))
	region.town.lamp(low + Vector3(0, 4.6, 0), 2.4)
	region.town.lamp(top + Vector3(0, 3.0, 0), 2.4)
	_park_lift()
	for up: bool in [true, false]:
		var ride: Interactable = Interactable.make("step_ride", 2.6, _ride_lift.bind(up), func() -> bool: return lift_runs() and not riding)
		ride.priority = 1
		add_child(ride)
		ride.global_position = top if up else low
	var lower: Interactable = Interactable.make("step_lower", 2.6, _lower_lift, func() -> bool: return not lift_runs() and not riding)
	lower.priority = 1
	add_child(lower)
	lower.global_position = top


func lift_runs() -> bool:
	return QuestBook.puzzle("bell_lift", false)


func _park_lift() -> void:
	_lift.global_position = region.pt("LIFT_TOP") + Vector3(0, 0.35, 0) if not lift_runs() else region.pt("LIFT_LOW") + Vector3(0, 0.35, 0)


func _lower_lift() -> void:
	QuestBook.set_puzzle("bell_lift", true)
	Audio.play("lift_glass", region.pt("LIFT_TOP"))
	Events.toast.emit(Data.text("lift_down"))
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(_lift, "global_position", region.pt("LIFT_LOW") + Vector3.UP * 0.35, 6.0).set_trans(Tween.TRANS_SINE)


func _ride_lift(down: bool) -> void:
	riding = true
	var a: Vector3 = region.pt("LIFT_TOP") + Vector3.UP * 0.9
	var b: Vector3 = region.pt("LIFT_LOW") + Vector3.UP * 0.9
	var pts: Array[Vector3] = [a, a.lerp(b, 0.5) - Vector3.UP * 1.2, b]
	if not down:
		pts.reverse()
	Audio.play("lift_glass", pts[0])
	App.world.player.ride(pts, region.spec["lift_s_ride"])
	while App.world.player.state == Player.State.TALK:
		_lift.global_position = App.world.player.global_position - Vector3.UP * 0.55
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	# Step out beside the boat.
	App.world.player.global_position += Vector3(-1.9, 0, 0)
	riding = false
