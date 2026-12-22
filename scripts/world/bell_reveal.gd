class_name BellReveal
extends Node3D
## The northern reply. Two whistling buoys, the curtain of fog, and the three notes that raise it.
## Iri keeps the tiller and the camera the whole time.

enum Beat {QUIET, FIRST, SECOND, THIRD, DONE}

const NOTES: Array[String] = ["motif_1", "motif_2", "motif_3"]

var region: RegionBellwake
var night: BellNight = BellNight.new()
var beat: Beat = Beat.QUIET
## Seconds since the reply.
var clock: float = 0.0
var launch: BellLaunch
var _buoys: Array[Node3D] = []
var _slips: Array[Node3D] = []
var _lamps: Array[Array] = []
var _flash: Array[float] = [0.0, 0.0]
var _curtain: Array[MeshInstance3D] = []
var _from: int = 0
var _whistle: float = 3.0
var _note: int = 9
var _swing: float = 0.0
var _bob: float = 0.0
var _voices_at: float = INF


func _ready() -> void:
	night.region = region
	add_child(night)
	_buoys.append(_make_buoy(region.pt("BUOY_WEST")))
	_buoys.append(_make_buoy(region.pt("BUOY_EAST")))
	_make_curtain()
	launch = BellLaunch.new()
	launch.region = region
	add_child(launch)
	if region.is_open():
		_settle()


func is_calling() -> bool:
	return QuestBook.is_done("Q_40") and not region.is_open()


func buoy_near(at: Vector3) -> Vector3:
	var a: Vector3 = _buoys[0].global_position
	var b: Vector3 = _buoys[1].global_position
	return Geo.flat(a if Geo.flat_distance(a, at) < Geo.flat_distance(b, at) else b)


func _settle() -> void:
	## Everything as the reply left it.
	beat = Beat.DONE
	night.fallen = 1.0
	region.glow.set_wave(BellGlow.FULL)
	region.town.visible = true
	for c: MeshInstance3D in _curtain:
		c.visible = false
	if QuestBook.is_open("Q_41"):
		launch.moor()


func reply(from: int) -> void:
	## Saved at once: whoever closes the game now finds the harbour open.
	if not is_calling():
		return
	QuestBook.set_puzzle("bell_reply", true)
	_from = from
	beat = Beat.FIRST
	clock = 0.0
	region.town.visible = true
	_sound(0, _buoys[from].global_position)


func _sound(note: int, at: Vector3, pitch: float = 1.0) -> void:
	Audio.play(NOTES[note], at, pitch)
	for i: int in 2:
		if Geo.flat_distance(at, _buoys[i].global_position) < 2.0:
			_flash[i] = 1.0
	_ripple(at, 34.0 + note * 22.0)


func _process(delta: float) -> void:
	_bob += delta
	for i: int in 2:
		var b: Node3D = _buoys[i]
		b.position.y = sin(_bob * 1.1 + i * 2.0) * 0.16
		b.rotation.z = sin(_bob * 0.8 + i) * 0.05
		b.rotation.x = sin(_bob * 0.67 + i * 3.0) * 0.04
		_slips[i].visible = QuestBook.is_done("Q_40")
		_flash[i] = move_toward(_flash[i], 0.0, delta * 1.6)
		for m: ShaderMaterial in _lamps[i]:
			# Below 0.21 the lamp is fresh and bright, later it burns quietly.
			m.set_shader_parameter("wave", 0.0 if not _slips[i].visible else lerpf(1.0, 0.09, _flash[i]))
	if _swing > 0.0:
		_swing = maxf(_swing - delta * 0.12, 0.0)
		region.bell.rotation.x = sin(_bob * 1.7) * 0.2 * _swing
	if beat == Beat.QUIET:
		if is_calling():
			_call(delta)
	elif beat != Beat.DONE:
		_play(delta)


func _call(delta: float) -> void:
	## Three notes, a pause, three notes. The nearer buoy sings, the other waits.
	var at: Vector3 = App.world.player.global_position
	var near: Vector3 = buoy_near(at)
	var spec: Dictionary = region.spec
	if Geo.flat_distance(at, near) > float(spec["whistle_m"]):
		return
	if Geo.flat_distance(at, near) < 70.0:
		Dialogue.request("Q41_BUOY")
	_whistle -= delta
	if _whistle <= 0.0:
		_note = 0 if _note >= 2 else _note + 1
		_sound(_note, near)
		_whistle = float(spec["whistle_every_s"]) if _note == 2 else float(spec["whistle_gap_s"])


func _play(delta: float) -> void:
	var spec: Dictionary = region.spec
	clock += delta
	var second: float = spec["second_note_s"]
	var third: float = spec["third_note_s"]
	var lift: float = clampf((clock - second) / float(spec["lift_s"]), 0.0, 1.0)
	night.fallen = smoothstep(0.0, 0.85, lift)
	for c: MeshInstance3D in _curtain:
		c.material_override.set_shader_parameter("lift", lift)
		c.material_override.set_shader_parameter("dusk", smoothstep(0.0, 0.5, lift))
		c.visible = lift < 1.0
	region.glow.set_wave(maxf(clock - third, 0.0) / float(spec["wave_s"]) * BellGlow.FULL)
	if clock >= _voices_at:
		# First a ferry whistle from the pier, then the town itself.
		Audio.play("boat_whistle" if _voices_at < third + 2.0 else "crowd_murmur", _toward_town())
		_voices_at += 3.4
	if beat == Beat.FIRST and clock >= second:
		beat = Beat.SECOND
		_sound(1, _buoys[1 - _from].global_position)
		Dialogue.request("Q41_FOG")
	elif beat == Beat.SECOND and clock >= third:
		beat = Beat.THIRD
		_answer()
	elif beat == Beat.THIRD and clock >= third + float(spec["wave_s"]):
		_settle_after()


func _answer() -> void:
	## The town gives the third note back, an octave down, and the lamps come on.
	var bell: Vector3 = region.bell.global_position
	_sound(2, _buoys[_from].global_position)
	Audio.play("motif_3", bell, 0.5)
	_ripple(Geo.flat(bell) + Vector3.BACK * 170.0, 260.0)
	Events.shake.emit(0.12)
	_swing = 1.0
	launch.sail()
	_voices_at = clock + 1.1
	Dialogue.request("Q41_TOWN")


func _toward_town() -> Vector3:
	## Close enough to be heard, and from the right side.
	var at: Vector3 = App.world.player.global_position
	return at + Geo.flat(region.middle() - at).normalized() * 16.0


func _settle_after() -> void:
	beat = Beat.DONE
	region.glow.set_wave(BellGlow.FULL)


func ring_bell() -> void:
	_swing = 1.0
	Audio.play("motif_3", region.bell.global_position, 0.5)


func _ripple(at: Vector3, wide: float) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var p: PlaneMesh = PlaneMesh.new()
	p.size = Vector2.ONE * wide * 2.0
	m.mesh = p
	m.material_override = Art.own("bell_ripple")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override.set_shader_parameter("age", 0.0)
	add_child(m)
	m.global_position = Vector3(at.x, 0.3, at.z)
	var t: Tween = create_tween()
	t.tween_property(m.material_override, "shader_parameter/age", 1.0, 1.2 + wide / 60.0).from(0.0)
	t.tween_callback(m.queue_free)


# What it is made of

func _make_curtain() -> void:
	var spec: Dictionary = region.spec
	for i: int in 3:
		var c: CylinderMesh = CylinderMesh.new()
		c.top_radius = float(spec["curtain_m"]) - i * 5.0
		c.bottom_radius = c.top_radius
		c.height = spec["curtain_h"]
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 180
		c.rings = 6
		# The shader wants y = 0 at the water.
		var st: SurfaceTool = SurfaceTool.new()
		st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3.UP * (float(spec["curtain_h"]) / 2.0 - 1.0)))
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = st.commit()
		var mat: ShaderMaterial = Art.own("bell_curtain")
		mat.set_shader_parameter("high", float(spec["curtain_h"]))
		mat.set_shader_parameter("layer", float(i))
		mat.set_shader_parameter("calm", 0.8 if Settings.get_value("reduced_motion") else 0.0)
		mat.render_priority = 10 + 2 - i
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 60.0
		add_child(m)
		m.global_position = region.middle()
		_curtain.append(m)


func _make_buoy(at: Vector3) -> Node3D:
	## An iron float with a lamp and three pipes. The board with the four slips goes up after the fourth message.
	var root: Node3D = Node3D.new()
	add_child(root)
	root.global_position = Geo.flat(at)
	root.rotation.y = 0.0
	var k: MeshKit = MeshKit.new(9)
	var iron: Color = Color(Art.c("bell_tar"), 1.0)
	var band: Color = Color(Art.c("hull_lilac"), 1.0)
	var brass: Color = Color(Art.c("brass"), 0.5)
	k.lathe([Vector2(0.4, -1.1), Vector2(1.5, -0.7), Vector2(1.75, 0.1), Vector2(1.55, 0.62), Vector2(0.9, 0.86), Vector2(0.0, 0.92)], 14, [iron, iron, band, iron, iron], false)
	k.ring(Vector3(0, 0.24, 0), Vector3.UP, 1.75, 0.13, Color(Art.c("wood"), 0.9), 18, 6)
	for i: int in 4:
		var a: float = TAU * (i + 0.5) / 4.0
		k.beam(Vector3(cos(a) * 1.0, 0.8, sin(a) * 1.0), Vector3(cos(a) * 0.42, 4.6, sin(a) * 0.42), 0.12, 0.12, iron)
	for y: float in [2.0, 3.3]:
		k.ring(Vector3(0, y, 0), Vector3.UP, 1.06 - y * 0.12, 0.05, iron, 12, 5)
	k.cyl(Vector3(0, 4.55, 0), Vector3(0, 4.7, 0), 0.62, 0.62, brass, 10)
	k.lathe([Vector2(0.3, 4.7), Vector2(0.38, 5.0), Vector2(0.38, 5.35), Vector2(0.28, 5.6)], 10, [Color(Art.c("bell_lantern"), 0.2)], false)
	k.lathe([Vector2(0.55, 5.6), Vector2(0.3, 5.95), Vector2(0.0, 6.2)], 10, [brass], false)
	# Three pipes of three lengths: two short notes and a long one.
	for i: int in 3:
		var a: float = PI * 0.5 + (i - 1) * 0.6
		var foot: Vector3 = Vector3(cos(a) * 0.34, 2.2, sin(a) * 0.34)
		k.cyl(foot, foot + Vector3.UP * [1.0, 1.3, 1.8][i], 0.1, 0.13, brass, 8)
	var lamp: ShaderMaterial = Art.own("bell_town")
	lamp.set_shader_parameter("mouth", Vector2(root.global_position.x, root.global_position.z))
	root.add_child(k.node(lamp))
	var halo: MeshInstance3D = BellTown.halo(5.0)
	halo.position.y = 5.2
	root.add_child(halo)
	halo.material_override.set_shader_parameter("mouth", Vector2(root.global_position.x, root.global_position.z))
	_lamps.append([lamp, halo.material_override])
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var s: CollisionShape3D = CollisionShape3D.new()
	var c: CylinderShape3D = CylinderShape3D.new()
	c.radius = 1.8
	c.height = 3.0
	s.shape = c
	body.add_child(s)
	root.add_child(body)
	_slips.append(_make_board(root))
	var hail: Interactable = Interactable.make("step_reply", float(region.spec["hail_m"]), func() -> void: reply(_buoys.find(root)), is_calling)
	hail.afloat = true
	root.add_child(hail)
	return root


func _make_board(root: Node3D) -> Node3D:
	## Two boards back to back with the stamped slips: name, memory, voice and choice.
	var n: Node3D = Node3D.new()
	var k: MeshKit = MeshKit.new(4)
	var marks: Array = HomeSeason.SAILS.values()
	for side: int in 2:
		k.push(Transform3D(Basis(Vector3.UP, PI * side), Vector3(0, 2.72, 0)))
		k.box(Vector3(0, 0, 1.0), Vector3(3.7, 1.3, 0.12), Color(Art.c("wood"), 0.9))
		k.box(Vector3(0, 0.72, 1.0), Vector3(3.9, 0.14, 0.2), Color(Art.c("wood_dark"), 0.9))
		for i: int in 4:
			var at: Vector3 = Vector3(-1.32 + i * 0.88, 0.0, 1.09)
			k.push(Transform3D(Basis(Vector3.BACK, [0.05, -0.04, 0.03, -0.06][i]), at))
			k.box(Vector3.ZERO, Vector3(0.76, 1.04, 0.05), Color(Art.c("paper"), 1.0))
			k.push(Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0.05)))
			Etch.draw(k, marks[i][0], 0.29, Art.c(marks[i][1]))
			k.pop()
			k.box(Vector3(0, -0.4, 0.03), Vector3(0.5, 0.05, 0.02), Art.c("ink"))
			k.pop()
		k.pop()
	n.add_child(k.node())
	root.add_child(n)
	return n
