class_name EndingStage
extends Node3D
## Plays a chosen ending on its own dock, out at sea where nobody else is. Shots, places and words come from
## `endings` in data/presentation_r6.json. The finale screen only shows `speaker`, `text`, `caption` and `black`.

signal finished

const SPOT: Array[float] = [980.0, 1090.0]
const NAMES: Array[String] = ["teal_light", "cobalt", "lilac", "moss"]

var ending: String = "A"
var speaker: String = ""
var text: String = ""
var caption: String = ""
var black: float = 1.0
var beats: Array = []
var at: int = -1
var time: float = 0.0
var total: float = 0.0
var iri: StageIri
var cast: Dictionary = {}
var boat: Node3D
var crews: Array[Node3D] = []
var parcel: MeshInstance3D
var clock: Node3D
var _lines: Array = []
var _lamps: MultiMeshInstance3D
var _ticket: MeshInstance3D
var _clock_s: float = 0.0
var _boat_pace: float = 0.0
var _hands: Array[Vector3] = []
var _cues: Dictionary = {}
var _over: bool = false
var _sky: EveningSky


static func make(id: String) -> EndingStage:
	var s: EndingStage = EndingStage.new()
	s.ending = id
	return s


static func book() -> Dictionary:
	return Data.file("presentation_r1")["endings"]


static func shots(id: String) -> Array:
	## The ending's own shots, then the dock, which depends on what Iri said to Teo.
	return book()[id]["beats"] + book()["dock_sorry" if Decision.apologised() else "dock_early"]["beats"]


func _ready() -> void:
	position = Geo.to_world(SPOT[0], SPOT[1], 0)
	beats = shots(ending)
	_lines = Data.scene(book()[ending]["scene"])["lines"]
	_build()
	_seat(book()[ending]["cast"])
	_sky = EveningSky.new(App.world.sky)
	_sky.set_evening(1.0)
	_next()


func _exit_tree() -> void:
	_sky.set_evening(0.0)
	if App.world != null and App.world.player != null:
		App.world.player.camera.shot = {}
	if clock != null and is_instance_valid(clock) and Decision.chosen() != "C":
		clock.queue_free()


# The set

func _build() -> void:
	var k: MeshKit = MeshKit.new(101)
	var fine: MeshKit = MeshKit.new(102)
	var cloth: MeshKit = MeshKit.new(103)
	FestivalArt.pier(k, fine, cloth)
	k.push(Transform3D(Basis.IDENTITY, _table()))
	FestivalArt.table(k)
	k.pop()
	if ending == "B":
		var there: Transform3D = Transform3D(Basis.IDENTITY, Vector3(-5.75, 0, -5.0))
		for m: MeshKit in [k, fine, cloth]:
			m.push(there)
		FestivalArt.exchange(k, fine, cloth)
		for m: MeshKit in [k, fine, cloth]:
			m.pop()
	add_child(k.node())
	add_child(fine.node(null, false))
	add_child(cloth.node(Art.shader("cloth"), false))
	var town: MeshKit = MeshKit.new(104)
	var trim: MeshKit = MeshKit.new(105)
	FestivalArt.town(town, trim)
	add_child(town.node(null, false))
	add_child(trim.node(null, false))
	var ferry: FerryModel = FerryModel.new()
	add_child(ferry)
	ferry.position = Vector3(5.3, 0, -9.5)
	_lamps = FestivalArt.water_lamps(150, Vector2(74, 90))
	add_child(_lamps)
	_lamps.position.z = 18.0
	var warm: PackedVector3Array = []
	for p: Vector3 in [Vector3(-1.83, 3.7, -14), Vector3(1.83, 3.7, -8), Vector3(-1.83, 3.7, -1.5), Vector3(2.98, 3.7, 3.4), Vector3(-2.98, 3.7, 10.6), _table() + Vector3(0, 1.0, -0.2)]:
		warm.append(p)
	add_child(HallArt.halos(warm, Color(1.0, 0.8, 0.62, 0.5), 3.4))
	for spot: Array in [[Vector3(-0.4, 4.2, 6.4), 9.0, 2.2], [Vector3(0, 4.4, -5.0), 11.0, 2.0]]:
		var o: OmniLight3D = OmniLight3D.new()
		o.light_color = Art.c("hall_warm")
		o.omni_range = spot[1]
		o.light_energy = spot[2]
		add_child(o)
		o.position = spot[0]
	boat = Node3D.new()
	add_child(boat)
	boat.position = Vector3(-5.8, 0, 5.2)
	boat.rotation.y = PI
	boat.add_child(FestivalArt.delivery_boat().node())
	boat.visible = ending == "A"
	if ending == "C":
		_build_crews()
	_ticket = _small(FestivalArt.ticket)
	parcel = _small(FestivalArt.parcel)


func _small(draw: Callable) -> MeshInstance3D:
	var k: MeshKit = MeshKit.new(9)
	draw.call(k)
	var m: MeshInstance3D = k.node()
	add_child(m)
	m.visible = false
	return m


func _build_crews() -> void:
	var frame: MeshKit = MeshKit.new(12)
	FestivalArt.boat_frame(frame)
	var f: MeshInstance3D = frame.node()
	add_child(f)
	f.position = Vector3(-1.5, FestivalArt.DECK_Y, 6.2)
	f.rotation.y = 0.5
	for i: int in 4:
		var n: Node3D = Node3D.new()
		add_child(n)
		n.position = Vector3(-8.9 + i * 5.93, 0, 17.0 + 2.5 * absf(i - 1.5))
		n.rotation.y = 0.25 * (i - 1.5) + PI
		n.add_child(FestivalArt.crew_boat(["teal_light", "cobalt", "plum", "moss"][i], 60 + i).node())
		var lamp: MeshInstance3D = FestivalArt.mast_lamp().node(Art.own("hall_glow"), false)
		n.add_child(lamp)
		var halo: MeshInstance3D = HallArt.halo(Color(1.0, 0.8, 0.62, 0.8), 6.5)
		n.add_child(halo)
		halo.position = Vector3(0, 2.6, 0.3)
		n.set_meta("lamp", lamp.mesh.surface_get_material(0))
		n.set_meta("halo", halo)
		n.set_meta("lit", 0.0)
		crews.append(n)


static func _table() -> Vector3:
	return Vector3(1.4, FestivalArt.DECK_Y, 8.2)


func _seat(places: Dictionary) -> void:
	## Puts everybody where `places` says: [x, z, yaw in degrees, clip]. "hall" as a fifth word means the sorting hall.
	for who: String in places:
		var p: Array = places[who]
		var on: Node3D = self
		var y: float = FestivalArt.DECK_Y
		if p.size() > 4 and p[4] == "hall" and _hall() != null:
			on = _hall()
			y = 0.0
		elif p.size() > 4 and p[4] == "boat":
			on = boat
			y = 0.2
		if not cast.has(who):
			var n: Node3D = StageIri.new() if who == "Iri" else PersonModel.make(who)
			cast[who] = n
			on.add_child(n)
			if who == "Iri":
				iri = n
		var a: Node3D = cast[who]
		if a.get_parent() != on:
			a.get_parent().remove_child(a)
			on.add_child(a)
		a.position = Vector3(p[0], y, p[1])
		a.rotation.y = deg_to_rad(p[2])
		a.play(p[3])


func _hall() -> SortingHall:
	return get_tree().get_first_node_in_group("sorting_hall") as SortingHall


# The run

func _process(delta: float) -> void:
	_clock_s += delta
	_lamps.multimesh.mesh.surface_get_material(0).set_shader_parameter("clock", _clock_s)
	_sky.hold()
	if _over:
		return
	time += delta
	total += delta
	_move(delta)
	if at >= beats.size():
		return
	var b: Dictionary = beats[at]
	_shoot(b, clampf(time / float(b["s"]), 0.0, 1.0))
	var out: float = clampf((time - float(b["s"]) + 0.6) / 0.6, 0.0, 1.0) if b.get("fade", "").contains("out") else 0.0
	black = maxf(out, 1.0 - clampf(time / 0.9, 0.0, 1.0) if b.get("fade", "").contains("in") else 0.0)
	if time >= float(b["s"]):
		_next()


func _next() -> void:
	at += 1
	time = 0.0
	speaker = ""
	text = ""
	caption = ""
	if at >= beats.size():
		black = 1.0
		finish()
		return
	var b: Dictionary = beats[at]
	if b.has("line"):
		speaker = _lines[int(b["line"])][0]
		text = _lines[int(b["line"])][1]
		_show_faces(int(b["line"]))
	if b.has("caption"):
		caption = Data.text(b["caption"])
	if b.has("cast"):
		_seat(b["cast"])
	for who: String in cast:
		if not cast[who] is StageIri and not cast[who].is_queued_for_deletion() and speaker != "":
			cast[who].play("talk" if who == speaker else "idle")
	if b.has("cue"):
		_cues[b["cue"]] = 0.0
		call("_cue_" + b["cue"])


func _show_faces(line: int) -> void:
	var moods: PackedStringArray = Feelings.of(book()[ending]["scene"], line)
	for who: String in cast:
		if cast[who].is_queued_for_deletion():
			continue
		var says: bool = who == speaker
		if cast[who] is StageIri:
			(cast[who] as StageIri).model.anim.loose.talk_mood = moods[0 if says else 1]
			(cast[who] as StageIri).model.face.say(text if says else "")
		elif cast[who] is PersonModel:
			Feelings.show_on((cast[who] as PersonModel).face, moods[0 if says else 1], text if says else "")


func finish() -> void:
	if not _over:
		_over = true
		finished.emit()


func _shoot(b: Dictionary, a: float) -> void:
	var t: float = smoothstep(0.0, 1.0, a) if not Settings.get_value("reduced_motion") else 0.0
	var frame: Transform3D = _space(b.get("space", ""))
	var from: Vector3 = _v(b["from"]).lerp(_v(b.get("to", b["from"])), t)
	var look: Vector3 = _v(b["look"]).lerp(_v(b.get("look_to", b["look"])), t)
	App.world.player.camera.shot = {"from": frame * from, "look": frame * look, "fov": float(b.get("fov", 45.0))}


func _space(id: String) -> Transform3D:
	var hall: SortingHall = _hall()
	match id:
		"boat": return boat.global_transform
		"parcel": return Transform3D(Basis.IDENTITY, parcel.global_position)
		"hall": return hall.global_transform if hall != null else global_transform
		"face": return Transform3D(hall.global_basis, hall.registrar.model.face.global_position) if hall != null else Transform3D(Basis.IDENTITY, to_global(Vector3(0, 4, -4)))
	return global_transform


static func _v(p: Array) -> Vector3:
	return Vector3(p[0], p[1], p[2])


# What happens in the shots

func _cue_cast_off() -> void:
	_boat_pace = 1.0
	Audio.play("boat_whistle", boat.global_position)


func _cue_parcel() -> void:
	## One parcel goes down the row of hands.
	parcel.visible = true
	_hands.clear()
	for who: String in book()[ending]["hands"]:
		_hands.append(cast[who].position + cast[who].basis * Vector3(0, 1.12, -0.42))
	parcel.position = _hands[0]


func _cue_clock() -> void:
	var hall: SortingHall = _hall()
	if hall == null:
		return
	hall.show_clock(0.0)
	clock = hall.clock
	Audio.play("motif_3", clock.global_position)


func _cue_lamps() -> void:
	for n: Node3D in crews:
		n.set_meta("lit", 0.0)


func _cue_ticket() -> void:
	_ticket.visible = true
	_ticket.scale = Vector3.ONE * 1.7
	_ticket.position = _table() + Vector3(-0.32, 0.765, 0.34)
	Audio.play("paper_fold", _ticket.global_position)


func _cue_arrive() -> void:
	cast["Teo"].play("walk")


func _cue_whistle() -> void:
	pass


func _move(delta: float) -> void:
	for id: String in _cues:
		_cues[id] += delta
	boat.position.z += _boat_pace * delta * 1.5 * smoothstep(0.0, 3.0, _cues.get("cast_off", 0.0))
	boat.position.y = 0.05 * sin(_clock_s * 1.2)
	boat.rotation.z = 0.02 * sin(_clock_s * 0.9)
	for i: int in crews.size():
		var n: Node3D = crews[i]
		n.position.y = 0.05 * sin(_clock_s * 1.1 + i)
		var lit: float = clampf((_cues.get("lamps", -1.0) - 0.8 - i * 1.5) / 0.5, 0.0, 1.0)
		if lit > 0.0 and float(n.get_meta("lit")) <= 0.0:
			Audio.play("lamp_light", n.global_position)
			Audio.play("motif_%d" % [1, 1, 2, 3][i], n.global_position)
		n.set_meta("lit", lit)
		n.get_meta("lamp").set_shader_parameter("power", lerpf(0.12, 1.35, lit))
		n.get_meta("halo").scale = Vector3.ONE * maxf(lit, 0.001)
	if _cues.has("parcel") and not _hands.is_empty():
		_pass_on(_cues["parcel"])
	if _cues.has("clock") and _hall() != null:
		_hall().show_clock(clampf(_cues["clock"] / 1.6, 0.0, 1.0))
	if _cues.has("ticket"):
		_ticket.position.x = _table().x + lerpf(-0.32, 0.26, smoothstep(0.8, 2.0, _cues["ticket"]))
	if _cues.has("arrive"):
		_arrive(_cues["arrive"])
	if _cues.has("whistle"):
		_whistle(_cues["whistle"], delta)


func _pass_on(t: float) -> void:
	var each: float = 1.7
	var i: int = mini(int(t / each), _hands.size() - 1)
	var a: float = smoothstep(0.35, 1.0, fmod(t, each) / each) if i < _hands.size() - 1 else 0.0
	var to: Vector3 = _hands[mini(i + 1, _hands.size() - 1)]
	parcel.position = _hands[i].lerp(to, a) + Vector3.UP * sin(a * PI) * 0.14
	parcel.rotation.y = 0.3 * sin(t * 1.7)
	var row: Array = book()[ending]["hands"]
	for j: int in row.size():
		cast[row[j]].play("talk" if j == i or (j == i + 1 and a > 0.0) else "idle")


func _arrive(t: float) -> void:
	## Teo comes down the dock and takes the seat she kept.
	var teo: Node3D = cast["Teo"]
	var way: float = clampf(t / 5.0, 0.0, 1.0)
	var seat: Vector3 = _table() + Vector3(-1.12, 0, 0.12)
	if way < 1.0:
		var from: Vector3 = Vector3(-0.6, FestivalArt.DECK_Y, -0.6)
		teo.position = from.lerp(seat, way)
		teo.rotation.y = atan2(from.x - seat.x, from.z - seat.z)
	else:
		teo.position = seat
		teo.rotation.y = lerp_angle(teo.rotation.y, PI, 0.12)
		teo.play("sit")


func _whistle(t: float, delta: float) -> void:
	## Two short from Teo, one long from Iri. The credits take over on the last note.
	for note: Array in [[0.8, "motif_1", "Teo"], [1.35, "motif_2", "Teo"], [2.3, "motif_3", "Iri"]]:
		if t >= note[0] and t - delta < note[0]:
			Audio.play(note[1], cast[note[2]].global_position + Vector3.UP * 1.4)
