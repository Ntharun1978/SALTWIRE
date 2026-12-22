class_name SortingHall
extends Node3D
## The sorting hall on top of Bellwake. Its origin is the centre of a dry floor 32 m across, the door is on the south side.
## Place it, then call request_enter(), or let Iri use the door herself. The hall runs the last fight and the desk.

var registrar: Registrar
var body: StaticBody3D
var gate: StaticBody3D
## Keeps Iri out of the machine during the fight. Afterwards the way to the desk is free.
var core: CollisionShape3D
## After ending C the sorting face tells the time.
var clock: Node3D
var boats: MultiMeshInstance3D
var tide: MeshInstance3D
var inside: bool = false
## 0 is ordinary daylight, 1 is the dark of the fight.
var mood: float = 0.0
var mood_goal: float = 0.0
var boat_pace: float = 1.0
var _clock: float = 0.0
var _outer: Node3D
var _lift: Tween
var _lamp: OmniLight3D
var _key: SpotLight3D


static func spec(id: String) -> Array:
	return Data.file("layout_r1")["sorting_hall"][id]


func spot(id: String) -> Vector3:
	## A layout point of the hall in world space.
	var p: Array = spec(id)
	return to_global(Geo.to_world(p[0], p[1], p[2]))


static func local(id: String) -> Vector3:
	var p: Array = spec(id)
	return Geo.to_world(p[0], p[1], p[2])


func _ready() -> void:
	add_to_group("sorting_hall")
	_build_room()
	_build_ground()
	_build_lights()
	registrar = Registrar.new()
	registrar.hall = self
	registrar.world = App.world
	registrar.setup("BF", global_position)
	add_child(registrar)
	registrar.position = local("MACHINE")
	var door: Interactable = Interactable.make("step_enter_hall", 3.2, request_enter, can_enter)
	door.priority = 1
	add_child(door)
	door.position = local("DOOR")
	add_child(DecisionDesk.make(self))
	registrar.set_stage(false)
	_open_gate(is_open())
	if Decision.chosen() == "C":
		show_clock(1.0)
	_apply_mood()


# The room

func _build_room() -> void:
	add_child(HallShell.floor_mesh().node(null, false))
	var parts: Array[MeshKit] = HallShell.walls()
	add_child(parts[0].node(null, false))
	add_child(parts[1].node(HallArt.glow(), false))
	_outer = HallShell.outside().node()
	add_child(_outer)
	var piers: MeshKit = MeshKit.new(31)
	for i: int in 4:
		var at: Vector3 = local("PIER_%d" % (i + 1))
		piers.push(Transform3D(Basis(Vector3.UP, atan2(-at.x, -at.z) * 0.6 if i > 1 else atan2(-at.x, -at.z)), at))
		HallArt.letter_pier(piers, 60 + i)
		piers.pop()
	add_child(piers.node())
	var desk: MeshKit = MeshKit.new(33)
	var lamp: MeshKit = MeshKit.new(34)
	HallArt.desk(desk)
	HallArt.desk_lamp(lamp)
	for k: Array in [[desk, null], [lamp, HallArt.glow()]]:
		var n: MeshInstance3D = k[0].node(k[1], k[1] == null)
		add_child(n)
		n.position = local("DESK")
	boats = HallArt.boats(430)
	add_child(boats)
	boats.position = local("MACHINE")
	var shaft: MeshInstance3D = HallArt.beam(3.6, 5.6, 20.0, Color(0.72, 0.70, 0.92), 0.13)
	add_child(shaft)
	shaft.position = local("MACHINE") + Vector3(0, 10.4, 0)
	var glows: PackedVector3Array = []
	for i: int in 7:
		glows.append(HallShell.dir(-1.05 + i * 0.35) * 14.8 + Vector3.UP * (8.0 + 0.5 * (i % 2)))
	var lanterns: MeshKit = MeshKit.new(35)
	var frames: MeshKit = MeshKit.new(36)
	for p: Vector3 in glows:
		lanterns.ball(p, Vector3(0.3, 0.38, 0.3), Art.c("hall_warm"), 8, 6)
		frames.cyl(p + Vector3.UP * 0.34, p + Vector3.UP * 6.0, 0.03, 0.03, Art.mat("brass_dark", Art.BRASS), 4)
		frames.cyl(p + Vector3.UP * 0.3, p + Vector3.UP * 0.44, 0.24, 0.1, Art.mat("brass", Art.BRASS), 8)
	add_child(lanterns.node(HallArt.glow(), false))
	add_child(frames.node(null, false))
	add_child(HallArt.halos(glows, Color(1.0, 0.8, 0.62, 0.55), 4.2))
	var warm: MeshInstance3D = HallArt.halo(Color(1.0, 0.78, 0.55, 0.6), 4.6)
	add_child(warm)
	warm.position = local("DESK") + Vector3(-0.47, 1.47, 0.1)
	tide = MeshInstance3D.new()
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = HallShell.R
	disc.bottom_radius = HallShell.R
	disc.height = 0.01
	disc.radial_segments = 48
	disc.cap_bottom = false
	tide.mesh = disc
	tide.material_override = Art.own("hall_tide")
	tide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tide.visible = false
	add_child(tide)


func _build_ground() -> void:
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_cylinder(body, Vector3(0, -0.5, 0), HallShell.R + 0.4, 1.0)
	_box(body, Vector3(0, -0.5, 18.6), Vector3(7.0, 1.0, 4.0))
	# The wall stops people and the camera. Piers and machine lie on the layer of bridges and only stop people.
	var wall: StaticBody3D = StaticBody3D.new()
	wall.collision_layer = 1 | 1 << 10
	wall.collision_mask = 0
	add_child(wall)
	for i: int in 24:
		if i != 12:
			_box(wall, HallShell.dir(TAU * i / 24.0) * (HallShell.R + 0.2) + Vector3.UP * 7.0, Vector3(4.6, 14.0, 0.6), Basis(Vector3.UP, -TAU * i / 24.0))
	var inner: StaticBody3D = StaticBody3D.new()
	inner.collision_layer = 1 << 10
	inner.collision_mask = 0
	add_child(inner)
	for i: int in 4:
		var at: Vector3 = local("PIER_%d" % (i + 1))
		_box(inner, at + Vector3.UP * 2.4, Vector3(2.9, 4.8, 1.2), Basis(Vector3.UP, atan2(-at.x, -at.z) * 0.6 if i > 1 else atan2(-at.x, -at.z)))
	gate = StaticBody3D.new()
	gate.collision_layer = 1 << 10
	gate.collision_mask = 0
	add_child(gate)
	core = _cylinder(inner, local("MACHINE") + Vector3.UP * 5.0, 3.9, 10.0)
	core.disabled = QuestBook.is_done("B_BF")
	_box(inner, local("DESK") + Vector3.UP * 0.3, Vector3(1.9, 1.2, 0.9))
	_box(gate, Vector3(0, 2.0, HallShell.R + 0.1), Vector3(5.0, 4.0, 0.5))


static func _box(on: StaticBody3D, at: Vector3, size: Vector3, turn: Basis = Basis.IDENTITY) -> CollisionShape3D:
	var s: CollisionShape3D = CollisionShape3D.new()
	var b: BoxShape3D = BoxShape3D.new()
	b.size = size
	s.shape = b
	s.transform = Transform3D(turn, at)
	on.add_child(s)
	return s


static func _cylinder(on: StaticBody3D, at: Vector3, r: float, h: float) -> CollisionShape3D:
	var s: CollisionShape3D = CollisionShape3D.new()
	var c: CylinderShape3D = CylinderShape3D.new()
	c.radius = r
	c.height = h
	s.shape = c
	s.position = at
	on.add_child(s)
	return s


func _build_lights() -> void:
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("#FFD9AE")
	_lamp.omni_range = 11.0
	_lamp.omni_attenuation = 1.1
	add_child(_lamp)
	_lamp.position = local("DESK") + Vector3(-0.2, 2.1, 1.0)
	_key = SpotLight3D.new()
	_key.light_color = Color("#E4DCFF")
	_key.spot_range = 34.0
	_key.spot_angle = 52.0
	_key.spot_attenuation = 0.7
	add_child(_key)
	_key.position = Vector3(3.0, 19.0, 9.0)
	_key.look_at_from_position(to_global(_key.position), to_global(Vector3(0, 2.0, -4.0)))


# Mood. While Iri is inside, the hall brings its own air: a low sun, violet shade and lamps.

func _process(delta: float) -> void:
	_clock += delta * boat_pace
	boats.multimesh.mesh.surface_get_material(0).set_shader_parameter("clock", _clock)
	var here: bool = _holds_view()
	if here != inside:
		inside = here
		_outer.visible = not here
		registrar.set_stage(here)
		_apply_mood()
	elif here and App.world.sky.room.is_empty():
		_apply_mood()
	mood_goal = 0.0 if not inside else (0.55 if QuestBook.is_done("B_BF") else 1.0)
	if not is_equal_approx(mood, mood_goal):
		mood = move_toward(mood, mood_goal, delta * 1.5)
		_apply_mood()


func _holds_view() -> bool:
	if App.world == null or App.world.player == null:
		return false
	var p: Vector3 = to_local(App.world.player.global_position)
	return Geo.flat(p).length() < HallShell.R + 0.1 and p.y > -1.0 and p.y < 22.0


func _apply_mood() -> void:
	_lamp.light_energy = 1.7 * mood
	_key.light_energy = 2.4 * mood
	_lamp.visible = mood > 0.01
	_key.visible = mood > 0.01
	if App.world == null or not App.world.sky is SeaSky:
		return
	App.world.sky.room = Data.file("fights_r1")["hall_air"]["fight" if mood_goal > 0.8 else "after"] if inside else {}


func _notification(what: int) -> void:
	# Iri can leave by Quickstamp, and then the whole town falls asleep before the next frame of this script.
	if what in [NOTIFICATION_DISABLED, NOTIFICATION_EXIT_TREE] and inside:
		inside = false
		_apply_mood()


func key_light(energy: float) -> void:
	_key.light_energy = energy * mood


func settle_boats(v: float) -> void:
	boats.multimesh.mesh.surface_get_material(0).set_shader_parameter("settle", v)


func show_clock(v: float) -> void:
	## 0 to 1: marks and hands fold out around the mask, then the hands walk to the hour.
	if clock == null:
		clock = FestivalArt.clock_face()
		registrar.model.face.add_child(clock)
		clock.position = Vector3(0, 0, 1.02)
	clock.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.6, v), 0.01)
	clock.get_node("Hour").rotation.z = -TAU * 0.66 * smoothstep(0.2, 1.0, v)
	clock.get_node("Minute").rotation.z = -TAU * 2.12 * smoothstep(0.2, 1.0, v)


func raise_boats(metres: float) -> void:
	## Lifts the flight off the platforms, so nothing hides what has to be read there.
	var m: ShaderMaterial = boats.multimesh.mesh.surface_get_material(0)
	var from: Variant = m.get_shader_parameter("rise")
	if _lift != null:
		_lift.kill()
	_lift = create_tween()
	_lift.tween_method(func(v: float) -> void: m.set_shader_parameter("rise", v), from if from != null else 0.0, metres, 1.6)


func set_tide(v: float) -> void:
	tide.visible = v > 0.01
	tide.position.y = 0.1 * v + 0.01
	tide.material_override.set_shader_parameter("level", clampf(v, 0.0, 1.0))


# Coming and going

func is_open() -> bool:
	return QuestBook.is_done("B_BF")


func can_enter() -> bool:
	return QuestBook.is_open("B_BF") and App.world.boss == null


func _open_gate(on: bool) -> void:
	gate.collision_layer = 0 if on else 1 << 10


func request_enter() -> void:
	if not can_enter() or App.has_screen("confirm"):
		return
	App.push_screen("confirm", {"text": Data.text("hall_ask"), "yes": Data.text("step_enter_hall"), "action": enter})


func enter() -> void:
	## The checkpoint lies outside the door, so a closed game comes back to the porch and to the same phase.
	if not can_enter():
		return
	var p: Player = App.world.player
	App.world._remember(spot("OUTSIDE"), Geo.yaw_to(spot("OUTSIDE"), spot("MACHINE")))
	SaveStore.commit("bf_enter")
	p.place(spot("ENTRY") + Vector3.UP * 0.05, Geo.yaw_to(spot("ENTRY"), spot("MACHINE")))
	App.world.fights.begin_boss(registrar)


func on_fight(on: bool) -> void:
	## Called by the Registrar when a fight starts or ends.
	_open_gate(is_open() and not on)
	core.set_deferred("disabled", is_open() and not on)
	# The door is shut during the fight, so the town far below need not be drawn.
	if get_parent() is RegionBellwake:
		(get_parent() as RegionBellwake).town.visible = not on and get_parent().is_open()
