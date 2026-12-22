class_name BellGlow
extends RefCounted
## Every lamp, window and reflection in Bellwake. One number lights them in a wave from the harbour mouth to the spire.

const DARK: float = 0.0
const FULL: float = 1.4

var wave: float = DARK
var _mats: Array[ShaderMaterial] = []


func own(id: String, params: Dictionary = {}) -> ShaderMaterial:
	var m: ShaderMaterial = Art.own(id)
	var at: Array = BellwakePlan.spec()["mouth"]
	var p: Vector3 = Data.origin("bellwake") + Geo.to_world(at[0], at[1])
	m.set_shader_parameter("mouth", Vector2(p.x, p.z))
	m.set_shader_parameter("wave", wave)
	m.set_shader_parameter("calm", 0.8 if Settings.get_value("reduced_motion") else 0.0)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	_mats.append(m)
	return m


func set_wave(v: float) -> void:
	wave = v
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("wave", v)


func set_calm(v: float) -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("calm", v)
