class_name Burst
extends MeshInstance3D
## A short one-shot effect in one draw call. Burst.at(parent, position, "hit") and it cleans up after itself.
## Kinds: hit, heavy, needle, dust, paper, splash.

const LOOKS: Dictionary = {
	"hit": {"shards": 11, "reach": 0.95, "size": 0.032, "stretch": 5.0, "flash": 0.42, "puffs": 0, "life": 0.30, "fall": 0.5},
	"needle": {"shards": 7, "reach": 0.75, "size": 0.020, "stretch": 8.0, "flash": 0.28, "puffs": 0, "life": 0.22, "fall": 0.2},
	"heavy": {"shards": 20, "reach": 1.7, "size": 0.046, "stretch": 4.5, "flash": 0.80, "puffs": 7, "life": 0.42, "fall": 0.8},
	"dust": {"shards": 0, "reach": 0.55, "size": 0.16, "stretch": 1.0, "flash": 0.0, "puffs": 8, "life": 0.50, "fall": -0.25},
	"paper": {"shards": 16, "reach": 1.1, "size": 0.050, "stretch": 1.5, "flash": 0.0, "puffs": 0, "life": 0.80, "fall": 0.9},
	"splash": {"shards": 14, "reach": 0.9, "size": 0.030, "stretch": 2.6, "flash": 0.0, "puffs": 5, "life": 0.50, "fall": 1.5},
}

static var _meshes: Dictionary = {}
var _age: float = 0.0
var _life: float = 0.3


static func at(parent: Node, position_at: Vector3, kind: String = "hit") -> Burst:
	var b: Burst = Burst.new()
	var look: Dictionary = LOOKS.get(kind, LOOKS["hit"])
	b.mesh = _mesh(kind if LOOKS.has(kind) else "hit")
	b._life = look["life"]
	b.material_override = Art.own("burst")
	b.material_override.set_shader_parameter("fall", look["fall"])
	b.material_override.set_shader_parameter("soft", 1.0 if int(look["shards"]) == 0 else 0.0)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.extra_cull_margin = 2.0
	b.top_level = true
	parent.add_child(b)
	b.global_position = position_at
	b.rotation.y = randf() * TAU
	return b


func _process(delta: float) -> void:
	_age += delta / _life
	if _age >= 1.0:
		queue_free()
		return
	material_override.set_shader_parameter("age", _age)


static func _mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var look: Dictionary = LOOKS[kind]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var c: PackedColorArray = []
	var uv: PackedVector2Array = []
	var custom: PackedFloat32Array = []
	var index: PackedInt32Array = []
	var tones: Array = [Art.c("cream"), Art.c("pearl"), Art.c("mint")]
	if kind == "splash":
		tones = [Art.c("spark"), Art.c("mint"), Art.c("pearl")]
	elif kind == "paper":
		tones = [Art.c("paper"), Art.c("cream"), Art.c("linen")]
	var total: int = int(look["shards"]) + int(look["puffs"]) + (1 if float(look["flash"]) > 0.0 else 0)
	for i: int in total:
		var a: float = TAU * i * 0.618
		var dir: Vector3 = Vector3(cos(a), rng.randf_range(-0.35, 1.0), sin(a)).normalized()
		var tone: Color = tones[i % 3]
		var data: Array = [float(look["reach"]) * rng.randf_range(0.55, 1.0), float(look["size"]) * rng.randf_range(0.7, 1.25), look["stretch"], 0.0 if kind != "paper" else rng.randf_range(-2.0, 2.0)]
		var alpha: float = 1.0
		if i >= int(look["shards"]) and i < int(look["shards"]) + int(look["puffs"]):
			dir = Vector3(cos(a), 0.18, sin(a)).normalized()
			data = [float(look["reach"]) * 0.8, 0.15 if kind != "heavy" else 0.26, 1.0, 0.0]
			tone = Art.c("linen")
			alpha = 0.1
		elif i == total - 1 and float(look["flash"]) > 0.0:
			dir = Vector3.UP
			data = [0.0, look["flash"], 1.0, 0.5]
			tone = Art.c("pearl")
			alpha = 0.5
		var base: int = v.size()
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3.ZERO)
			n.append(dir)
			c.append(Color(tone.r, tone.g, tone.b, alpha))
			uv.append(q)
			custom.append_array(data)
		index.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = custom
	arrays[Mesh.ARRAY_INDEX] = index
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	_meshes[kind] = m
	return m
