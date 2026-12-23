class_name KilnGlass
extends Node3D
## Everything made of moving glass: the great ribbon, the river and the mirror on the salt.
## It hangs under the terrain, so it stays visible from the Quay while the rest of the island sleeps.

var region: RegionKiln
var heat: float = 1.0
var _hot: Array[ShaderMaterial] = []
var _salt: ShaderMaterial
static var _shared: NoiseTexture2D


func _ready() -> void:
	var stack: Vector3 = region.site("STACK")
	_furnace(stack)
	var mouth: Vector3 = stack + Vector3.UP * 25.0
	var rise: Array = []
	for q: Array in [[0, 0, -2, 1.8], [-1, 8, 1, 2.0], [3, 22, 2, 2.3], [-7, 36, -4, 2.6], [-20, 47, -2, 2.9], [-34, 51, 8, 3.0], [-44, 45, 20, 2.8],
			[-42, 34, 30, 2.5], [-28, 30, 33, 2.3], [-18, 38, 24, 2.3], [-24, 52, 10, 2.5], [-44, 62, 2, 2.6], [-68, 63, 6, 2.4], [-88, 54, 16, 2.0], [-96, 44, 22, 1.2], [-98, 39, 24, 0.2]]:
		rise.append(Vector4(mouth.x + q[0], mouth.y + q[1], mouth.z + q[2], q[3] * 2.7 if q[1] > 0 else q[3]))
	var ribbon: Array = GlassRibbon.smooth_path(rise, 2.2)
	_band(ribbon, 1.7, TAU * 1.25, 1.0, true)
	_river()
	_mirror(ribbon, stack)


func _band(path: Array, thick: float, turn: float, flow: float, far: bool) -> void:
	var m: ShaderMaterial = _molten(flow, 0.0, far)
	var n: MeshInstance3D = MeshInstance3D.new()
	n.mesh = GlassRibbon.band(path, thick, turn)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _molten(flow: float, crust: float, far: bool) -> ShaderMaterial:
	var m: ShaderMaterial = KilnGlass.material(flow, crust)
	m.set_shader_parameter("haze_far", 0.3 if far else 0.0)
	_hot.append(m)
	return m


static func material(flow: float, crust: float) -> ShaderMaterial:
	var m: ShaderMaterial = Art.own("molten")
	for pair: Array in [["core", "molten_core"], ["body", "molten"], ["rim", "molten_rim"], ["skin", "basalt"], ["cold", "glass_blue"], ["cold_deep", "glass_deep"], ["cold_light", "glass_light"]]:
		m.set_shader_parameter(pair[0], Art.c(pair[1]))
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("crust", crust)
	return m


func _furnace(stack: Vector3) -> void:
	## A bottle kiln, forty metres tall, on the highest shelf.
	var k: MeshKit = MeshKit.new(17)
	k.push(Transform3D(Basis.IDENTITY, stack - Vector3.UP * 3.0))
	var b: Color = Art.mat("brick", Art.BLOCK)
	var d: Color = Art.mat("brick_dark", Art.BLOCK)
	k.lathe([Vector2(11.5, 0), Vector2(11.2, 6), Vector2(10.2, 11), Vector2(8.0, 16), Vector2(5.4, 20), Vector2(3.9, 24), Vector2(3.5, 28), Vector2(4.1, 28.6), Vector2(4.1, 29.6), Vector2(3.0, 29.6), Vector2(2.8, 26)], 20, [d, b, b, b.lightened(0.05), b, d, d, Art.c("basalt_light"), Art.c("basalt_light"), Art.c("molten_core"), Art.c("molten")], false)
	for y: Array in [[3.0, 11.6], [8.0, 11.0], [13.0, 9.6], [18.0, 7.0]]:
		k.ring(Vector3(0, y[0], 0), Vector3.UP, y[1], 0.3, Art.c("basalt"), 20, 5)
	for i: int in 10:
		var a: float = TAU * i / 10.0
		k.push(Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
		k.box(Vector3(0, 4.5, 11.3), Vector3(1.7, 9.0, 1.5), d, null, 0.55)
		if i % 2 == 0:
			k.box(Vector3(0, 10.0, 10.55), Vector3(1.1, 1.8, 0.4), Art.c("molten_core"))
		k.pop()
	k.pop()
	add_child(k.node())


func _river() -> void:
	var line: Array = []
	for q: Vector2 in RegionKiln.RIVER:
		line.append(Vector4(q.x, 0, -q.y, 4.7))
	var from: Vector3 = Data.origin("kiln")
	var path: Array = GlassRibbon.smooth_path(line.map(func(p: Vector4) -> Vector4: return Vector4(p.x + from.x, region.terrain.height_at(Vector3(p.x + from.x, 0, p.z + from.z)), p.z + from.z, p.w)), 2.0)
	var n: MeshInstance3D = MeshInstance3D.new()
	n.mesh = GlassRibbon.sheet(path, region.terrain, 0.16)
	n.material_override = _molten(0.5, 1.0, false)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _mirror(ribbon: Array, stack: Vector3) -> void:
	var at: Vector3 = region.enu(-78, -108, 0.99)
	var ahead: Vector3 = Geo.flat(stack + Vector3(-40, 0, 6) - region.pt("POST_B0")).normalized()
	var side: Vector3 = ahead.cross(Vector3.UP)
	var centre: Vector3 = stack + Vector3(-40, 0, 6)
	centre.y = 0.0
	var size: Vector2 = Vector2(210, 160)
	_salt = Art.own("salt")
	_salt.set_shader_parameter("card", GlassRibbon.card(ribbon, stack, centre, side, size))
	_salt.set_shader_parameter("cells", cells())
	var t: Terrain = region.terrain
	_salt.set_shader_parameter("ground_map", t.height_texture())
	_salt.set_shader_parameter("rect", Vector4(t.centre.x, t.centre.z, t.half * 2.0, t.count))
	for pair: Array in [["card_at", centre], ["card_side", side], ["card_size", size], ["salt", Art.c("salt")], ["salt_shade", Art.c("salt_shade")], ["dark", Art.mat("brick_dark", Art.BLOCK)], ["hot", Art.c("molten")], ["cold", Art.c("glass_light")]]:
		_salt.set_shader_parameter(pair[0], pair[1])
	var c: Dictionary = Data.file("colours_r1")["sky"]
	for pair: Array in [["sky_low", "low"], ["sky_mid", "mid"], ["sky_top", "top"]]:
		_salt.set_shader_parameter(pair[0], Color(c[pair[1]]))
	var n: MeshInstance3D = MeshInstance3D.new()
	var p: PlaneMesh = PlaneMesh.new()
	p.size = Vector2(128, 128)
	p.subdivide_width = 3
	p.subdivide_depth = 3
	n.mesh = p
	n.material_override = _salt
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_position = at


static func cells() -> NoiseTexture2D:
	## Cracked plates, shared by the ground and the salt.
	if _shared != null:
		return _shared
	var f: FastNoiseLite = FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_CELLULAR
	f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	f.frequency = 0.045
	f.seed = 5
	var t: NoiseTexture2D = NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = f
	_shared = t
	return t


func set_heat(v: float) -> void:
	heat = v
	for m: ShaderMaterial in _hot:
		m.set_shader_parameter("heat", v)
	_salt.set_shader_parameter("heat", v)


func path_point(t: float) -> Vector3:
	## A spot on the river, 0 at the chamber and 1 at the flats.
	var i: float = clampf(t, 0.0, 0.999) * (RegionKiln.RIVER.size() - 1)
	var q: Vector2 = RegionKiln.RIVER[int(i)].lerp(RegionKiln.RIVER[int(i) + 1], fmod(i, 1.0))
	return region.on_ground(q.x, q.y)


func river_gap(at: Vector3) -> float:
	## Metres from the edge of the river. Negative on the glass.
	var q: Vector2 = Vector2(at.x - Data.origin("kiln").x, -(at.z - Data.origin("kiln").z))
	var best: float = INF
	for i: int in RegionKiln.RIVER.size() - 1:
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, RegionKiln.RIVER[i], RegionKiln.RIVER[i + 1])))
	return best - 4.2
