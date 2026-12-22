class_name FrostWall
extends Node3D
## Condensation on the cold tiles of the yard. The true hare shows up in it as a dark shape.

var _sheet: MeshInstance3D
var _hare: MeshInstance3D
var _white: float = 0.0
var _want: float = 0.0
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = _paint(Color(Art.c("glass_pale"), 0.0))
	_sheet = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(9.2, 5.0)
	_sheet.mesh = q
	_sheet.material_override = _mat
	_sheet.position.y = 2.6
	add_child(_sheet)
	var k: MeshKit = MeshKit.new()
	var c: Color = Art.c("glass_deep")
	for b: Array in [[-0.45, 1.05, 1.0, 0.75], [0.5, 1.25, 0.75, 0.6], [1.15, 1.95, 0.42, 0.34], [1.45, 1.85, 0.3, 0.22], [-1.45, 1.2, 0.24, 0.24], [-0.7, 0.35, 0.65, 0.2], [0.85, 0.5, 0.14, 0.5]]:
		k.ball(Vector3(b[0], b[1], 0.03), Vector3(b[2], b[3], 0.02), c, 14, 6)
	for x: float in [0.62, 0.95]:
		k.push(Transform3D(Basis(Vector3.BACK, 0.32), Vector3(x + 0.05, 2.85, 0.03)))
		k.ball(Vector3.ZERO, Vector3(0.17, 0.72, 0.02), c, 12, 6)
		k.pop()
	_hare = k.node(_paint(c), false)
	add_child(_hare)
	clear()


func _paint(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


func draw_hare(at: Vector3) -> void:
	_want = 0.82
	_hare.visible = true
	_hare.position.x = clampf(at.x - global_position.x, -2.9, 2.9)


func clear() -> void:
	_want = 0.0
	if _hare != null:
		_hare.visible = false


func _process(delta: float) -> void:
	_white = move_toward(_white, _want, delta * 2.0)
	_sheet.visible = _white > 0.01
	_mat.albedo_color.a = _white
