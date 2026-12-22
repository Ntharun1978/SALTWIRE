class_name BellGlow
extends RefCounted
## Every lamp, window and reflection in Bellwake. One number lights them in a wave from the harbour mouth to the spire.

const DARK: float = 0.0
const FULL: float = 1.4

var wave: float = DARK
var _mats: Array[ShaderMaterial] = []
var _map: ImageTexture
var _rect: Vector4 = Vector4(0, 0, 1, 1)


func own(id: String, params: Dictionary = {}) -> ShaderMaterial:
	var m: ShaderMaterial = Art.own(id)
	var at: Array = BellwakePlan.spec()["mouth"]
	var p: Vector3 = Data.origin("bellwake") + Geo.to_world(at[0], at[1])
	m.set_shader_parameter("mouth", Vector2(p.x, p.z))
	m.set_shader_parameter("wave", wave)
	m.set_shader_parameter("calm", 0.8 if Settings.get_value("reduced_motion") else 0.0)
	m.set_shader_parameter("glow_map", _map)
	m.set_shader_parameter("glow_rect", _rect)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	_mats.append(m)
	return m


static func warm() -> Color:
	## What a lamp's light does to timber and faces. Deeper than the lamp itself, which looks nearly white.
	return Art.c("bell_hearth") * Color(1.0, 0.84, 0.66)


func set_wave(v: float) -> void:
	wave = v
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("wave", v)


func set_calm(v: float) -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("calm", v)


func map_lamps(lamps: Array[Dictionary]) -> void:
	## Paints the light of every lamp into a picture of the town from above, which timber and walls look up.
	## Left the streets, right everything higher than 12 m.
	const PX: int = 256
	const HALF_M: float = 132.0
	var mid: Array = BellwakePlan.spec()["centre"]
	var west: Vector3 = Data.origin("bellwake") + Geo.to_world(float(mid[0]) - HALF_M, float(mid[1]) + HALF_M)
	var sum: PackedVector3Array = []
	sum.resize(PX * PX * 2)
	var texel: float = HALF_M * 2.0 / PX
	for l: Dictionary in lamps:
		var at: Vector3 = l["at"]
		var half: int = PX if at.y > 12.0 else 0
		var tone: Color = (warm() if l["warm"] else Art.c("bell_lantern")).srgb_to_linear()
		var reach: float = (2.6 + float(l["size"]) * 1.7) / texel
		var c: Vector2 = Vector2(at.x - west.x, at.z - west.z) / texel - Vector2.ONE * 0.5
		var power: float = (1.25 if l["warm"] else 0.6) * minf(float(l["size"]) / 2.0, 1.4)
		for y: int in range(maxi(ceili(c.y - reach), 0), mini(floori(c.y + reach), PX - 1) + 1):
			for x: int in range(maxi(ceili(c.x - reach), 0), mini(floori(c.x + reach), PX - 1) + 1):
				var fall: float = 1.0 - Vector2(x, y).distance_squared_to(c) / (reach * reach)
				if fall > 0.0:
					sum[y * PX * 2 + half + x] += Vector3(tone.r, tone.g, tone.b) * fall * fall * power
	var bytes: PackedByteArray = []
	bytes.resize(PX * PX * 6)
	for i: int in PX * PX * 2:
		for axis: int in 3:
			# Many lamps together never burn out: light saturates softly.
			bytes[i * 3 + axis] = int(255.0 * (1.0 - exp(-sum[i][axis] * 0.62)))
	_map = ImageTexture.create_from_image(Image.create_from_data(PX * 2, PX, false, Image.FORMAT_RGB8, bytes))
	_rect = Vector4(west.x, west.z, HALF_M * 2.0, HALF_M * 2.0)
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("glow_map", _map)
		m.set_shader_parameter("glow_rect", _rect)
