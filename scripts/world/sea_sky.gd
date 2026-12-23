class_name SeaSky
extends Node3D
## Sun, painted sky, haze and the sea. The dome and the sea follow the camera.

const SUN_YAW: float = -52.0
const SUN_PITCH: float = -41.0
## The shore map covers this many metres, measured from the Quay: west, east, south, north.
const WORLD_M: Array[float] = [-1000.0, 1100.0, -900.0, 1200.0]
const TEXEL_M: float = 3.0
const SHORE_LOW: float = -6.0
const SHORE_HIGH: float = 2.0

var sea: MeshInstance3D
var dome: MeshInstance3D
var sun: DirectionalLight3D
var env: Environment
var air: SeaAir
var banks: MistBanks
var plants: Array[GroundCover] = []
## Air of a large room Iri stands in, with the same keys as an island's `air`. Empty outdoors.
var room: Dictionary = {}
var _first: bool = true
var _painted: Array = []
var _calm: float = 0.0
var _shore: PackedByteArray = []
var _shore_size: Vector2i
var _shore_map: ImageTexture


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(SUN_PITCH, SUN_YAW, 0)
	sun.light_color = Art.sky("sun")
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 78.0
	sun.directional_shadow_split_1 = 0.26
	sun.directional_shadow_fade_start = 0.75
	sun.shadow_blur = 1.4
	sun.shadow_normal_bias = 1.6
	add_child(sun)
	_environment()
	var dir: Vector3 = sun.basis.z
	dome = _follower(_dome_mesh(), "sky_dome")
	# It writes no depth, so it draws with the see-through things: first, or it would paint over light and cloth in front of it.
	dome.material_override.render_priority = -110
	sea = _follower(_sea_mesh(), "sea")
	var m: ShaderMaterial = sea.material_override
	_shore_size = Vector2i(int((WORLD_M[1] - WORLD_M[0]) / TEXEL_M), int((WORLD_M[3] - WORLD_M[2]) / TEXEL_M))
	_shore.resize(_shore_size.x * _shore_size.y)
	_shore_map = ImageTexture.create_from_image(_shore_image())
	m.set_shader_parameter("shore", _shore_map)
	m.set_shader_parameter("shore_rect", Vector4(WORLD_M[0], -WORLD_M[3], _shore_size.x * TEXEL_M, _shore_size.y * TEXEL_M))
	m.set_shader_parameter("deep", Art.sky("sea_deep"))
	m.set_shader_parameter("mid", Art.sky("sea_mid"))
	m.set_shader_parameter("shallow", Art.sky("sea_shallow"))
	for f: MeshInstance3D in [dome, sea]:
		f.material_override.set_shader_parameter("middle_air", Art.sky("mid"))
		f.material_override.set_shader_parameter("sun_dir", dir)
	dome.material_override.set_shader_parameter("wind", SeaAir.WIND.normalized())
	air = SeaAir.new(self)
	add_child(air)
	banks = MistBanks.new()
	add_child(banks)
	_apply_settings("")
	Events.settings_changed.connect(_apply_settings)


func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Art.sky("low")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Art.sky("ambient")
	env.fog_enabled = true
	env.fog_light_color = Art.sky("fog")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.tonemap_exposure = 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.14
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _follower(mesh: ArrayMesh, shader: String) -> MeshInstance3D:
	var i: MeshInstance3D = MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = Art.own(shader)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-1600, -1600, -1600), Vector3(3200, 3200, 3200))
	add_child(i)
	return i


func _dome_mesh() -> ArrayMesh:
	var s: SphereMesh = SphereMesh.new()
	s.radius = 1500.0
	s.height = 3000.0
	s.radial_segments = 24
	s.rings = 12
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.get_mesh_arrays())
	return m


func _sea_mesh() -> ArrayMesh:
	## Rings that widen with distance: fine enough for swell near the camera, cheap at the horizon.
	var v: PackedVector3Array = [Vector3.ZERO]
	var idx: PackedInt32Array = []
	var seg: int = 60
	var radii: Array[float] = []
	var r: float = 1.5
	while r < 1560.0:
		radii.append(r)
		r += maxf(1.6, r * 0.105)
	radii.append(1590.0)
	for q: float in radii:
		for j: int in seg:
			v.append(Vector3(cos(TAU * j / seg) * q, 0, sin(TAU * j / seg) * q))
	for j: int in seg:
		idx.append_array([0, 1 + j, 1 + (j + 1) % seg])
	for i: int in radii.size() - 1:
		for j: int in seg:
			var a: int = 1 + i * seg + j
			var b: int = 1 + i * seg + (j + 1) % seg
			idx.append_array([a, a + seg, b, b, a + seg, b + seg])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func paint_sky(tones: Dictionary, pitch: float) -> void:
	## The colours of the air above this place and the height of its sun. Only what has changed is sent on.
	var now: Array = [tones["sky_top"], tones["sky_mid"], tones["sky_low"], tones["sun"], snappedf(pitch, 0.02)]
	if now == _painted:
		return
	_painted = now
	sun.rotation_degrees = Vector3(now[4], SUN_YAW, 0)
	for f: MeshInstance3D in [dome, sea]:
		var m: ShaderMaterial = f.material_override
		m.set_shader_parameter("top", now[0])
		m.set_shader_parameter("middle_air", now[1])
		m.set_shader_parameter("low", now[2])
		m.set_shader_parameter("sun", now[3])
		m.set_shader_parameter("sun_dir", sun.basis.z)


func _apply_settings(_key: String) -> void:
	sun.shadow_enabled = Settings.get_value("shadows")
	var rich: bool = Settings.get_value("rich_detail")
	sun.directional_shadow_max_distance = 78.0 if rich else 46.0
	# Four samples or none: every phone chip has those two, and some lack the step between.
	App.get_tree().root.msaa_3d = Viewport.MSAA_4X if rich else Viewport.MSAA_DISABLED
	for p: GroundCover in plants:
		p.thin(1.0 if rich else 0.45)
	_calm = 0.8 if Settings.get_value("reduced_motion") else 0.0
	var calm: float = _calm
	Art.set_calm(calm)
	air.set_calm(calm)
	for f: MeshInstance3D in [dome, sea]:
		f.material_override.set_shader_parameter("calm", calm)
	for p: GroundCover in plants:
		p.set_calm(calm)


func add_shore(_slot: String, t: Terrain) -> void:
	## Any number of islands. Each is pressed into the shared shore map and gets its own ground cover.
	_press(t)
	_shore_map.update(_shore_image())
	var g: GroundCover = GroundCover.new()
	add_child(g)
	g.setup(t, t.height_texture())
	plants.append(g)
	_apply_settings("")


func _shore_image() -> Image:
	return Image.create_from_data(_shore_size.x, _shore_size.y, false, Image.FORMAT_R8, _shore)


func _press(t: Terrain) -> void:
	## Where two islands' squares overlap, the higher ground wins.
	var side: int = int(t.half * 2.0 / TEXEL_M)
	var img: Image = Image.create_from_data(t.count, t.count, false, Image.FORMAT_R8, t.shore_bytes(SHORE_LOW, SHORE_HIGH))
	img.resize(side, side, Image.INTERPOLATE_BILINEAR)
	var part: PackedByteArray = img.get_data()
	var west: int = roundi((t.centre.x - t.half - WORLD_M[0]) / TEXEL_M)
	var top: int = roundi((t.centre.z - t.half + WORLD_M[3]) / TEXEL_M)
	for j: int in side:
		var y: int = top + j
		if y < 0 or y >= _shore_size.y:
			continue
		for i: int in range(maxi(0, -west), mini(side, _shore_size.x - west)):
			var k: int = y * _shore_size.x + west + i
			var v: int = part[j * side + i]
			if v > _shore[k]:
				_shore[k] = v


func glow_from() -> Vector3:
	## Where the brightest light stands, as the sea sees it: the sun, or the moon over Bellwake.
	var v: Variant = sea.material_override.get_shader_parameter("sun_dir")
	return v if v is Vector3 else sun.basis.z


func ground_here(at: Vector3) -> GroundCover:
	for g: GroundCover in plants:
		if Geo.flat_distance(at, g.terrain.centre) < g.terrain.half + 60.0:
			return g
	return null


func _process(delta: float) -> void:
	var c: Camera3D = get_viewport().get_camera_3d()
	if c == null:
		return
	var k: float = 1.0 if _first else 1.0 - exp(-(0.8 if room.is_empty() else 2.5) * delta)
	_first = false
	air.breathe(c.global_position, delta, room, k)
	banks.follow(c.global_position, ground_here(c.global_position), float(air.now["cards"]), _calm)
	dome.global_position = c.global_position
	sea.global_position = Vector3(c.global_position.x, 0.0, c.global_position.z)
	for g: GroundCover in plants:
		g.follow(c)
