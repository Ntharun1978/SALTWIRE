class_name BellTown
extends Node3D
## Hundreds of lashed boats. Near ones are MultiMeshes that rock, far ones one plain mesh per district.
## Lamps are one MultiMesh of glowing cards and one of their reflections.

const NEAR_M: float = 62.0
const CELL_M: float = 44.0

var glow: BellGlow
var lamps: Array[Dictionary] = []
## Each is {far: the plain mesh, mid, rows: boats per kind, near}.
var _districts: Array[Dictionary] = []
var _fleet: Array[MultiMeshInstance3D] = []
var _picked: Array[int] = [-1]


func build() -> void:
	_boats()
	_boat_lamps()


func _boats() -> void:
	var near: ShaderMaterial = glow.own("bell_town", {"bob": 1.0})
	var plain: ShaderMaterial = glow.own("bell_town")
	var cells: Dictionary = {}
	var most: Array[int] = []
	most.resize(BellwakePlan.SIZE.size())
	most.fill(0)
	for b: Dictionary in BellwakePlan.boats():
		var key: Vector2i = Vector2i((b["at"] / CELL_M).floor())
		if not cells.has(key):
			cells[key] = []
		cells[key].append(b)
		most[b["kind"]] += 1
	for key: Vector2i in cells:
		var mid: Vector3 = BellwakePlan.world_of({"at": (Vector2(key) + Vector2.ONE * 0.5) * CELL_M, "yaw": 0.0}).origin
		var far: MeshKit = MeshKit.new(3)
		var rows: Array[PackedFloat32Array] = []
		for kind: int in BellwakePlan.SIZE.size():
			rows.append(PackedFloat32Array())
		for b: Dictionary in cells[key]:
			var place: Transform3D = BellwakePlan.world_of(b)
			rows[b["kind"]].append_array(_row(place, b["tint"]))
			place.origin -= mid
			BoatKit.far(far, b, place)
		var f: MeshInstance3D = far.node(plain, false)
		add_child(f)
		f.global_position = mid
		_districts.append({"far": f, "mid": mid, "rows": rows, "near": false})
	for kind: int in BellwakePlan.SIZE.size():
		var n: MultiMeshInstance3D = many(BoatKit.mesh(kind).commit(near), [])
		n.multimesh.instance_count = most[kind]
		n.multimesh.visible_instance_count = 0
		n.custom_aabb = AABB(Data.origin("bellwake") + Vector3(-190, -5, -190), Vector3(380, 60, 380))
		# Moonlight is weak and most of these shadows would fall on water.
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_fleet.append(n)
	# After the camera has moved for this frame.
	process_priority = 90


static func _row(t: Transform3D, tint: Color) -> PackedFloat32Array:
	## One boat as a MultiMesh stores it.
	var b: Basis = t.basis
	return PackedFloat32Array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, tint.r, tint.g, tint.b, tint.a])


func _process(_delta: float) -> void:
	## Only the districts near the camera and in view use the detailed boats: one draw call per kind of boat.
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	var planes: Array[Plane] = cam.get_frustum()
	var picked: Array[int] = []
	for i: int in _districts.size():
		var d: Dictionary = _districts[i]
		# A little slack, so a district at the edge does not flicker between its two forms.
		var near: bool = cam.global_position.distance_to(d["mid"]) < NEAR_M + (4.0 if d["near"] else 0.0)
		if near != d["near"]:
			d["near"] = near
			d["far"].visible = not near
		if near and planes.all(func(p: Plane) -> bool: return p.distance_to(d["mid"]) < CELL_M * 0.85):
			picked.append(i)
	if picked == _picked:
		return
	_picked = picked
	for kind: int in _fleet.size():
		var buffer: PackedFloat32Array = []
		for i: int in picked:
			buffer.append_array(_districts[i]["rows"][kind])
		var mm: MultiMesh = _fleet[kind].multimesh
		mm.visible_instance_count = buffer.size() / 16
		_fleet[kind].visible = not buffer.is_empty()
		buffer.resize(mm.instance_count * 16)
		mm.buffer = buffer


static func many(mesh: Mesh, items: Array) -> MultiMeshInstance3D:
	## Each item is [transform, colour].
	var m: MultiMesh = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = items.size()
	for i: int in items.size():
		m.set_instance_transform(i, items[i][0])
		m.set_instance_color(i, items[i][1])
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = m
	return n


func lamp(at: Vector3, size: float, warm: bool = false, paper: bool = false) -> void:
	## `paper` lamps also get a lantern you can see up close.
	lamps.append({"at": at, "size": size, "warm": warm, "paper": paper})


static func halo(size: float) -> MeshInstance3D:
	## One loose glowing card. The owner sets its "wave".
	var m: MeshInstance3D = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	m.mesh = q
	m.scale = Vector3.ONE * size
	m.material_override = Art.own("bell_halo")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.sorting_offset = 40.0
	m.extra_cull_margin = 8.0
	return m


func _boat_lamps() -> void:
	var i: int = 0
	for b: Dictionary in BellwakePlan.boats():
		var place: Transform3D = BellwakePlan.world_of(b)
		var size: Array = BellwakePlan.SIZE[b["kind"]]
		i += 1
		match b["kind"]:
			BellwakePlan.Kind.ROW:
				if i % 3 == 0:
					lamp(place * Vector3(0, 1.5, -1.7), 1.5)
			BellwakePlan.Kind.CABIN: lamp(place * Vector3(0, 3.0, -2.6), 2.0, i % 4 == 0)
			BellwakePlan.Kind.SMACK: lamp(place * Vector3(0, 9.8, -1.0), 2.2)
			BellwakePlan.Kind.BARGE: lamp(place * Vector3(0, 1.9, -2.4), 3.0, true)
			_:
				lamp(place * Vector3(0, 2.9, -float(size[0]) * 0.36), 2.3, i % 3 == 0)


func light_up() -> void:
	## Call once all lamps are known.
	glow.map_lamps(lamps)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var halos: Array = []
	var pools: Array = []
	var papers: Array = []
	for l: Dictionary in lamps:
		var tone: Color = Art.c("bell_hearth" if l["warm"] else "bell_lantern")
		halos.append([Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(l["size"]) * 1.7), l["at"]), tone])
		if l["at"].y < 12.0:
			pools.append([Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(l["size"])), l["at"]), tone])
		if l["paper"]:
			papers.append([Transform3D(Basis(Vector3.UP, l["at"].x), l["at"]), Art.c("bell_hearth") if l["warm"] else Art.c("bell_lantern")])
	for q: Array in [[halos, false], [pools, true]]:
		var n: MultiMeshInstance3D = many(quad, q[0])
		n.material_override = glow.own("bell_halo", {"streak": q[1]})
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Data.origin("bellwake") + Vector3(-190, -5, -190), Vector3(380, 140, 380))
		n.sorting_offset = 40.0 if not q[1] else 20.0
		add_child(n)
	if not papers.is_empty():
		var k: MeshKit = MeshKit.new(2)
		k.lathe([Vector2(0.1, -0.24), Vector2(0.23, -0.06), Vector2(0.21, 0.12), Vector2(0.1, 0.24)], 7, [Color(1, 1, 1, BoatKit.GLASS)], false)
		k.cyl(Vector3(0, 0.22, 0), Vector3(0, 0.4, 0), 0.02, 0.02, Art.c("bell_tar"), 4)
		var p: MultiMeshInstance3D = many(k.commit(glow.own("bell_town")), papers)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
