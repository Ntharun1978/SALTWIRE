class_name BellTown
extends Node3D
## Hundreds of lashed boats. Near ones are MultiMeshes that rock, far ones one plain mesh per district.
## Lamps are one MultiMesh of glowing cards and one of their reflections.

const NEAR_M: float = 92.0
const CELL_M: float = 44.0

var glow: BellGlow
var lamps: Array[Dictionary] = []


func build() -> void:
	_boats()
	_boat_lamps()


func _boats() -> void:
	var near: ShaderMaterial = glow.own("bell_town", {"bob": 1.0})
	var plain: ShaderMaterial = glow.own("bell_town")
	var meshes: Array[ArrayMesh] = []
	for kind: int in BellwakePlan.SIZE.size():
		meshes.append(BoatKit.mesh(kind).commit(near))
	var cells: Dictionary = {}
	for b: Dictionary in BellwakePlan.boats():
		var key: Vector2i = Vector2i((b["at"] / CELL_M).floor())
		if not cells.has(key):
			cells[key] = []
		cells[key].append(b)
	for key: Vector2i in cells:
		var mid: Vector3 = BellwakePlan.world_of({"at": (Vector2(key) + Vector2.ONE * 0.5) * CELL_M, "yaw": 0.0}).origin
		var far: MeshKit = MeshKit.new(3)
		var sorted: Dictionary = {}
		for b: Dictionary in cells[key]:
			var place: Transform3D = BellwakePlan.world_of(b)
			place.origin -= mid
			BoatKit.far(far, b, place)
			if not sorted.has(b["kind"]):
				sorted[b["kind"]] = []
			sorted[b["kind"]].append([place, b["tint"]])
		var f: MeshInstance3D = far.node(plain, false)
		f.visibility_range_begin = NEAR_M
		add_child(f)
		f.global_position = mid
		for kind: int in sorted:
			var n: MultiMeshInstance3D = many(meshes[kind], sorted[kind])
			n.visibility_range_end = NEAR_M
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind in [BellwakePlan.Kind.HOUSE, BellwakePlan.Kind.TALL] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# One shared box, so every kind in a district changes over at the same distance as its far mesh.
			n.custom_aabb = f.mesh.get_aabb()
			add_child(n)
			n.global_position = mid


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
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var halos: Array = []
	var pools: Array = []
	var papers: Array = []
	for l: Dictionary in lamps:
		var tone: Color = Art.c("bell_window" if l["warm"] else "bell_lantern")
		halos.append([Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(l["size"]) * 1.7), l["at"]), tone])
		if l["at"].y < 12.0:
			pools.append([Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(l["size"])), l["at"]), tone])
		if l["paper"]:
			papers.append([Transform3D(Basis(Vector3.UP, l["at"].x), l["at"]), Color.WHITE])
	for q: Array in [[halos, false], [pools, true]]:
		var n: MultiMeshInstance3D = many(quad, q[0])
		n.material_override = glow.own("bell_halo", {"streak": q[1]})
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Data.origin("bellwake") + Vector3(-190, -5, -190), Vector3(380, 140, 380))
		n.sorting_offset = 40.0 if not q[1] else 20.0
		add_child(n)
	if not papers.is_empty():
		var k: MeshKit = MeshKit.new(2)
		k.lathe([Vector2(0.1, -0.24), Vector2(0.23, -0.06), Vector2(0.21, 0.12), Vector2(0.1, 0.24)], 7, [Color(Art.c("bell_lantern"), BoatKit.GLASS)], false)
		k.cyl(Vector3(0, 0.22, 0), Vector3(0, 0.4, 0), 0.02, 0.02, Art.c("bell_tar"), 4)
		var p: MultiMeshInstance3D = many(k.commit(glow.own("bell_town")), papers)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
