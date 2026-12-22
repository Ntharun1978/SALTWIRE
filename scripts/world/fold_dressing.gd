class_name FoldDressing
extends Dressing
## The Fold's scenery from close by: the landing, the bridge masts, the bandstand canopy, the organ court, the
## amphitheatre and the weather vanes. Its far silhouette is in fold_landmark.gd.

var _k: MeshKit
var _fold: RegionFold
var _vanes: Node3D
var _tops: Array[Vector3] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func build(r: RegionFold) -> FoldDressing:
	var d: FoldDressing = FoldDressing.new()
	d._fold = r
	d._rng.seed = 41
	d.begin(r)
	d.shore_rocks("boulder", 700, 0.3, -1.0, 1.1, Vector2(0.4, 1.0))
	d.houses()
	d.harbour_props(d.kit("yard"), d.kit("yard_fine"), d.kit("cloth"))
	d._dock()
	d._bridge_posts()
	d._bandstand()
	d._organ_court()
	d._bowl()
	d._pinwheels()
	d._shells()
	d._plan_vanes()
	d.finish()
	return d


func _put(e: float, n: float, yaw: float = 0.0, scale_by: float = 1.0) -> void:
	_k.push(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), region.on_ground(e, n)))


func _pennants(a: Vector3, b: Vector3, sag: float = 0.06) -> void:
	PropKit.bunting(kit("yard_fine"), kit("cloth"), a, b, sag, spec["flags"])


func _pole(at: Vector3, high: float, col: Color) -> Vector3:
	_k.cyl(at, at + Vector3.UP * high, 0.11, 0.07, col, 7)
	_k.ball(at + Vector3.UP * high, Vector3.ONE * 0.16, Art.c("brass"), 7, 4)
	return at + Vector3.UP * high


# The landing

func _dock() -> void:
	_k = kit("yard")
	# Two tents folded like hats, a drying rack for kites, and bales of wool.
	for t: Array in [[-176, 100, 0.5, 1.0], [-160, 121, -0.6, 0.85], [-181, 109, 1.2, 0.8]]:
		_put(t[0], t[1], t[2], t[3])
		var n: int = 10
		for i: int in n:
			var a: float = TAU * i / n
			var b: float = TAU * (i + 1) / n
			var r0: float = 2.6 if i % 2 == 0 else 2.1
			var r1: float = 2.1 if i % 2 == 0 else 2.6
			var col: Color = Art.c("fold_sky") if i % 4 < 2 else Art.c("fold_cream")
			_k.quad(Vector3(cos(a) * r0, 0, -sin(a) * r0), Vector3(cos(b) * r1, 0, -sin(b) * r1), Vector3(cos(b) * r1 * 0.92, 1.8, -sin(b) * r1 * 0.92), Vector3(cos(a) * r0 * 0.92, 1.8, -sin(a) * r0 * 0.92), Art.c("fold_canvas"))
			_k.tri(Vector3(cos(a) * r0 * 1.08, 1.75, -sin(a) * r0 * 1.08), Vector3(cos(b) * r1 * 1.08, 1.75, -sin(b) * r1 * 1.08), Vector3(0, 3.6, 0), col)
		_k.box(Vector3(2.35, 0.85, 0), Vector3(0.12, 1.7, 1.0), Art.c("fold_plum_deep"))
		_k.pop()
		region.solids.pillar(region.on_ground(t[0], t[1]), 2.6, 2.3 * float(t[3]))
	var last: Vector3 = Vector3.ZERO
	for i: int in 5:
		var at: Vector3 = region.on_ground(-179.5 + i * 3.6, 131.5 - i * 1.2 + 0.4 * (i % 2))
		var top: Vector3 = _pole(at, 3.6, Art.c("fold_plum"))
		if i > 0:
			_pennants(last, top)
		last = top
	for i: int in 7:
		_put(-181.0 + (i % 4) * 1.35, 117.0 + int(i / 4.0) * 1.2, i * 0.7)
		_k.cyl(Vector3(0, 0.42, -0.5), Vector3(0, 0.42, 0.5), 0.45, 0.45, Art.c("fold_wool") if i % 2 else Art.c("fold_wool_dark"), 9)
		_k.ring(Vector3(0, 0.42, 0.2), Vector3.BACK, 0.46, 0.04, Art.c("fold_plum"), 12, 4)
		_k.pop()
	for i: int in 4:
		_put(-155.5 + i * 1.6, 116.5 - i * 0.6, 0.35)
		_k.cyl(Vector3(-0.6, 0, 0), Vector3(-0.6, 2.0, 0), 0.05, 0.05, Art.c("wood"), 5)
		_k.cyl(Vector3(0.6, 0, 0), Vector3(0.6, 2.0, 0), 0.05, 0.05, Art.c("wood"), 5)
		_k.at(Vector3(0, 1.4, 0.08))
		FoldKit.kite(_k, 0.72, [Art.c("fold_rose"), Art.c("fold_sky"), Art.c("fold_mint"), Art.c("apricot")][i], Art.c("fold_cream"), i % 3)
		_k.pop()
		_k.pop()
	# Net floats and mooring posts along the pier.
	for i: int in 5:
		var p: Vector3 = region.enu(-189.0 - i * 2.4, 128.2 + i * 2.3, 0.6)
		for s: float in [-1.0, 1.0]:
			var q: Vector3 = p + Geo.to_world(s * 1.5, s * 1.5)
			_k.cyl(q - Vector3.UP * 2.6, q + Vector3.UP * 1.1, 0.16, 0.14, Art.c("fold_plum_deep"), 7)
			_k.ball(q + Vector3.UP * 1.15, Vector3(0.22, 0.12, 0.22), Art.c("fold_cream"), 7, 4)


# The footbridge

func _bridge_posts() -> void:
	_k = kit("bridge")
	## Paper-fan masts hold the bridge, with ropes down to the deck.
	var ends: Array[Vector3] = _fold.bridge_ends()
	var turn: float = Geo.yaw_to(ends[0], ends[1])
	for t: float in [0.0, 0.5, 1.0]:
		var mid: Vector3 = _fold.bridge_point(t, 0.0)
		for s: float in [-1.0, 1.0]:
			var at: Vector3 = _fold.bridge_point(t, s * (RegionFold.BRIDGE_WIDE / 2.0 + 0.45))
			var ground: float = region.terrain.height_at(at)
			_k.cyl(Vector3(at.x, ground - 1.0, at.z), at + Vector3.UP * 6.4, 0.34, 0.2, Art.c("fold_plum"), 8)
			_k.push(Transform3D(Basis(Vector3.UP, turn), at + Vector3.UP * 6.2))
			FoldKit.fan(_k, 1.7, PI, 6, [[0.4, Art.c("fold_plum")], [1.0, Art.c("fold_cream")]], 0.08)
			_k.pop()
		_k.beam(mid + Vector3.UP * 5.9 + (_fold.bridge_point(t, 3.0) - mid), mid + Vector3.UP * 5.9 - (_fold.bridge_point(t, 3.0) - mid), 0.24, 0.3, Art.c("wood"))
	for s: float in [-1.0, 1.0]:
		for half: int in 2:
			var a: Vector3 = _fold.bridge_point(half * 0.5, s * 2.95) + Vector3.UP * 5.9
			var b: Vector3 = _fold.bridge_point(half * 0.5 + 0.5, s * 2.95) + Vector3.UP * 5.9
			var line: PackedVector3Array = LinkStrip.arc(a, b, 0.13, 12)
			for i: int in 12:
				_k.beam(line[i], line[i + 1], 0.09, 0.09, Art.c("fold_cream"))
				var deck: Vector3 = _fold.bridge_point((half + (i + 0.5) / 12.0) * 0.5, s * 2.55)
				_k.beam((line[i] + line[i + 1]) / 2.0, deck, 0.04, 0.04, Art.c("fold_wool_dark"))
	# A low kerb shows the open edge.
	_k.beam(_fold.bridge_point(0.0, 2.45) + Vector3.UP * 0.08, _fold.bridge_point(1.0, 2.45) + Vector3.UP * 0.08, 0.16, 0.2, Art.c("fold_sky"))


# The bandstand

func _bandstand() -> void:
	_k = kit("band")
	var c: Vector3 = region.pt("MC_ARENA")
	_disc(c, 12.9, 32, [[0.0, 0.16, "fold_plum"], [0.16, 0.2, "fold_cream"], [0.2, 0.62, "*wood"], [0.62, 0.66, "fold_plum"], [0.66, 0.96, "*pale"], [0.96, 1.0, "fold_plum_deep"]])
	# A broken canopy stands well above the camera.
	var last: Vector3 = Vector3.ZERO
	for i: int in 13:
		var a: float = i * 30.0 + 9.0
		var at: Vector3 = c + BandStage.dir(a) * 15.6
		if i < 12:
			_k.cyl(at, at + Vector3.UP * 10.0, 0.24, 0.17, Art.c("fold_plum"), 8)
			_k.ball(at + Vector3.UP * 10.1, Vector3.ONE * 0.36, Art.c("brass"), 8, 5)
			region.solids.pillar(at, 9.0, 0.26)
		var top: Vector3 = at + Vector3.UP * 9.8
		if i > 0:
			_k.beam(last, top, 0.22, 0.3, Art.c("wood"))
			if i % 4 != 0:
				var drop: Vector3 = (c + Vector3.UP * 13.4 - (last + top) / 2.0) * 0.42
				_k.sheet(last, top, top + drop * (0.7 + 0.3 * (i % 3)), last + drop, Art.c("fold_sky") if i % 2 else Art.c("fold_cream"))
			else:
				_pennants(last, top, 0.1)
		last = top


func _disc(c: Vector3, r: float, wedges: int, bands: Array) -> void:
	## A painted floor. "*" bands alternate between two colours.
	var pairs: Dictionary = {"*wood": ["wood_light", "sand"], "*pale": ["fold_cream", "fold_sky_pale"], "*fan": ["fold_cream", "fold_plum_pale"], "*sky": ["fold_sky", "fold_cream"]}
	for band: Array in bands:
		for i: int in wedges:
			var a: float = TAU * i / wedges
			var b: float = TAU * (i + 1) / wedges
			var id: String = band[2]
			var col: Color = Art.c(pairs[id][i % 2] if id.begins_with("*") else id)
			var y: Vector3 = c + Vector3.UP * 0.045
			_k.quad(y + Vector3(cos(a), 0, -sin(a)) * r * band[0], y + Vector3(cos(a), 0, -sin(a)) * r * band[1], y + Vector3(cos(b), 0, -sin(b)) * r * band[1], y + Vector3(cos(b), 0, -sin(b)) * r * band[0], col)


# The organs

func _organ_court() -> void:
	_k = kit("organs")
	var c: Vector3 = region.enu(20, -30, 26)
	_disc(c, 8.5, 24, [[0.0, 0.3, "*sky"], [0.3, 0.34, "fold_plum"], [0.34, 0.94, "*wood"], [0.94, 1.0, "fold_plum"]])
	var last: Vector3 = Vector3.ZERO
	for i: int in 6:
		var a: float = deg_to_rad(20.0 + i * 24.0)
		var at: Vector3 = region.on_ground(20 + cos(a) * 14.5, -28 + sin(a) * 14.5)
		var top: Vector3 = _pole(at, 4.4, Art.c("fold_plum"))
		if i > 0:
			_pennants(last, top)
		last = top


# The amphitheatre

func _bowl() -> void:
	_k = kit("bowl")
	var c: Vector3 = region.pt("GC_ARENA")
	_disc(c, 16.4, 40, [[0.0, 0.1, "fold_plum_deep"], [0.1, 0.5, "*fan"], [0.5, 0.54, "fold_plum"], [0.54, 0.92, "*sky"], [0.92, 1.0, "fold_plum_deep"]])
	# Benches in rings. They stop where a way in cuts through.
	for row: int in 6:
		var r: float = 20.0 + row * 2.6
		var n: int = roundi(TAU * r / 3.2)
		for i: int in n:
			var a: float = TAU * i / n
			var b: float = TAU * (i + 1) / n
			var p: Vector3 = _bowl_at(c, a, r)
			var q: Vector3 = _bowl_at(c, b, r)
			var want: float = 30.0 + 10.0 * smoothstep(0.0, 1.0, (r - 17.0) / 18.0)
			if absf(p.y - want) > 0.9 or absf(q.y - want) > 0.9:
				continue
			var col: Color = Art.c("fold_cream") if (i + row) % 2 == 0 else Art.c("fold_plum_pale")
			_k.beam(p + Vector3.UP * 0.28, q + Vector3.UP * 0.28, 1.0, 0.5, col if row % 3 else Art.c("fold_sky"))
	# Tall banners stand along the rim.
	for i: int in 18:
		var a: float = TAU * i / 18.0
		var p: Vector3 = _bowl_at(c, a, 37.0)
		if p.y < 39.0:
			continue
		var top: Vector3 = _pole(p, 7.5, Art.c("wood"))
		var out: Vector3 = Vector3(cos(a), 0, -sin(a)).cross(Vector3.UP)
		var col: Color = [Art.c("fold_sky"), Art.c("fold_plum"), Art.c("fold_cream")][i % 3]
		for j: int in 4:
			var y0: Vector3 = top - Vector3.UP * (0.4 + j * 1.3)
			var bend: Vector3 = Vector3(cos(a), 0, -sin(a)) * 0.25 * (1.0 if j % 2 else -1.0)
			kit("cloth").sheet(y0 - Vector3.UP * 1.3 + bend, y0 - Vector3.UP * 1.3 + bend + out * (1.7 - 0.25 * j), y0 - bend + out * (1.9 - 0.25 * j), y0 - bend, Color(col if j % 2 == 0 else col.lightened(0.18), 0.2 + 0.2 * j))


func _bowl_at(c: Vector3, a: float, r: float) -> Vector3:
	var p: Vector3 = c + Vector3(cos(a), 0, -sin(a)) * r
	return Vector3(p.x, region.terrain.height_at(p), p.z)


# Pinwheels and paper shells

func _ways() -> Array:
	return spec["paths"].map(func(p: Dictionary) -> Array: return p["p"])


func _paved(at: Vector3) -> bool:
	for s: Array in [["MC_ARENA", 17.0], ["GC_ARENA", 36.0], ["SCARF_BARS", 10.0]]:
		if Geo.flat_distance(at, region.pt(s[0])) < s[1]:
			return true
	return false


func _pinwheels() -> void:
	## Paper pinwheels mark every path. Their sticks and their sails are two draws.
	var stick: MeshKit = MeshKit.new(7)
	stick.cyl(Vector3.ZERO, Vector3(0, 1.5, 0), 0.03, 0.025, Color.WHITE, 5)
	var wheel: MeshKit = MeshKit.new(8)
	wheel.jitter = 0.0
	for i: int in 6:
		var a: float = TAU * i / 6.0
		var p: Vector3 = Vector3(cos(a), sin(a), 0) * 0.46
		var q: Vector3 = Vector3(cos(a + 0.75), sin(a + 0.75), 0) * 0.34 + Vector3(0, 0, 0.12)
		var c: Color = Color(1, 1, 1, 0.0) if i % 2 == 0 else Color(0.72, 0.6, 0.82, 0.0)
		wheel.tri(Vector3(0, 0, 0.05), p, q, c, false)
		wheel.tri(Vector3(0, 0, 0.05), q, p, c, false)
	var foot: Array[Transform3D] = []
	var hub: Array[Transform3D] = []
	for path: Array in _ways():
		for j: int in path.size() - 1:
			var a: Vector2 = Vector2(path[j][0], path[j][1])
			var b: Vector2 = Vector2(path[j + 1][0], path[j + 1][1])
			var n: int = maxi(int(a.distance_to(b) / 7.0), 1)
			for i: int in n:
				var side: Vector2 = (b - a).normalized().orthogonal() * (3.6 if (i + j) % 2 else -3.6)
				var p: Vector2 = a.lerp(b, (i + 0.4) / n) + side
				var at: Vector3 = region.on_ground(p.x, p.y)
				if at.y < 0.8 or _paved(at) or region.terrain.slope_at(at) > 40.0:
					continue
				var tall: float = _rng.randf_range(0.8, 1.25)
				foot.append(Transform3D(Basis.from_scale(Vector3(1, tall, 1)), at))
				hub.append(Transform3D(Basis(Vector3.UP, 2.4 + _rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * tall), at + Vector3(0, 1.5 * tall, 0)))
	var spin: ShaderMaterial = FoldLandmark._wind(0.0)
	spin.set_shader_parameter("spin", 2.6)
	var sticks: MultiMeshInstance3D = FoldLandmark.crowd(stick.commit(), foot, [Art.c("wood_light")])
	var wheels: MultiMeshInstance3D = FoldLandmark.crowd(wheel.commit(spin), hub, [Art.c("fold_sky"), Art.c("fold_rose"), Art.c("fold_cream"), Art.c("fold_mint"), Art.c("apricot")])
	for m: MultiMeshInstance3D in [sticks, wheels]:
		m.visibility_range_end = 130.0
		add_child(m)


func _shells() -> void:
	## Small folded fans of paper rock stand in the grass beside the paths.
	var m: MeshKit = MeshKit.new(26)
	m.push(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, -0.15, 0)))
	FoldKit.fan(m, 1.6, 2.7, 7, [[0.3, Art.c("fold_plum")], [0.8, Art.c("fold_cream")], [0.9, Art.c("fold_plum_pale")], [1.0, Art.c("fold_paper")]], 0.12)
	m.pop()
	var spots: Array[Transform3D] = []
	for path: Array in _ways():
		for j: int in path.size() - 1:
			var a: Vector2 = Vector2(path[j][0], path[j][1])
			var b: Vector2 = Vector2(path[j + 1][0], path[j + 1][1])
			for i: int in maxi(int(a.distance_to(b) / 22.0), 1):
				var side: float = -1.0 if (i + j) % 2 else 1.0
				var p: Vector2 = a.lerp(b, _rng.randf()) + (b - a).normalized().orthogonal() * side * _rng.randf_range(5.5, 9.0)
				var at: Vector3 = region.on_ground(p.x, p.y)
				if at.y < 1.2 or _paved(at) or region.terrain.slope_at(at) > 30.0 or region.terrain.cover.route_distance(at) < 2.6:
					continue
				var turn: float = _rng.randf() * TAU
				for n: int in 3:
					var size: float = _rng.randf_range(0.7, 1.9) / (1.0 + 0.5 * n)
					var off: Vector3 = Vector3(cos(turn), 0, -sin(turn)) * 1.5 * n + Vector3(sin(turn), 0, cos(turn)) * 0.5 * n
					spots.append(Transform3D(Basis(Vector3.UP, turn + 0.35 * n).scaled(Vector3.ONE * size), Vector3(at.x + off.x, region.terrain.height_at(at + off), at.z + off.z)))
	var shells: MultiMeshInstance3D = FoldLandmark.crowd(m.commit(), spots, [Color.WHITE, Art.c("fold_sky_pale"), Color.WHITE, Art.c("lilac")])
	shells.visibility_range_end = 160.0
	add_child(shells)


# After the guardian

func _plan_vanes() -> void:
	## Fifty poles spread along the paths, cliffs and seats. The Ray's kites come to rest on them.
	_vanes = Node3D.new()
	add_child(_vanes)
	var places: Array[Vector3] = []
	for path: Array in _ways():
		for j: int in path.size() - 1:
			var a: Vector2 = Vector2(path[j][0], path[j][1])
			var b: Vector2 = Vector2(path[j + 1][0], path[j + 1][1])
			var p: Vector2 = a.lerp(b, 0.5) + (b - a).normalized().orthogonal() * (4.6 if j % 2 else -4.6)
			places.append(region.on_ground(p.x, p.y))
	var c: Vector3 = region.pt("GC_ARENA")
	var i: int = 0
	while places.size() < 50:
		places.append(_bowl_at(c, i * TAU / 23.0, 34.5))
		i += 1
	var k: MeshKit = MeshKit.new(19)
	var spots: Array[Transform3D] = []
	for j: int in 50:
		var high: float = 3.4 + 0.5 * (j % 3)
		k.cyl(places[j], places[j] + Vector3.UP * high, 0.07, 0.05, Art.c("wood"), 5)
		k.cyl(places[j] + Vector3(-0.5, high - 0.5, 0), places[j] + Vector3(0.5, high - 0.5, 0), 0.03, 0.03, Art.c("brass"), 4)
		_tops.append(places[j] + Vector3.UP * (high + 0.3))
		spots.append(Transform3D(Basis.from_euler(Vector3(-PI / 2.0 + 0.4, 0.9 + 0.15 * (j % 4), 0)), _tops[j]))
	_vanes.add_child(k.node())
	var m: MeshKit = MeshKit.new(20)
	FoldKit.kite(m, 1.1, Color(1, 1, 1, 0.8), Color(0.74, 0.68, 0.8, 0.8))
	_vanes.add_child(FoldLandmark.crowd(m.commit(FoldLandmark._wind(0.5)), spots, [Art.c("fold_cream"), Art.c("fold_sky"), Art.c("fold_plum_pale"), Art.c("fold_rose"), Art.c("fold_mint")]))
	_vanes.visible = false


func lighten() -> void:
	## Small working parts are not drawn from afar and cast no shadow. Creatures and people keep theirs.
	for m: MeshInstance3D in _fold.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.visibility_range_end > 0.0 or _is_alive(m):
			continue
		var size: float = m.mesh.get_aabb().get_longest_axis_size()
		if size < 9.0:
			m.visibility_range_end = 60.0 + size * 14.0
		if size < 5.5:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for b: Boss in [_fold.stage.ram, _fold.bowl.ray]:
		for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			if m.mesh != null and m.mesh.get_aabb().get_longest_axis_size() < 0.9:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for r: ThreadRing in _fold.rings.values():
		Art.hide_beyond(r, 110.0)
	for id: String in ["yard", "bowl", "organs", "bridge"]:
		get_node(id).visibility_range_end = 300.0
	# The seats lie flat on the slope, so their shadows would cost more than they show.
	get_node("bowl").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _is_alive(n: Node) -> bool:
	while n != _fold:
		if n is Boss or n is Npc or n is ThreadRing:
			return true
		n = n.get_parent()
	return false


func vane_tops() -> Array[Vector3]:
	return _tops


func set_restored(on: bool) -> void:
	_vanes.visible = on
