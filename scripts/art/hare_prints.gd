class_name HarePrints
extends MultiMeshInstance3D
## Square footprints in the yard sand. Only something with weight leaves them.

const KEEP: int = 48

var _born: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _clock: float = 0.0
var _hint: float = 0.0


func _init() -> void:
	var q: PlaneMesh = PlaneMesh.new()
	q.size = Vector2(0.44, 0.44)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = q
	multimesh.instance_count = KEEP
	_born.resize(KEEP)
	_born.fill(-99.0)
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sorting_offset = 1.0
	custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 10, 60))


func press(at: Vector3, yaw: float) -> void:
	## Four square feet, pressed at once.
	var turn: Basis = Basis(Vector3.UP, yaw)
	for foot: Vector2 in [Vector2(-0.56, 0.5), Vector2(0.56, 0.5), Vector2(-0.3, -0.95), Vector2(0.3, -0.95)]:
		multimesh.set_instance_transform(_next, Transform3D(turn, at + turn * Vector3(foot.x, 0.05, foot.y) - global_position))
		_born[_next] = _clock
		_next = (_next + 1) % KEEP


func point_out() -> void:
	## The newest prints glow for a moment, so a wrong guess teaches something.
	_hint = 4.0


func clear() -> void:
	_born.fill(-99.0)


func _process(delta: float) -> void:
	_clock += delta
	_hint = maxf(_hint - delta, 0.0)
	for i: int in KEEP:
		var c: Color = Color(Art.c("basalt"), 0.62 * clampf(1.0 - (_clock - _born[i] - 9.0) / 4.0, 0.0, 1.0))
		if _hint > 0.0 and posmod(_next - 1 - i, KEEP) < 4:
			c = Color(1, 1, 1, 0.65 + 0.35 * sin(_clock * 9.0))
		multimesh.set_instance_color(i, c)
