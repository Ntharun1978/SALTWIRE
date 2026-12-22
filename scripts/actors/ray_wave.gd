class_name RayWave
extends Node3D
## A waist-high wave of cloth that rolls out over the stage. One stretch of it is missing, and that is the way through.

var tune: Dictionary
var radius: float = 0.0
var _going: bool = false
var _gap: float = 0.0
var _centre: Vector3
var _mesh: MeshInstance3D
var _mark: FloorMark


func _ready() -> void:
	top_level = true
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _curtain()
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_mark = FloorMark.make("ring", Vector2.ONE * float(tune["wave_max"]) * 2.0)
	_mark.param("width", 0.03)
	add_child(_mark)
	stop()


func _curtain() -> ArrayMesh:
	## Unit radius, one metre tall, open around local +X.
	var k: MeshKit = MeshKit.new(8)
	var half: float = deg_to_rad(float(tune["wave_gap_deg"])) / 2.0
	var n: int = 44
	for i: int in n:
		var a: float = lerpf(half, TAU - half, float(i) / n)
		var b: float = lerpf(half, TAU - half, float(i + 1) / n)
		var r0: float = 1.02 if i % 2 == 0 else 0.985
		var r1: float = 0.985 if i % 2 == 0 else 1.02
		var p: Vector3 = Vector3(cos(a) * r0, 0, -sin(a) * r0)
		var q: Vector3 = Vector3(cos(b) * r1, 0, -sin(b) * r1)
		k.sheet(p, q, q * 0.98 + Vector3.UP * 0.75, p * 0.98 + Vector3.UP * 0.75, Art.c("fold_sky") if i % 2 == 0 else Art.c("fold_sky_deep"))
		k.sheet(p * 0.98 + Vector3.UP * 0.75, q * 0.98 + Vector3.UP * 0.75, q * 1.03 + Vector3.UP, p * 1.03 + Vector3.UP, Art.c("cream"))
	return k.commit()


func arm(centre: Vector3, gap_angle: float) -> void:
	_centre = centre
	_gap = gap_angle
	_going = false
	radius = float(tune["wave_from"])


func warn(t: float) -> void:
	## Rises in place, so the break is known before it moves.
	_show(t)
	_mark.show_at(_centre)
	_mark.param("radius", radius / float(tune["wave_max"]))


func release() -> void:
	_going = true


func stop() -> void:
	_going = false
	visible = false
	_mark.visible = false


func _show(high: float) -> void:
	visible = true
	global_position = _centre
	_mesh.rotation.y = _gap
	_mesh.scale = Vector3(radius, maxf(high, 0.05) * float(tune["wave_high"]), radius)


func _physics_process(delta: float) -> void:
	if not _going:
		return
	radius += float(tune["wave_speed"]) * delta
	_show(1.0)
	_mark.show_at(_centre)
	_mark.param("radius", radius / float(tune["wave_max"]))


func finished() -> bool:
	return _going and radius >= float(tune["wave_max"])


func in_gap(at: Vector3) -> bool:
	var to: Vector3 = Geo.flat(at - _centre)
	return absf(angle_difference(atan2(-to.z, to.x), _gap)) < deg_to_rad(float(tune["wave_gap_deg"])) / 2.0


func gap_dir() -> Vector3:
	return Vector3(cos(_gap), 0, -sin(_gap))


func touches(at: Vector3) -> bool:
	return _going and absf(Geo.flat_distance(at, _centre) - radius) < 0.45 and at.y - _centre.y < float(tune["wave_high"]) * 0.8 and not in_gap(at)
