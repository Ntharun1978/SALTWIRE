class_name QuayDressing
extends Dressing
## The town around Spindle Quay's walkways: the post office, the market, the harbour and the bell tower.

var office: PostOffice


static func build(r: Region) -> QuayDressing:
	var d: QuayDressing = QuayDressing.new()
	d.begin(r)
	var cloth: MeshKit = d.kit("cloth")
	d.office = PostOffice.new()
	d.add_child(d.office)
	d.office.build(r, d.kit("hall"), d.kit("hall_fine"), cloth)
	d.houses()
	d._tower(d.kit("hill"))
	d.stalls(d.kit("market"), d.kit("market_fine"), cloth)
	QuayFloor.lay(r, d.kit("floor"))
	d.harbour_props(d.kit("harbour"), d.kit("harbour_fine"), cloth)
	d._bell_frame(d.kit("market"))
	d.shore_rocks("boulder", 900, 0.45, -1.2, 1.3, Vector2(0.4, 1.5))
	d.shore_rocks("reeds", 900, 0.4, 0.55, 1.4, Vector2(0.8, 1.2))
	d.cliff_rocks("boulder", 1, Vector2(0.7, 1.5))
	d.finish()
	return d


func _tower(k: MeshKit) -> void:
	var t: Array = spec["tower"]
	var foot: Vector3 = footing(t[0], t[1], 3.0)
	var yaw: float = deg_to_rad(t[2])
	k.at(foot, yaw)
	TownKit.bell_tower(k)
	k.pop()
	region.solids.solid(foot + Vector3.UP * 7.0, Vector3(5.4, 14, 5.4), Basis(Vector3.UP, yaw), false)


func _bell_frame(k: MeshKit) -> void:
	## The pilot's bell on its stone platform.
	var wood: Color = Art.c("wood_dark")
	k.at(region.enu(-50.0, 30.3, 3.0))
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(s * 1.15, 0, 0), Vector3(s * 0.85, 3.3, 0), 0.22, 0.22, wood)
		k.beam(Vector3(s * 1.0, 1.9, 0), Vector3(s * 0.35, 3.0, 0), 0.12, 0.12, wood)
	k.box(Vector3(0, 3.3, 0), Vector3(2.7, 0.22, 0.26), wood)
	TownKit.gable_roof(k, Vector3(0, 3.5, 0), 2.8, 1.3, 0.55, 0.2, Art.mat("tile_teal", Art.TILE))
	k.lathe_at(Vector3(0, 2.05, 0), [Vector2(0.0, 0.0), Vector2(0.52, 0.02), Vector2(0.44, 0.18), Vector2(0.32, 0.55), Vector2(0.26, 0.8), Vector2(0.0, 0.95)], 11, Art.mat("brass", Art.BRASS))
	k.cyl(Vector3(0, 1.75, 0), Vector3(0, 2.1, 0), 0.05, 0.05, Art.c("trim"), 5)
	k.pop()
