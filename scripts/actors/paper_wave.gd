class_name PaperWave
extends Node3D
## A ring of flying paper that runs out from the machine. Low ones are jumped or passed through their marked gap.
## The tall one can only be cleared from above.

enum Step {IDLE, TELL, RUN}

var world: Node
var step: Step = Step.IDLE
var time: float = 0.0
var radius: float = 0.0
var tall: bool = false
var gap_at: float = 0.0
var gap: float = 0.0
## True once it has touched Iri. Read by the phase that sent it.
var touched: bool = false
var finished: Callable = Callable()
var _tell: float = 1.2
var _spec: Dictionary
var _start: float = 4.2
var _speed: float = 7.0
var _low: MeshInstance3D
var _high: MeshInstance3D
var _mark: MeshInstance3D


static func make(in_world: Node) -> PaperWave:
	var w: PaperWave = PaperWave.new()
	w.world = in_world
	return w


func _ready() -> void:
	_low = _sheet(HallArt.wave_mesh(72, 1, 3))
	_high = _sheet(HallArt.wave_mesh(58, 7, 4))
	_mark = MeshInstance3D.new()
	var p: PlaneMesh = PlaneMesh.new()
	p.size = Vector2.ONE * 50.0
	_mark.mesh = p
	_mark.material_override = Art.own("hall_mark")
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.position.y = 0.11
	_mark.sorting_offset = 2.0
	add_child(_mark)
	stop()


func _sheet(mesh: ArrayMesh) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Art.own("hall_paper")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-26, -1, -26), Vector3(52, 9, 52))
	add_child(m)
	return m


func send(spec: Dictionary, tell_s: float, gap_angle: float = 0.0) -> void:
	_spec = spec
	_tell = tell_s
	tall = not spec.has("speed")
	gap = deg_to_rad(float(spec.get("gap_deg", 0.0))) / 2.0
	gap_at = gap_angle
	_speed = float(spec["speed"]) if spec.has("speed") else (float(spec["max"]) - _start) / float(spec["seconds"])
	touched = false
	time = 0.0
	radius = _start
	step = Step.TELL
	visible = true
	Audio.play("tell_flood" if tall else "tell_ring", global_position)
	_draw()


func stop() -> void:
	step = Step.IDLE
	visible = false


func is_busy() -> bool:
	return step != Step.IDLE


func charge() -> float:
	## 0 to 1 through the warning, 1 while it runs.
	return clampf(time / _tell, 0.0, 1.0) if step == Step.TELL else (1.0 if step == Step.RUN else 0.0)


func tick(delta: float) -> void:
	if step == Step.IDLE:
		return
	time += delta
	if step == Step.TELL:
		if time >= _tell:
			time = 0.0
			step = Step.RUN
			Audio.play("paper_wave", global_position)
			Events.shake.emit(0.3 if tall else 0.15)
	else:
		radius = _start + time * _speed
		_touch()
		if radius >= float(_spec["max"]):
			stop()
			if finished.is_valid():
				finished.call()
			return
	_draw()


func top() -> float:
	## How high Iri must be, measured from the floor of the hall.
	return float(_spec["height"]) + (float(SortingHall.spec("LEDGE_1_1")[2]) if tall else 0.0)


func _touch() -> void:
	var p: Player = world.player
	var at: Vector3 = to_local(p.global_position)
	if touched or absf(Geo.flat(at).length() - radius) > float(_spec["width"]) / 2.0 or at.y > top():
		return
	if gap > 0.0 and absf(angle_difference(atan2(at.x, at.z), gap_at)) < gap:
		return
	touched = p.combat.hurt(_spec["damage"]) or touched


func _draw() -> void:
	var running: bool = step == Step.RUN
	var grow: float = charge()
	for m: MeshInstance3D in [_low, _high]:
		m.visible = m == (_high if tall else _low)
		var mat: ShaderMaterial = m.material_override
		mat.set_shader_parameter("radius", radius if running else _start - 0.5 + 0.35 * sin(time * 9.0) * grow)
		mat.set_shader_parameter("tall", (top() + 0.7 if tall else 0.95) * (1.0 if running else 0.25 + 0.6 * grow))
		mat.set_shader_parameter("gap_at", gap_at)
		mat.set_shader_parameter("gap_width", gap * 0.92)
		mat.set_shader_parameter("fade", clampf((float(_spec["max"]) - radius) * 0.5, 0.0, 1.0) if running else 1.0)
	var k: ShaderMaterial = _mark.material_override
	var wide: float = 25.0
	k.set_shader_parameter("radius", (radius if running else lerpf(1.0, _start + 0.4, grow)) / wide)
	k.set_shader_parameter("width", float(_spec["width"]) * 0.45 / wide)
	k.set_shader_parameter("gap_at", gap_at)
	k.set_shader_parameter("gap_width", gap)
	k.set_shader_parameter("fade", 1.0 if running else 0.35 + 0.65 * grow)
