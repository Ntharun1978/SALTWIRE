class_name GroundCover
extends Node3D
## Grass, ferns, flowers and pebbles around the camera on one island. One draw call each: the vertex shader
## finds the ground, see cover.gdshaderinc. Kinds and amounts are in data/dressing_*.json.

var terrain: Terrain
## The island's own light and haze, read by SeaSky.
var air: Dictionary = {}
## Ground height, for the mist as well as the plants.
var heights: ImageTexture
var _kinds: Array[MultiMeshInstance3D] = []


func setup(t: Terrain, ground: ImageTexture) -> void:
	terrain = t
	heights = ground
	var cover: ImageTexture = t.cover.texture()
	var spec: Dictionary = Dressing.block(t.area)
	air = spec.get("air", {})
	for k: Dictionary in spec.get("cover", []):
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _mesh(k["shape"])
		mm.instance_count = int(k["count"])
		mm.buffer = seeds(int(k["count"]), int(k["seed"]))
		var i: MultiMeshInstance3D = MultiMeshInstance3D.new()
		i.multimesh = mm
		i.custom_aabb = AABB(Vector3(-400, -10, -400), Vector3(800, 80, 800))
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m: ShaderMaterial = Art.own("grass" if k["shape"] == "grass" else "sprig")
		Dressing.tint(m, spec)
		m.set_shader_parameter("ground_map", ground)
		m.set_shader_parameter("cover_map", cover)
		m.set_shader_parameter("rect", Vector4(t.centre.x, t.centre.z, t.half * 2.0, t.count - 1))
		m.set_shader_parameter("span", k["span_m"])
		m.set_shader_parameter("size", k["size"])
		m.set_shader_parameter("want", k["want"])
		if k["shape"] != "grass":
			m.set_shader_parameter("tint_a", Art.c(k["tints"][0]))
			m.set_shader_parameter("tint_b", Art.c(k["tints"][1]))
			m.set_shader_parameter("likes", Vector3(k["likes"][0], k["likes"][1], k["likes"][2]))
			m.set_shader_parameter("stiff", 1.0 if k["shape"] == "pebble" else 0.0)
		i.material_override = m
		i.set_meta("shape", k["shape"])
		i.set_meta("span", float(k["span_m"]))
		add_child(i)
		_kinds.append(i)


func bloom(after: Dictionary) -> void:
	## {"air": {...}, "grow": {"flower": [share, size]}} for a restored island.
	air = air.merged(after.get("air", {}), true)
	for i: MultiMeshInstance3D in _kinds:
		var g: Array = after.get("grow", {}).get(i.get_meta("shape"), [])
		if not g.is_empty():
			i.material_override.set_shader_parameter("want", g[0])
			i.material_override.set_shader_parameter("size", g[1])


func thin(share: float) -> void:
	## Draws only a share of the plants, for phones that need it.
	for i: MultiMeshInstance3D in _kinds:
		i.multimesh.visible_instance_count = int(i.multimesh.instance_count * share)


func set_calm(amount: float) -> void:
	for i: MultiMeshInstance3D in _kinds:
		i.material_override.set_shader_parameter("calm", amount)


func follow(cam: Camera3D) -> void:
	var at: Vector3 = cam.global_position
	var near: bool = terrain.covers(at) or Geo.flat_distance(at, terrain.centre) < terrain.half + 12.0
	visible = near and at.y < terrain.height_at(at) + 45.0
	if not visible:
		return
	global_position = Vector3(at.x, 0, at.z)
	var ahead: Vector3 = Geo.flat(-cam.global_basis.z)
	var walker: Vector3 = App.world.player.global_position if App.world != null and App.world.player != null else at
	for i: MultiMeshInstance3D in _kinds:
		var m: ShaderMaterial = i.material_override
		m.set_shader_parameter("middle", at + ahead * float(i.get_meta("span")) * 0.40)
		m.set_shader_parameter("walker", walker)


static func seeds(n: int, seed_value: int) -> PackedFloat32Array:
	## Places on a jittered grid, so the ground is covered evenly. They are shuffled: any first part also covers it.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var side: int = ceili(sqrt(n))
	var order: Array = range(n)
	for i: int in range(n - 1, 0, -1):
		var j: int = rng.randi() % (i + 1)
		var kept: int = order[i]
		order[i] = order[j]
		order[j] = kept
	var out: PackedFloat32Array = []
	out.resize(n * 16)
	for i: int in n:
		var k: int = i * 16
		out[k] = 1.0
		out[k + 5] = 1.0
		out[k + 10] = 1.0
		out[k + 12] = (order[i] % side + rng.randf()) / side
		out[k + 13] = (floorf(float(order[i]) / side) + rng.randf()) / side
		out[k + 14] = rng.randf()
		out[k + 15] = rng.randf()
	return out


func _mesh(shape: String) -> ArrayMesh:
	var k: FloraKit = FloraKit.new(3)
	match shape:
		"grass":
			return _tuft()
		"fern":
			k.fern(6, 0.75)
		"broad":
			k.broad_plant(5, 0.8)
		"flower":
			k.flowers(5)
		"pebble":
			k.pebbles()
	return k.commit_bare()


func _tuft() -> ArrayMesh:
	## Two crossed cards that bow outward, a little loose, so the drawn blades never stand in a line.
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	for i: int in 2:
		var a: float = i * PI * 0.5 + 0.3
		var side: Vector3 = Vector3(cos(a), 0, sin(a)) * 0.56
		var out: Vector3 = Vector3(-sin(a), 0, cos(a)) * (0.10 if i == 0 else -0.12)
		for s: int in 2:
			var y0: float = s * 0.5
			var foot: Vector3 = out * (1.0 + y0 * y0 * 2.6) + Vector3.UP * y0 * 0.60
			var head: Vector3 = out * (1.0 + (y0 + 0.5) * (y0 + 0.5) * 2.6) + Vector3.UP * (y0 + 0.5) * 0.60
			v.append_array([foot - side, foot + side, head + side, foot - side, head + side, head - side])
			uv.append_array([Vector2(0.01, y0), Vector2(0.99, y0), Vector2(0.99, y0 + 0.5), Vector2(0.01, y0), Vector2(0.99, y0 + 0.5), Vector2(0.01, y0 + 0.5)])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
