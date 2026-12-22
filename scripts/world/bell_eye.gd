class_name BellEye
extends Node3D
## The sorting hall's searchlight. It files whatever it sees back to the start of the gallery.
## In the shade it sees nothing and turns out to sea.

const REACH: float = 26.0

var region: RegionBellwake
var climb: BellClimb
## How long the light has had Iri, 0 to 1.
var seen: float = 0.0
var _head: Node3D
var _mat: ShaderMaterial
var _time: float = 0.0
var _aim: Vector3
var _sail: MeshInstance3D
var _hushed: bool = false


func _ready() -> void:
	var e: Array = region.spec["eye"]
	global_position = region.enu(e[0], e[1], e[2])
	_aim = region.enu(0, 80, 37)
	var k: MeshKit = MeshKit.new(2)
	var iron: Color = Color(Art.c("bell_bronze_dark"), 0.5)
	k.cyl(Vector3(0, 0.6, 0), Vector3(0, 2.8, 0), 0.22, 0.3, iron, 8)
	k.ring(Vector3.ZERO, Vector3.RIGHT, 1.28, 0.12, iron, 18, 5)
	add_child(k.node(region.paint))
	_head = Node3D.new()
	add_child(_head)
	var h: MeshKit = MeshKit.new(3)
	h.push(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	h.lathe([Vector2(0.3, -1.0), Vector2(0.85, -0.7), Vector2(1.0, 0.2), Vector2(1.18, 0.75)], 14, [Color(Art.c("bell_bronze"), 0.5), iron, iron], true)
	h.lathe([Vector2(1.02, 0.7), Vector2(0.6, 0.86), Vector2(0.0, 0.92)], 14, [Color(Art.c("porcelain"), 0.2)], true)
	h.pop()
	_head.add_child(h.node(region.paint, false))
	var cone: MeshInstance3D = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = 0.95
	c.bottom_radius = 3.1
	c.height = REACH
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 28
	c.rings = 4
	cone.mesh = c
	_mat = Art.own("bell_beam")
	_mat.set_shader_parameter("calm", 0.8 if Settings.get_value("reduced_motion") else 0.0)
	cone.material_override = _mat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.rotation.x = PI / 2.0
	cone.position.z = -REACH / 2.0 - 0.7
	_head.add_child(cone)
	_make_sail()


func _make_sail() -> void:
	var k: MeshKit = MeshKit.new(5)
	var a: Vector3 = region.enu(-9.4, 82.9, 34.4)
	var b: Vector3 = region.enu(9.4, 82.9, 41.0)
	for i: int in 9:
		var p: Vector3 = a.lerp(b, i / 9.0)
		var q: Vector3 = a.lerp(b, (i + 1) / 9.0)
		var bulge: Vector3 = Vector3(0, 0, -0.5 * sin(PI * (i + 0.5) / 9.0))
		k.sheet(p, q, q + Vector3.UP * 3.4 + bulge, p + Vector3.UP * 3.4 + bulge, Art.c("hull_cream") if i % 2 else Art.c("hull_lilac"))
	k.beam(a + Vector3.UP * 3.5, b + Vector3.UP * 3.5, 0.12, 0.12, Color(Art.c("bell_timber"), 0.9))
	_sail = k.node(region.paint)
	_sail.top_level = true
	add_child(_sail)
	_sail.global_transform = Transform3D.IDENTITY
	_sail.visible = false


func is_blocked() -> bool:
	return _sail.visible


func on_gallery(at: Vector3) -> bool:
	var p: Vector3 = Geo.from_world(at - Data.origin("bellwake"))
	return p.x > -8.6 and p.x < 9.2 and p.y > 77.0 and p.y < 83.0 and p.z > 32.5 and p.z < 44.0


func _physics_process(delta: float) -> void:
	_time += delta
	_sail.visible = climb.helped(5)
	var p: Player = App.world.player
	var here: Vector3 = p.global_position + Vector3.UP * 0.9
	var shaded: bool = not get_tree().get_nodes_in_group("shades").filter(func(s: ShadeCorridor) -> bool: return s.from_ring.ring_id in ["BEAM_RING", "MIRROR_RING"]).is_empty()
	if shaded and not _hushed:
		Events.toast.emit(Data.text("eye_away"))
	_hushed = shaded
	var caught: bool = on_gallery(p.global_position) and not climb.riding and not is_blocked() and not ShadeCorridor.covers(get_tree(), p.global_position)
	if caught and seen <= 0.0:
		Audio.play("light_sweep", global_position)
	seen = clampf(seen + delta * (1.0 / float(region.spec["eye_catch_s"]) if caught else -2.0), 0.0, 1.0)
	var want: Vector3
	if shaded or is_blocked():
		want = region.enu(34, 120, 20)
	elif caught:
		want = here
	else:
		var t: float = sin(_time * 0.55) * 0.5 + 0.5
		want = region.enu(lerpf(-9, 9, t), 80, lerpf(34, 40.6, t) + 0.6)
	_aim = _aim.lerp(want, 1.0 - exp(-(9.0 if caught else 2.2) * delta))
	_head.look_at(_aim)
	_mat.set_shader_parameter("alarm", seen)
	_mat.set_shader_parameter("power", 1.0 + seen * 0.8)
	if seen >= 1.0:
		_file()


func _file() -> void:
	## A gust of paper carries Iri back to the lamp ledge. It costs a few seconds and nothing else.
	seen = 0.0
	climb.riding = true
	climb.count_miss()
	Audio.play("paper_fold", global_position)
	if not climb.helped(5):
		Events.toast.emit(Data.text("eye_caught"))
	var p: Player = App.world.player
	p.thread.cancel()
	var to: Vector3 = climb.top_of(5) + Vector3.UP * 0.15
	var mid: Vector3 = (p.global_position + to) / 2.0 + Vector3.UP * 2.2
	await p.ride([p.global_position, mid, to] as Array[Vector3], 1.1)
	climb.riding = false
