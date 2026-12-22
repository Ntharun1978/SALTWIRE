class_name Breakfast
extends Node3D
## The recording: a woman, a table and two bowls, over and over. Three versions of the same morning.
## "loop" restarts after the second bowl. "parcel" goes on to the parcels. "finish" runs to the dropped bowl and the door.

signal ended

var mode: String = "loop"
var time: float = 0.0
var mother: PersonModel
var bowls: Array[Node3D] = []
var parcels: Node3D
var _mat: ShaderMaterial
var _said: bool = false


static func make(version: String) -> Breakfast:
	var b: Breakfast = Breakfast.new()
	b.mode = version
	return b


func _ready() -> void:
	_mat = Art.own("recording")
	_mat.set_shader_parameter("light", Art.c("glass_pale"))
	_mat.set_shader_parameter("dark", Art.c("glass_blue"))
	var looks: Dictionary = Data.file("people_looks_r1") if FileAccess.file_exists("res://data/people_looks_r1.json") else {}
	mother = PersonModel.make(looks.get("Mother", {}))
	add_child(mother)
	mother.play("work")
	for i: int in 2:
		var n: Node3D = Node3D.new()
		var k: MeshKit = MeshKit.new(i)
		KilnParts.bowl(k, Art.c("salt"), "none")
		n.add_child(k.node(_mat, false))
		add_child(n)
		bowls.append(n)
	parcels = Node3D.new()
	var p: MeshKit = MeshKit.new()
	for x: float in [-0.62, 0.62]:
		p.box(Vector3(x, 1.0, 0.1), Vector3(0.52, 0.32, 0.4), Art.c("paper"))
		p.box(Vector3(x, 1.0, 0.1), Vector3(0.06, 0.34, 0.42), Art.c("cobalt"))
	parcels.add_child(p.node(_mat, false))
	add_child(parcels)
	for x: float in [-0.62, 0.62]:
		var number: Label3D = Label3D.new()
		number.text = "44-1204"
		number.font_size = 40
		number.pixel_size = 0.0028
		number.modulate = Art.c("ink")
		number.outline_size = 0
		number.position = Vector3(x + 0.05, 1.17, 0.12)
		number.rotation.x = -PI / 2.0
		parcels.add_child(number)
	_tint(mother)
	play(mode)


func _tint(n: Node) -> void:
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func play(version: String) -> void:
	mode = version
	time = 0.0
	_said = false


func _ease(from: float, to: float) -> float:
	return smoothstep(from, to, time)


func _process(delta: float) -> void:
	time += delta
	parcels.visible = mode == "parcel"
	# Behind the table, to the left seat, to the right seat, then to the window.
	var at: Vector3 = Vector3(-0.7, 0, -0.95).lerp(Vector3(0.7, 0, -0.95), _ease(3.2, 4.6))
	var turn: float = PI
	if mode == "loop":
		at = at.lerp(Vector3(1.4, 0, -4.4), _ease(8.0, 10.0))
		turn = lerpf(PI, 0.0, _ease(7.6, 8.4))
		if time > 14.0:
			play("loop")
	elif mode == "finish":
		at = at.lerp(Vector3(7.0, 0, 1.6), _ease(9.5, 14.0))
		turn = lerp_angle(PI, -PI / 2.0, _ease(9.0, 9.8))
		if time > 7.0 and not _said:
			_said = true
			Audio.play("bowl_break", global_position)
		if time > 14.2:
			mother.visible = false
			ended.emit()
			set_process(false)
	mother.position = at + Vector3.UP * 0.03 * absf(sin(time * 5.0)) * _ease(3.2, 3.6) * (1.0 - _ease(4.4, 4.8))
	mother.rotation.y = turn
	mother.rotation.x = 0.16 * (sin(_ease(1.0, 2.0) * PI) + sin(_ease(5.0, 6.0) * PI))
	_bowl(0, 1.0, Vector3(-0.62, 0.82, 0.2))
	_bowl(1, 5.0, Vector3(0.62, 0.82, 0.2))
	_mat.set_shader_parameter("show", 0.0 if mode == "loop" and time > 13.7 else 1.0)


func _bowl(i: int, down: float, spot: Vector3) -> void:
	var b: Node3D = bowls[i]
	var hand: Vector3 = mother.position + Vector3(0, 1.15, 0.5)
	b.visible = time > down - 0.8 and mode != "parcel"
	b.position = hand.lerp(spot, _ease(down, down + 0.8))
	b.rotation = Vector3.ZERO
	if i == 1 and mode == "loop":
		b.rotation.x = 1.5 * sin(_ease(6.2, 7.4) * PI)
		b.position.y += 0.5 * sin(_ease(6.2, 7.4) * PI)
	elif i == 1 and mode == "finish" and time > 6.3:
		var fall: float = clampf((time - 6.3) / 0.7, 0.0, 1.0)
		b.position += Vector3(0.7 * fall, -0.8 * fall * fall, 0.4 * fall)
		b.rotation.z = -2.6 * fall
		b.scale = Vector3(1.4, 0.35, 1.4) if fall >= 1.0 else Vector3.ONE
