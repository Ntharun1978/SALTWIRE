class_name Art
## Shared materials and the scenery palette from data/colours_r1.json.

## Materials for solid.gdshader. The number travels in vertex alpha, see `mat`.
const PLANK: float = 0.9
const BLOCK: float = 0.8
const TILE: float = 0.7
const PLASTER: float = 0.6
const BRASS: float = 0.5
const CLOTH: float = 0.4
const BARK: float = 0.3
const GLOW: float = 0.2
const PAVING: float = 0.1
const ROCK: float = 0.0
const TEXTURES: Array[String] = ["paint", "water", "leaves", "blades", "clouds", "rock_tex", "grit_tex"]

static var _mats: Dictionary = {}


static func c(id: String) -> Color:
	return Color(Data.file("colours_r1")["scenery"][id])


static func mat(id: String, kind: float) -> Color:
	## A palette colour that also carries its material.
	return Color(c(id), kind)


static func sky(id: String) -> Color:
	return Color(Data.file("colours_r1")["sky"][id])


static func vermilion() -> Color:
	## Iri's cape and the RETURNED stamp only.
	return Color(Data.file("palette")["reserved"]["vermilion"])


static func signal_yellow() -> Color:
	## Links, rings and pulses only.
	return Color(Data.file("palette")["reserved"]["signal"])


static func shader(id: String) -> ShaderMaterial:
	if not _mats.has(id):
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = load("res://scripts/art/%s.gdshader" % id)
		_fill(m)
		_mats[id] = m
	return _mats[id]


static func _fill(m: ShaderMaterial) -> void:
	## Uniforms named after a palette colour or a shared texture get it by themselves.
	var palette: Dictionary = Data.file("colours_r1")["scenery"]
	var air: Dictionary = Data.file("colours_r1")["sky"]
	for u: Dictionary in m.shader.get_shader_uniform_list():
		var id: String = u["name"]
		if id in TEXTURES:
			m.set_shader_parameter(id, load("res://assets/textures/%s.png" % id))
		elif u["type"] == TYPE_COLOR and air.has(id):
			m.set_shader_parameter(id, Color(air[id]))
		elif u["type"] == TYPE_COLOR and palette.has(id):
			m.set_shader_parameter(id, Color(palette[id]))


static func solid() -> ShaderMaterial:
	return shader("solid")


static func own(id: String) -> ShaderMaterial:
	## A separate copy, for things that change their own parameters.
	return shader(id).duplicate()


static func hide_beyond(root: Node, metres: float) -> void:
	## Stops drawing small moving things that are far away.
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		n.visibility_range_end = metres


static func set_calm(amount: float) -> void:
	## Reduced motion slows wind and water everywhere.
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("calm", amount)


static func release_all() -> void:
	_mats.clear()
