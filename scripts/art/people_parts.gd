class_name PeopleParts
## The sculpted pieces and textures every person is made of. See tools/make_people.py for how they are shaped.

static var _store: PeopleStore
static var _atlas: Texture2D
static var _grain: TextureLayered


static func get_part(id: String) -> Dictionary:
	if _store == null:
		_store = load("res://assets/people/parts.res")
	return _store.parts[id]


static func has(id: String) -> bool:
	get_part("head")
	return _store.parts.has(id)


static func dress(material: Material) -> void:
	## Hands the shared textures to a figure material that does not have them yet.
	var m: ShaderMaterial = material as ShaderMaterial
	if m == null or m.get_shader_parameter("grain") != null:
		return
	if _atlas == null:
		_atlas = load("res://assets/people/atlas.png")
		_grain = load("res://assets/people/grain.png")
	m.set_shader_parameter("atlas", _atlas)
	m.set_shader_parameter("grain", _grain)


static func release_all() -> void:
	_store = null
	_atlas = null
	_grain = null
