class_name BellDressing
extends Dressing
## Bellwake's scenery from data/dressing_bellwake.json. Same kits as the other islands, but painted with the town's
## own material, so stalls, tables and nets catch the lamplight when it comes on.


static func build(r: RegionBellwake) -> BellDressing:
	var d: BellDressing = BellDressing.new()
	d.begin(r)
	var cloth: MeshKit = d.kit("cloth")
	d.stalls(d.kit("market"), d.kit("market_fine"), cloth)
	d._tables(d.kit("market"), d.kit("market_fine"))
	# The square and the streets round the tower are two meshes, so only one of them is drawn in full.
	var all: Dictionary = d.spec
	for part: String in ["market", "streets"]:
		d.spec = all.duplicate()
		for list: String in ["nets", "clutter", "lamps", "bunting", "bollards", "tubs", "boats"]:
			d.spec[list] = all.get(list, []).filter(func(q: Array) -> bool: return (float(q[1]) < 0.0) == (part == "market"))
		d.harbour_props(d.kit(part), d.kit(part + "_fine"), cloth)
	d.spec = all
	d._lamps(r.town)
	d._landing()
	d.finish()
	return d


func finish() -> void:
	super.finish()
	for n: Node in get_children():
		if n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() > 0 and n.mesh.surface_get_material(0) == Art.solid():
			n.material_override = region.paint
			if n.name.ends_with("fine"):
				n.visibility_range_end = 78.0


func deck(e: float, n: float) -> Vector3:
	return region.enu(e, n, region.spec["deck_up"])


func _lamps(town: BellTown) -> void:
	## A glow for every lamp the kits have hung up.
	for l: Array in spec["lamps"]:
		var arm: Vector3 = Basis(Vector3.UP, deg_to_rad(l[2])) * Vector3(0, 0, 0.62)
		town.lamp(deck(l[0], l[1]) + arm + Vector3.UP * (float(l[3]) - 0.7), 2.4, true)
	for s: Array in spec["stalls"]:
		town.lamp(deck(s[0], s[1]) + Basis(Vector3.UP, deg_to_rad(s[2])) * Vector3(0.4, 2.15, 0.5), 1.8, true, true)


func _tables(k: MeshKit, fine: MeshKit) -> void:
	## Round tables with bowls, bread and a candle, and stools that have just been pushed back.
	for t: Array in spec["tables"]:
		var at: Vector3 = deck(t[0], t[1])
		k.lathe_at(at, [Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.09, 0.12), Vector2(0.09, 0.68), Vector2(0.72, 0.70), Vector2(0.72, 0.78), Vector2(0.0, 0.78)], 12, Art.mat("wood_light", Art.PLANK))
		region.solids.solid(at + Vector3.UP * 0.4, Vector3(1.1, 0.8, 1.1))
		for i: int in 3:
			var a: float = TAU * i / 3.0 + t[0]
			var out: Vector3 = Vector3(cos(a), 0, sin(a))
			fine.lathe_at(at + out * 1.15, [Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.15, 0.42), Vector2(0.24, 0.46), Vector2(0.0, 0.48)], 8, Art.mat("wood", Art.PLANK))
			fine.lathe_at(at + out * 0.44 + Vector3.UP * 0.78, [Vector2(0.05, 0.0), Vector2(0.14, 0.09), Vector2(0.12, 0.09), Vector2(0.0, 0.04)], 8, Art.c(["cream", "hull_mint", "hull_rose"][i]))
		fine.ball(at + Vector3(0.1, 0.86, -0.1), Vector3(0.2, 0.1, 0.13), Art.c("apricot").darkened(0.2), 7, 4)
		fine.cyl(at + Vector3(-0.12, 0.78, 0.08), at + Vector3(-0.12, 0.95, 0.08), 0.04, 0.035, Art.c("cream"), 6)
		fine.ball(at + Vector3(-0.12, 1.0, 0.08), Vector3(0.035, 0.07, 0.035), Art.mat("bell_window", Art.GLOW), 6, 4)
		region.town.lamp(at + Vector3(-0.12, 1.0, 0.08), 1.3, true)


func _landing() -> void:
	## The last platform before the hall. Somebody has kept it swept, lit and watered.
	var k: MeshKit = kit("landing")
	var fine: MeshKit = kit("landing_fine")
	for q: Array in spec["landing"]:
		var at: Vector3 = region.enu(q[1], q[2], 46.0)
		match q[0]:
			"lamp":
				PropKit.lamp_post(k, at, deg_to_rad(q[3]), 3.4)
				region.town.lamp(at + Basis(Vector3.UP, deg_to_rad(q[3])) * Vector3(0, 0, 0.62) + Vector3.UP * 2.7, 2.6, true)
			"tub": PropKit.flower_tub(fine, at)
			"heap": PropKit.heap(k, at)
			"net": PropKit.net_rack(fine, at, deg_to_rad(q[3]), 3.0)
			"bunting": PropKit.bunting(fine, kit("cloth"), region.enu(q[1], q[2], q[3]), region.enu(q[4], q[5], q[6]), 0.055, spec["flags"])
