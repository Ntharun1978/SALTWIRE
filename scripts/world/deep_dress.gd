class_name DeepDress
extends Node3D
## Everything on Lantern Deep that is only for the eye: basalt, windows, lamps, reeds, kitchens and the tower.

var region: RegionDeep
var windows: ShaderMaterial
var kitchens: Array[Dictionary] = []
var tower: ReefTower
var _peep: MeshInstance3D
var _slivers: MultiMeshInstance3D
var _clock: float = 0.0


func build() -> void:
	_walls()
	_reef_outside()
	_paving()
	tower = ReefTower.make(region)
	_windows()
	_kitchens()
	_switch_wall()
	_lights()
	_props()


func ground(e: float, n: float) -> float:
	return region.terrain.height_at(region.enu(e, n, 0))


func _add(n: Node3D) -> Node3D:
	add_child(n)
	n.global_position = Data.origin(region.area)
	return n


# Rock

func _walls() -> void:
	## Columns stand in the foot of every inner wall.
	var rooms: Array = [
		[{"t": "circle", "c": [54, 50], "r": 8.4}, [[62, 57, 4.6], [44, 50, 4.4], [47, 43, 4.0]], Vector2(3.5, 9.0)],
		[{"t": "rect", "r": [-29, 38, 38, 54]}, [[36, 41, 4.2], [40, 50.4, 3.6], [-30, 41, 2.6], [-30, 47.4, 3.0]], Vector2(3.0, 13.0)],
		[{"t": "circle", "c": [-50, 42], "r": 12.4}, [[-37, 45, 5.6], [-54.8, 29.6, 4.4]], Vector2(3.0, 9.0)],
		[{"t": "circle", "c": [-62, 0], "r": 16.0}, [[-60, 17, 5.0], [-47, -11, 5.6]], Vector2(3.0, 11.0)],
		[{"t": "circle", "c": [0, 0], "r": 22.0}, [[-8, -22, 5.0], [22, 0, 9.0]], Vector2(3.0, 15.0)],
		[{"t": "rect", "r": [-37, -37, -9, -27]}, [[-36, -27, 5.6], [-9.6, -27, 4.6], [-23, -37, 14.6]], Vector2(2.0, 7.0)],
		[{"t": "circle", "c": [-40, -22], "r": 4.4}, [[-46, -17, 4.0], [-37, -26, 4.4]], Vector2(3.0, 9.0)],
		[{"t": "circle", "c": [-118, 74], "r": 6.2}, [[-118, 81, 4.2]], Vector2(2.0, 5.0)],
	]
	for i: int in rooms.size():
		var r: Array = rooms[i]
		var pts: Array[Vector2] = CaveKit.rim_points(r[0], 1.5, 1.1, r[1])
		pts.append_array(CaveKit.rim_points(r[0], 2.4, 2.4, r[1]))
		_add(CaveKit.columns(pts, ground, r[2], Vector2(0.7, 1.15), 50 + i))


func _reef_outside() -> void:
	## Giant steps of basalt around the reef, taller towards the hollow. The path and the channel stay clear.
	var gaps: Array = [[68, 64, 9], [96, 0, 13], [84, 2, 13], [74, 2, 12]]
	var pts: Array[Vector2] = CaveKit.rim_points({"t": "circle", "c": [-8, 6], "r": 80}, 3.3, 2.2, gaps)
	_add(CaveKit.columns(pts, ground, Vector2(6.0, 14.0), Vector2(1.7, 2.6), 3))
	pts = CaveKit.rim_points({"t": "circle", "c": [-8, 6], "r": 80}, 4.1, 5.4, gaps)
	_add(CaveKit.columns(pts, ground, Vector2(3.0, 9.0), Vector2(1.5, 2.4), 4))
	for i: int in 9:
		var hill: Array = [[-150, 24, 18], [-112, -110, 24], [22, -138, 20], [128, -70, 18], [-36, 146, 17], [150, 74, 11], [-118, 74, 26], [60, -120, 12], [-186, 96, 8]][i]
		var open: Array = [[-115, 102, 8]] if i == 6 else []
		_add(CaveKit.columns(CaveKit.rim_points({"t": "circle", "c": [hill[0], hill[1]], "r": hill[2]}, 3.6, 2.0, open), ground, Vector2(4.0, 10.0), Vector2(1.4, 2.4), 20 + i))
	var stones: Array[Vector2] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	while stones.size() < 150:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(100, 226)
		var p: Vector2 = Vector2(cos(a), sin(a)) * r
		if clear_of_paths(p, 7.0) and ground(p.x, p.y) > -2.5:
			for i: int in 3:
				stones.append(p + Vector2(rng.randf_range(-2.4, 2.4), rng.randf_range(-2.4, 2.4)))
	_add(CaveKit.columns(stones, ground, Vector2(1.2, 4.0), Vector2(0.8, 1.6), 9))


func _paving() -> void:
	## Pale stepping stones lead from the dock to the gate, the lookout and the shade cave.
	var where: Array[Transform3D] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 14
	for line: Array in [[[139, 147], [127, 139], [112, 128], [98, 106], [84, 84], [75, 71.5], [67, 62.2]], [[84, 84], [95, 73], [101, 61], [97, 50], [105, 38], [111, 31]], [[108, 128], [88, 142], [30, 134], [-20, 118], [-90, 128], [-111, 112]]]:
		for i: int in line.size() - 1:
			var a: Vector2 = Vector2(line[i][0], line[i][1])
			var b: Vector2 = Vector2(line[i + 1][0], line[i + 1][1])
			var n: int = int(a.distance_to(b) / 1.7)
			for j: int in n:
				var p: Vector2 = a.lerp(b, j / float(n)) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
				var up: Vector3 = Vector3(ground(p.x - 0.6, p.y) - ground(p.x + 0.6, p.y), 1.2, ground(p.x, p.y + 0.6) - ground(p.x, p.y - 0.6)).normalized()
				var turn: Basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, rng.randf() * TAU)
				where.append(Transform3D(turn.scaled(Vector3(rng.randf_range(0.45, 0.68), 1.0, rng.randf_range(0.4, 0.6))), Geo.to_world(p.x, p.y, ground(p.x, p.y) - 0.03)))
	var k: MeshKit = MeshKit.new(2)
	k.lathe([Vector2(1.0, 0.0), Vector2(0.94, 0.07), Vector2(0.0, 0.08)], 7, [Art.c("nacre").darkened(0.42), Art.c("nacre").darkened(0.3)], false)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.commit()
	mm.instance_count = where.size()
	for i: int in where.size():
		mm.set_instance_transform(i, where[i])
	var out: MultiMeshInstance3D = MultiMeshInstance3D.new()
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(out)


func clear_of_paths(p: Vector2, wide: float) -> bool:
	## Away from every walked line, dock, pool and post.
	for line: Array in [[[127, 140], [112, 128], [98, 106], [84, 84], [70, 66]], [[84, 84], [95, 73], [101, 61], [97, 50], [112, 30]], [[17, 0], [230, -8]], [[142, 150], [178, 182]], [[112, 128], [88, 142], [76, 150]], [[88, 142], [-20, 116], [-96, 130], [-112, 110]], [[-112, 110], [-170, 0], [-172, -74]]]:
		if CaveKit.depth({"t": "path", "p": line, "w": wide}, p.x, p.y) < 0.0:
			return false
	for spot: Array in [[130, 134, 18], [204, 20, 16], [-172, -74, 9], [76, 150, 15], [36, 142, 9], [-96, 140, 12], [-160, -48, 10], [92, -104, 13], [112, 92, 7]]:
		if p.distance_to(Vector2(spot[0], spot[1])) < float(spot[2]):
			return false
	return true


# Windows

func wall_spot(centre: Vector2, angle: float, y: float, from: float, to: float) -> Vector3:
	## Where a wall reaches height y, walking out from a centre. ENU metres.
	var d: Vector2 = Vector2(cos(angle), sin(angle))
	var r: float = from
	while absf(to - r) > 0.2 and ((ground(centre.x + d.x * r, centre.y + d.y * r) < y) == (to > from)):
		r += 0.2 * signf(to - from)
	return Vector3(centre.x + d.x * r, centre.y + d.y * r, y)


func _windows() -> void:
	## Lit rooms in the walls of the hollow and around the outside of the reef.
	var spots: Array[Transform3D] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 12
	for i: int in 54:
		var a: float = TAU * (i + rng.randf() * 0.5) / 54.0
		var y: float = [7.5, 11.0, 14.6, 18.2][i % 4] + rng.randf() * 1.2
		if absf(wrapf(a, -PI, PI)) < 0.45 or absf(wrapf(a + 1.9, -PI, PI)) < 0.2:
			continue
		_window(spots, wall_spot(Vector2.ZERO, a, y, 20.0, 28.0), a + PI, 1.5, rng)
	for i: int in 90:
		var a: float = TAU * (i + rng.randf() * 0.6) / 90.0
		var y: float = rng.randf_range(6.0, 19.0)
		var s: Vector3 = wall_spot(Vector2(-8, 6), a, y, 90.0, 78.0)
		if Vector2(s.x, s.y).distance_to(Vector2(68, 63)) > 9.0 and absf(s.y) > 14.0:
			_window(spots, s, a, 2.6, rng)
	for i: int in 16:
		var a: float = TAU * i / 16.0 + 0.2
		if absf(wrapf(a - PI / 2.0, -PI, PI)) > 0.4 and absf(wrapf(a + 0.63, -PI, PI)) > 0.45:
			_window(spots, wall_spot(Vector2(-62, 0), a, 17.0 + (i % 3) * 1.1, 14.0, 21.0), a + PI, 1.2, rng)
	var pane: QuadMesh = QuadMesh.new()
	pane.size = Vector2(1.0, 1.35)
	windows = Art.own("windows")
	windows.set_shader_parameter("beam_from", Data.origin(region.area))
	var frame: MeshKit = MeshKit.new(8)
	frame.box(Vector3(0, 0, -1.6), Vector3(1.5, 1.9, 3.0), Color(0.27, 0.3, 0.38))
	for s: float in [-1.0, 1.0]:
		frame.box(Vector3(0.58 * s, 0, 0.0), Vector3(0.16, 1.7, 0.7), Color(0.9, 0.86, 0.78))
		frame.box(Vector3(0, 0.76 * s, 0.0), Vector3(1.3, 0.16, 0.8), Color(1, 0.96, 0.88))
		frame.box(Vector3(0.98 * s, 0, 0.24), Vector3(0.62, 1.4, 0.07), Color(0.5, 0.6, 0.74))
	for entry: Array in [[frame.commit(), null], [pane, windows]]:
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = entry[0]
		mm.instance_count = spots.size()
		for i: int in spots.size():
			mm.set_instance_transform(i, spots[i].translated_local(Vector3(0, 0, 0.05)))
		var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
		n.multimesh = mm
		if entry[1] != null:
			n.material_override = entry[1]
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(n)


func _window(into: Array[Transform3D], at: Vector3, face: float, out: float, rng: RandomNumberGenerator) -> void:
	## `face` is the ENU angle the window looks along.
	var dir: Vector3 = Geo.to_world(cos(face), sin(face))
	into.append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)).scaled(Vector3.ONE * rng.randf_range(0.9, 1.25)), Geo.to_world(at.x, at.y, at.z) + dir * out))


func watch(from_angle: float, on: float) -> void:
	## The guardian's beam. Rooms go dark while it looks at them.
	windows.set_shader_parameter("beam_angle", from_angle)
	windows.set_shader_parameter("beam_on", on)


# Rooms under glass

func _kitchens() -> void:
	var spots: Array[Vector3] = region.kitchens()
	for i: int in 3:
		var root: Node3D = Node3D.new()
		add_child(root)
		root.global_position = spots[i] - Vector3.UP * 2.3
		root.rotation.y = i * 0.9 + 0.4
		var k: MeshKit = MeshKit.new(i)
		DeepProps.kitchen(k, i)
		root.add_child(k.node(null, false))
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.position = Vector3(0, 1.8, 0)
		lamp.light_color = Art.c("lampwarm")
		lamp.omni_range = 4.4
		lamp.light_energy = 2.6
		root.add_child(lamp)
		var bulb: MeshKit = MeshKit.new()
		bulb.ball(Vector3(0.2, 1.75, 0.2), Vector3.ONE * 0.13, Art.c("lampglow"), 8, 5)
		var glass: ShaderMaterial = Art.own("lampglass")
		root.add_child(bulb.node(glass, false))
		var top: MeshInstance3D = CaveKit.pool(2.75, Art.c("slate"), 0.12)
		root.add_child(top)
		top.position.y = 2.3
		var edge: MeshKit = MeshKit.new(60 + i)
		edge.jitter = 0.12
		for j: int in 16:
			var a: float = TAU * j / 16.0
			edge.push(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 3.05, 2.38, sin(a) * 3.05)))
			edge.box(Vector3.ZERO, Vector3(0.95, 0.5 + 0.12 * (j % 3), 1.18), Art.c("nacre").darkened(0.1 + 0.08 * (j % 2)))
			edge.pop()
		root.add_child(edge.node())
		CaveKit.limit(root, 60.0)
		kitchens.append({"lamp": lamp, "glass": glass, "on": 1.0, "want": 1.0})


func look_in(at: Vector3, on: bool) -> void:
	## The thin beam that falls through the roof of the palm hall.
	if _peep == null:
		_peep = CaveKit.shaft(Vector3.ZERO, Vector3.DOWN * 12.0, 0.4, 1.7, Art.c("coldbeam"), 0.6)
		_peep.material_override.set_shader_parameter("fall", 0.25)
		add_child(_peep)
	_peep.visible = on
	var top: Vector3 = region.enu(-49, 43, 24)
	CaveKit.aim(_peep, to_local(top), to_local(at))
	_peep.scale = Vector3(1, top.distance_to(at) / 12.0, 1)


func set_kitchen(i: int, on: bool) -> void:
	kitchens[i]["want"] = 1.0 if on else 0.0


# The wall of switches

func _switch_wall() -> void:
	var k: MeshKit = MeshKit.new()
	k.jitter = 0.0
	DeepProps.switch(k)
	var mesh: Mesh = k.commit()
	var rows: int = 11
	var per: int = 62
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = rows * per
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	for i: int in rows * per:
		var col: int = i % per
		var row: int = int(i / float(per))
		var e: float = -36.4 + col * 0.44
		var tilt: Basis = Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05))
		mm.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * rng.randf_range(0.8, 0.98)), Geo.to_world(e, -36.56, 3.8 + row * 0.72 + 0.04 * sin(e * 1.3))))
		mm.set_instance_color(i, Art.c("brass").lightened(rng.randf() * 0.35).lerp(Art.c("coral"), 0.25 * rng.randf()))
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	_add(n)
	var w: MeshKit = MeshKit.new(13)
	for i: int in 12:
		var e: float = -36.6 + i * 2.44
		w.box(Geo.to_world(e, -36.48, 7.2), Vector3(0.12, 8.2, 0.16), Art.c("brass_dark"))
	for y: float in [3.25, 11.3]:
		w.box(Geo.to_world(-23, -36.46, y), Vector3(28.4, 0.22, 0.24), Art.c("brass"))
	# The counter, under its crust of salt.
	var c: Vector3 = Geo.to_world(-21, -36.1, 9.6)
	w.box(c, Vector3(3.4, 1.1, 0.5), Art.c("brass_dark"))
	w.box(c + Vector3(0, 0, -0.27), Vector3(2.9, 0.7, 0.08), Art.c("ink"))
	for i: int in 26:
		w.ball(c + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-0.5, 0.45), -0.02 + 0.28), Vector3(rng.randf_range(0.16, 0.42), rng.randf_range(0.12, 0.3), 0.14), Art.c("pearl").darkened(rng.randf() * 0.12), 6, 4, false)
	# The register under the last switch.
	var r: Vector3 = Geo.to_world(-10.6, -35.6, 3.0)
	w.box(r + Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 0.8), Art.c("reef_light"))
	w.push(Transform3D(Basis(Vector3.RIGHT, -0.25), r + Vector3(0, 1.0, 0)))
	w.box(Vector3.ZERO, Vector3(0.72, 0.16, 0.54), Art.c("plum").darkened(0.2))
	w.box(Vector3(0, 0, 0.02), Vector3(0.68, 0.1, 0.54), Art.c("paper"))
	for i: int in 9:
		w.ball(Vector3(-0.34 + 0.085 * i, 0.05, 0.27), Vector3(0.08, 0.07, 0.05), Art.c("pearl"), 5, 3, false)
	w.pop()
	_add(w.node())


# Light

func _lights() -> void:
	## Daylight through each hole, and warm lamps where people pass.
	var cold: Color = Art.c("coldbeam")
	for s: Array in [[53, 51, 23, 8, 1.6, 2.6, 0.34], [8, 42, 24, 0.4, 3.0, 4.2, 0.4], [-49, 43, 24.6, 12, 2.2, 3.4, 0.3], [-27, -31, 23, 3, 1.8, 2.8, 0.3], [-13, -31, 23, 3, 1.8, 2.8, 0.3], [-119, 73, 17, 3, 1.4, 2.2, 0.36]]:
		var beam: MeshInstance3D = CaveKit.shaft(Geo.to_world(s[0], s[1], s[2]), Geo.to_world(s[0] - 1.6, s[1] + 1.0, s[3]), s[4], s[5], cold, s[6])
		beam.position += Data.origin(region.area)
		add_child(beam)
	for l: Array in [[53, 50, 12.5, 13, 1.1, "coldbeam"], [8, 43, 7, 17, 1.2, "coldbeam"], [30, 44, 6, 14, 0.8, "slate"], [-17, 44, 7, 15, 0.8, "slate"], [-49, 42, 16.5, 14, 0.7, "coldbeam"], [-31, -31, 8, 14, 1.3, "lampwarm"], [-16, -32, 8, 13, 1.1, "lampwarm"], [-118, 74, 6.5, 10, 1.1, "glow"], [-40, -22, 8, 11, 0.8, "coldbeam"]]:
		var o: OmniLight3D = OmniLight3D.new()
		o.light_color = Art.c(l[5])
		o.omni_range = l[3]
		o.light_energy = l[4]
		add_child(o)
		o.global_position = region.enu(l[0], l[1], l[2])


# Small things

func _props() -> void:
	var k: MeshKit = MeshKit.new(51)
	for p: Array in [[122, 134], [107, 121], [98, 100], [88, 86], [78, 78], [95, 77], [103, 64], [-108, 110]]:
		var at: Vector3 = Geo.to_world(p[0] + 2.8, p[1] - 2.2, ground(p[0] + 2.8, p[1] - 2.2))
		k.at(at, p[0] * 1.7)
		DeepProps.lamp_post(k)
		k.pop()
	var booth: Vector3 = region.pt("KEEPER_BOOTH") + Geo.to_world(-1.5, 1.5) - Data.origin(region.area)
	k.at(booth)
	DeepProps.booth(k)
	k.pop()
	var face: Vector3 = region.booth_line()
	k.at(region.pt("OMI_WINDOW") - face * 2.05 - Vector3.UP * 0.4 - Data.origin(region.area), atan2(face.x, face.z))
	DeepProps.hut(k, 3.4)
	k.pop()
	# The mouth of the cave: a carved arch with a hand cut into its keystone.
	k.push(Transform3D(Basis(Vector3.UP, atan2(11, -13)), Geo.to_world(66.6, 61.8, 7.9)))
	ArchKit.arch(k, 9.0, 8.2, 2.0, Art.c("reef_light"))
	k.at(Vector3(0, 7.0, 1.05), 0.0, 1.0)
	ShutterLamp.draw_hand(k, 1.2, Art.c("nacre"))
	k.pop()
	k.pop()
	_rails(k)
	_add(k.node())
	_scatter()


func _rails(k: MeshKit) -> void:
	## Rope and posts along the catwalk, and the painted tide lines.
	var stops: Array[Vector3] = [region.site("CAT_A"), region.site("CAT_B"), region.site("CAT_C"), region.site("CAT_D"), region.site("CAT_E")]
	for i: int in 4:
		var a: Vector3 = stops[i] - Data.origin(region.area)
		var b: Vector3 = stops[i + 1] - Data.origin(region.area)
		var side: Vector3 = Geo.flat(b - a).normalized().cross(Vector3.UP) * 1.35
		var n: int = int(a.distance_to(b) / 3.0)
		for s: float in [-1.0, 1.0]:
			for j: int in n:
				var p: Vector3 = a.lerp(b, (j + 0.5) / n) + side * s
				var q: Vector3 = a.lerp(b, (j + 1.5) / n) + side * s
				k.cyl(p + Vector3.DOWN * 0.3, p + Vector3.UP * 0.95, 0.06, 0.05, Art.c("wood_dark"), 5)
				if j < n - 1:
					k.tube(PackedVector3Array([p + Vector3.UP * 0.9, p.lerp(q, 0.5) + Vector3.UP * 0.74, q + Vector3.UP * 0.9]), [0.025], 4, [Art.c("sand")])
	for p: Vector3 in region.shelves() + [region.pt("SAFE_LADDER") + Geo.to_world(0, -0.9)]:
		var at: Vector3 = p - Data.origin(region.area)
		for i: int in 3:
			k.box(at + Vector3(0, -0.35 - i * 0.4, -1.43), Vector3(2.4 - i * 0.5, 0.07, 0.05), Art.c("cobalt"))


func _scatter() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 91
	for set_i: int in 3:
		var k: MeshKit = MeshKit.new(4)
		[DeepProps.reed, DeepProps.fan_coral, DeepProps.sliver][set_i].call(k)
		var where: Array[Transform3D] = []
		var tints: Array[Color] = []
		var goal: int = [420, 90, 46][set_i]
		var tries: int = 0
		while where.size() < goal and tries < 6000:
			tries += 1
			var a: float = rng.randf() * TAU
			var r: float = rng.randf_range(94, 218)
			var p: Vector2 = Vector2(cos(a), sin(a)) * r
			if set_i == 2:
				var in_cave: bool = where.size() < 26
				p = Vector2(rng.randf_range(-27, 36), rng.randf_range(39, 47)) if in_cave else Vector2(-23, -30) + Vector2(rng.randf_range(-12, 12), rng.randf_range(-2, 2))
				var y: float = rng.randf_range(12.0, 15.5) if in_cave else rng.randf_range(6.6, 8.4)
				where.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.1)), Geo.to_world(p.x, p.y, y)))
				tints.append(Art.c("spark"))
				continue
			var h: float = ground(p.x, p.y)
			if h < (0.15 if set_i == 0 else -1.2) or h > (4.0 if set_i == 0 else 1.4) or not clear_of_paths(p, 3.4):
				continue
			for i: int in (5 if set_i == 0 else 1):
				var q: Vector2 = p + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6)) * (1.0 if set_i == 0 else 0.0)
				where.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.7)), Geo.to_world(q.x, q.y, ground(q.x, q.y) - 0.05)))
				tints.append(Art.c("weed").lerp(Art.c("sand"), rng.randf() * 0.5) if set_i == 0 else Art.c("coral").lerp(Art.c("plum"), rng.randf()))
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = k.commit()
		mm.instance_count = where.size()
		for i: int in where.size():
			mm.set_instance_transform(i, where[i])
			mm.set_instance_color(i, tints[i])
		var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(n)
		if set_i == 2:
			_slivers = n


func _process(delta: float) -> void:
	_clock += delta
	windows.set_shader_parameter("restored", tower.restored)
	for d: Dictionary in kitchens:
		d["on"] = move_toward(d["on"], d["want"], delta * 1.8)
		d["lamp"].light_energy = 2.6 * d["on"]
		d["glass"].set_shader_parameter("power", 0.1 + 0.95 * d["on"])
	var mm: MultiMesh = _slivers.multimesh
	for i: int in mm.instance_count:
		var t: Transform3D = mm.get_instance_transform(i)
		mm.set_instance_transform(i, t.rotated_local(Vector3.UP, delta * (0.25 + 0.05 * (i % 7)) * (1.0 if i % 2 else -1.0)))
