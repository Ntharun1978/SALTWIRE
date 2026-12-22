class_name Art
## Shared materials and the scenery palette from data/colours_r1.json.

static var _mats: Dictionary = {}


static func c(id: String) -> Color:
	return Color(Data.file("colours_r1")["scenery"][id])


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
		_mats[id] = m
	return _mats[id]


static func solid() -> ShaderMaterial:
	return shader("solid")


static func own(id: String) -> ShaderMaterial:
	## A separate copy, for things that change their own parameters.
	return shader(id).duplicate()


static func release_all() -> void:
	_mats.clear()
