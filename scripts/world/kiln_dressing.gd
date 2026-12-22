class_name KilnDressing
extends Dressing
## Kiln Sound's scenery: salt works on the flats, bottle kilns, blue glass on racks, the warm workshop,
## the cart's rails and the bricked ring of the annealing chamber. Places are in data/dressing_kiln.json.


static func build(r: RegionKiln) -> KilnDressing:
	var d: KilnDressing = KilnDressing.new()
	d.begin(r)
	d.shore_rocks("basalt", 1700, 0.42, -1.2, 1.1, Vector2(0.5, 2.2))
	d.shore_rocks("saltgrass", 1900, 0.42, 0.6, 1.7, Vector2(0.8, 1.2))
	d.cliff_rocks("basalt", 2, Vector2(1.0, 2.1), 0.9)
	d.houses()
	d.harbour_props(d.kit("works"), d.kit("works_fine"), d.kit("cloth"))
	d._salt_works(d.kit("salt"))
	d._bottle_kilns(d.kit("kilns"))
	d._racks(d.kit("glassware_fine"))
	d._workshop(d.kit("shop"), d.kit("shop_fine"))
	d._forge(d.kit("shelfware"), d.kit("cloth"))
	d._rails(d.kit("rails"))
	d._bowl_rooms(d.kit("bowls"), d.kit("bowls_fine"))
	d._chamber(d.kit("chamber"))
	d._lookout(d.kit("lookout"), d.kit("cloth"))
	d.finish()
	return d


func e(east: float, north: float, up: float) -> Vector3:
	return region.enu(east, north, up)


func _glass(i: int) -> Color:
	return Art.c(["glass_blue", "glass_light", "sea_glass", "glass_pale", "plum", "glass_deep", "tile_teal"][posmod(i, 7)])


func vase(k: MeshKit, at: Vector3, h: float, i: int) -> void:
	## Five simple shapes of blown glass.
	var r: float = h * [0.30, 0.42, 0.24, 0.36, 0.48][posmod(i, 5)]
	var neck: float = r * [0.35, 0.30, 0.55, 0.9, 0.22][posmod(i, 5)]
	var c: Color = _glass(i)
	k.at(at, i * 1.3)
	k.lathe([Vector2(r * 0.55, 0), Vector2(r, h * 0.32), Vector2(r * 0.8, h * 0.58), Vector2(neck, h * 0.8), Vector2(neck * 1.25, h), Vector2(neck * 0.8, h * 0.98)], 9, [c.darkened(0.25), c, c, c.lightened(0.15), c.lightened(0.3), c.darkened(0.3)])
	k.pop()


# The flats

func _salt_works(k: MeshKit) -> void:
	for h: Array in spec["heaps"]:
		KilnParts.heap(k, region.on_ground(h[0], h[1], -0.05), h[2], h[3])
		region.solids.pillar(region.on_ground(h[0], h[1], -0.5), float(h[3]), float(h[2]) * 0.62)
		# A wooden rake leans on every third heap.
		if int(absf(h[0])) % 3 == 0:
			var foot: Vector3 = region.on_ground(h[0] + float(h[2]) * 1.1, h[1] - 0.6)
			var top: Vector3 = region.on_ground(h[0] + float(h[2]) * 0.2, h[1] - 0.2) + Vector3.UP * (float(h[3]) + 0.3)
			k.beam(foot, top, 0.07, 0.07, Art.c("wood"))
			k.beam(foot + Vector3(-0.5, 0.05, 0.3), foot + Vector3(0.5, 0.05, -0.3), 0.1, 0.16, Art.c("wood_dark"))
	for d: Array in spec["dykes"]:
		var a: Vector3 = region.on_ground(d[0], d[1], 0.06)
		var b: Vector3 = region.on_ground(d[2], d[3], 0.06)
		var n: int = int(a.distance_to(b) / 2.4)
		for i: int in n:
			var p: Vector3 = a.lerp(b, float(i) / n)
			var q: Vector3 = a.lerp(b, (i + 0.94) / n)
			k.beam(p, q, 0.22, 0.34, Art.mat("wood_dark", Art.PLANK))
			k.box(p + Vector3.UP * 0.1, Vector3(0.2, 0.7, 0.2), Art.c("wood"), Art.c("salt"))


# Kilns

func _bottle_kilns(k: MeshKit) -> void:
	var brick: Color = Art.mat("brick", Art.BLOCK)
	var dark: Color = Art.mat("brick_dark", Art.BLOCK)
	for q: Array in spec["kilns"]:
		var s: float = q[2]
		var at: Vector3 = footing(q[0], q[1], 3.0 * s) - Vector3.UP * 0.7
		k.at(at, float(q[0]), s)
		k.lathe([Vector2(3.6, 0), Vector2(3.7, 1.2), Vector2(3.5, 4.0), Vector2(2.6, 6.4), Vector2(1.5, 8.4), Vector2(1.15, 10.6), Vector2(1.1, 12.4), Vector2(1.4, 12.6), Vector2(1.4, 13.1), Vector2(0.9, 13.1), Vector2(0.8, 12.0)], 14, [dark, dark, brick, brick, brick, brick, dark, dark, Art.c("basalt_light"), Art.c("basalt"), Art.c("basalt")], false)
		for y: Array in [[1.3, 3.75], [4.6, 3.35], [8.2, 1.65]]:
			k.ring(Vector3(0, y[0], 0), Vector3.UP, y[1], 0.11, Art.c("basalt"), 14, 4)
		# An arched mouth with a glow, and a stack of ware waiting.
		k.box(Vector3(0, 1.2, 3.35), Vector3(1.9, 2.5, 0.9), dark)
		k.box(Vector3(0, 1.05, 3.72), Vector3(1.2, 1.9, 0.24), Art.mat("molten", Art.GLOW) if int(q[3]) == 1 else Art.c("basalt"))
		for i: int in 5:
			vase(k, Vector3(1.7 + 0.45 * (i % 3), 0.75, 3.4 + 0.4 * (i / 3)), 0.55 + 0.1 * (i % 2), i + int(q[0]))
		k.pop()
		region.solids.pillar(at, 12.0 * s, 3.7 * s)
		if int(q[3]) == 1:
			var smoke: CPUParticles3D = Steam.make(9, 5.0, 1.5, 1.6 * s)
			smoke.preprocess = 5.0
			smoke.visibility_range_end = 170.0
			add_child(smoke)
			smoke.global_position = at + Vector3.UP * 13.0 * s
			smoke.emitting = true


func _racks(k: MeshKit) -> void:
	## Shelves of finished glass standing out in the light.
	for q: Array in spec["racks"]:
		k.at(deck(q[0], q[1]), deg_to_rad(q[2]))
		for x: float in [-1.5, 1.5]:
			k.box(Vector3(x, 0.95, 0), Vector3(0.12, 1.9, 0.5), Art.c("wood_dark"))
		for level: int in 3:
			k.box(Vector3(0, 0.35 + level * 0.65, 0), Vector3(3.1, 0.07, 0.55), Art.c("wood"))
			for i: int in 6:
				vase(k, Vector3(-1.25 + i * 0.5, 0.39 + level * 0.65, 0.04 * (i % 3)), 0.30 + 0.16 * absf(sin(i * 2.3 + level)), i * 3 + level + int(absf(q[0])))
		k.pop()
	for q: Array in spec["drums"]:
		var at: Vector3 = deck(q[0], q[1])
		PropKit.barrel(k, at, 1.0)
		PropKit.barrel(k, at + Vector3(0.95, 0, 0.35), 0.8)


# The workshop

func _workshop(k: MeshKit, fine: MeshKit) -> void:
	var f: float = KilnWorks.SHOP_FLOOR
	var dark: Color = Art.c("wood_dark")
	# The furnace: a domed mouth in the west wall, bright all day.
	k.at(e(-42.6, -45.5, f), PI / 2.0)
	k.lathe([Vector2(1.7, 1.5), Vector2(1.6, 2.1), Vector2(1.1, 2.9), Vector2(0.55, 3.3), Vector2(0.5, 5.4)], 12, [Art.mat("brick", Art.BLOCK)], false, Vector2(1.0, 0.7))
	k.box(Vector3(0, 1.15, 1.05), Vector3(1.3, 1.0, 0.16), Art.mat("molten", Art.GLOW))
	k.box(Vector3(0, 1.15, 1.10), Vector3(0.7, 0.5, 0.14), Art.mat("molten_core", Art.GLOW))
	for x: float in [-0.85, 0.85]:
		k.box(Vector3(x, 1.1, 1.05), Vector3(0.36, 1.5, 0.3), Art.mat("brick_dark", Art.BLOCK))
	k.box(Vector3(0, 1.85, 1.05), Vector3(2.1, 0.3, 0.34), Art.mat("brick_dark", Art.BLOCK))
	k.pop()
	# Blowpipes against the wall, a marver table, and a bench of cooling glass.
	for i: int in 5:
		fine.cyl(e(-43.6, -42.6 + i * 0.28, f), e(-43.72, -42.6 + i * 0.28, f + 1.9), 0.025, 0.02, Art.c("steel"), 5)
	k.box(e(-40.0, -48.8, f + 0.86), Vector3(2.6, 0.12, 1.1), Art.c("steel"))
	for x: float in [-1.1, 1.1]:
		k.box(e(-40.0 + x, -48.8, f + 0.42), Vector3(0.14, 0.84, 0.9), dark)
	for i: int in 5:
		vase(fine, e(-40.9 + i * 0.45, -48.7 + 0.2 * (i % 2), f + 0.92), 0.34 + 0.08 * (i % 3), i + 2)
	for side: Array in [[-50.66, -37.4], [-50.66, -34.4]]:
		var at: Vector3 = e(side[1], side[0], f)
		for level: int in 3:
			fine.box(at + Vector3(0, 1.0 + level * 0.62, 0), Vector3(2.7, 0.07, 0.42), Art.c("wood"))
			for i: int in 6:
				vase(fine, at + Vector3(-1.1 + i * 0.44, 1.04 + level * 0.62, 0), 0.28 + 0.18 * absf(sin(i * 1.7 + level * 2.0)), i * 2 + level * 3)
	# Lamps of blown glass on long cords, two warm and one unlit.
	for q: Array in [[-38.6, -42.0, 1], [-33.4, -42.4, 1], [-36.2, -47.6, 0]]:
		var hook: Vector3 = e(q[0], q[1], f + 5.0)
		fine.cyl(hook, hook - Vector3.UP * 1.9, 0.015, 0.015, dark, 4)
		fine.ball(hook - Vector3.UP * 2.1, Vector3(0.26, 0.24, 0.26), Art.mat("lamp_warm", Art.GLOW) if int(q[2]) == 1 else Art.c("glass_light"), 9, 6)
	k.beam(e(-44, -44.5, f + 4.3), e(-28, -44.5, f + 4.3), 0.3, 0.3, dark)
	for x: float in [-40.0, -36.0, -32.0]:
		k.beam(e(x, -50.9, f + 4.2), e(x, -38.1, f + 4.2), 0.22, 0.26, dark)
	for q: Array in [[-40.4, -45.5, 1.7, "molten", 3.2, 11.0], [-35.0, -42.6, 2.7, "lamp_warm", 1.8, 11.0]]:
		var glow: OmniLight3D = OmniLight3D.new()
		glow.light_color = Art.c(q[3])
		glow.light_energy = q[4]
		glow.omni_range = q[5]
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 50.0
		add_child(glow)
		glow.global_position = e(q[0], q[1], f + float(q[2]))
	# Outside: a chimney, a rain gutter and glass hung in the eaves.
	k.box(e(-42.6, -45.5, f + 6.6), Vector3(1.3, 4.0, 1.3), Art.mat("brick", Art.BLOCK))
	k.box(e(-42.6, -45.5, f + 8.7), Vector3(1.6, 0.3, 1.6), Art.mat("brick_dark", Art.BLOCK))
	for i: int in 9:
		var x: float = -43.0 + i * 1.8
		var hang: Vector3 = e(x, -36.9, f + 3.7)
		fine.cyl(hang, hang - Vector3.UP * (0.5 + 0.2 * (i % 3)), 0.01, 0.01, dark, 3)
		fine.ball(hang - Vector3.UP * (0.62 + 0.2 * (i % 3)), Vector3.ONE * 0.13, _glass(i), 7, 5)


func _forge(k: MeshKit, cloth: MeshKit) -> void:
	## Where Dev is expected: a cooling trough under a blue awning.
	var at: Vector3 = region.pt("FORGE")
	k.at(at + Vector3(2.6, 0, 1.6), 0.6)
	k.box(Vector3(0, 0.5, 0), Vector3(3.0, 1.0, 1.2), Art.mat("stone_dark", Art.BLOCK), Art.c("glass_light"))
	k.box(Vector3(0, 0.96, 0), Vector3(2.7, 0.12, 0.9), Art.c("glass_deep"))
	k.pop()
	for q: Vector2 in [Vector2(-2.6, 1.9), Vector2(2.2, 3.9)]:
		k.box(at + Vector3(q.x, 1.6, q.y), Vector3(0.18, 3.2, 0.18), Art.c("wood_dark"))
	cloth.push(Transform3D(Basis(Vector3.UP, -0.4), at + Vector3(0.0, 3.3, 2.6)))
	PropKit.awning(cloth, Vector3.ZERO, 5.0, 2.6, Art.c("glass_blue"), Art.c("cream"))
	cloth.pop()


# The cart and the rooms above

func _rails(k: MeshKit) -> void:
	for id: String in ["left", "right"]:
		var c: Curve3D = KilnCart.track(region, id)
		var full: float = c.get_baked_length()
		var n: int = int(full / 0.85)
		var last: Array = []
		for i: int in n + 1:
			var t: Transform3D = c.sample_baked_with_rotation(full * i / n, true)
			var side: Vector3 = Vector3(t.basis.x.x, 0, t.basis.x.z).normalized()
			var at: Vector3 = t.origin + Vector3.UP * 0.10
			k.beam(at - side * 0.95, at + side * 0.95, 0.24, 0.12, Art.c("wood_dark"))
			var now: Array = [at - side * 0.62 + Vector3.UP * 0.12, at + side * 0.62 + Vector3.UP * 0.12]
			if i > 0:
				for j: int in 2:
					k.beam(last[j], now[j], 0.09, 0.13, Art.c("steel"))
			last = now
			# Trestles where the ground falls away.
			var foot: float = region.terrain.height_at(at)
			if i % 4 == 0 and at.y - foot > 0.7:
				for s: float in [-1.0, 1.0]:
					k.beam(Vector3(at.x, foot - 0.4, at.z) + side * s * 1.5, at + side * s * 0.8, 0.22, 0.22, Art.c("wood"))
				k.beam(at - side * 1.1 - Vector3.UP * 0.2, at + side * 1.1 - Vector3.UP * 0.2, 0.26, 0.26, Art.c("wood_dark"))
	# Kiln view: a buffer, a railing and a bench.
	var top: Vector3 = region.pt("KILN_VIEW")
	for i: int in 9:
		var a: float = lerpf(-1.9, 1.9, i / 8.0)
		var b: float = lerpf(-1.9, 1.9, (i + 1) / 8.0)
		var p: Vector3 = top + Vector3(cos(a), 0, sin(a)) * 5.6
		k.box(p + Vector3.UP * 0.5, Vector3(0.14, 1.1, 0.14), Art.c("wood_dark"))
		if i < 8:
			var q: Vector3 = top + Vector3(cos(b), 0, sin(b)) * 5.6
			k.beam(p + Vector3.UP * 1.0, q + Vector3.UP * 1.0, 0.1, 0.1, Art.c("wood_light"))
	k.box(top + Vector3(2.6, 0.45, 2.4), Vector3(2.2, 0.12, 0.6), Art.c("wood_light"))


func _bowl_rooms(k: MeshKit, fine: MeshKit) -> void:
	var c: Vector3 = region.pt("BOWLS")
	# The long bench under the bowls, and shelves of stamped copies that all have the same crack.
	k.box(c + Vector3(0, 0.92, 2.4), Vector3(9.4, 0.14, 1.0), Art.mat("wood_light", Art.PLANK))
	for x: float in [-4.2, 0.0, 4.2]:
		k.box(c + Vector3(x, 0.45, 2.4), Vector3(0.2, 0.9, 0.8), Art.c("wood_dark"))
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = c + Vector3(side * 5.7, 0, -3.8)
		for level: int in 4:
			fine.box(at + Vector3(0, 0.5 + level * 0.62, 0), Vector3(0.5, 0.07, 5.4), Art.c("wood"))
			for i: int in 8:
				fine.at(at + Vector3(0, 0.54 + level * 0.62, -2.35 + i * 0.67))
				KilnParts.bowl(fine, Art.c("salt_shade"), "none")
				fine.pop()
	for z: float in [-7.6, 0.0, 7.6]:
		k.beam(c + Vector3(-6.2, 5.0, z), c + Vector3(6.2, 5.0, z), 0.26, 0.3, Art.c("wood_dark"))
	for q: Vector2 in [Vector2(-3, -3), Vector2(3, 3), Vector2(3, -6)]:
		var hook: Vector3 = c + Vector3(q.x, 5.2, q.y)
		fine.cyl(hook, hook - Vector3.UP * 1.5, 0.015, 0.015, Art.c("wood_dark"), 4)
		fine.ball(hook - Vector3.UP * 1.7, Vector3(0.24, 0.22, 0.24), Art.mat("lamp_warm", Art.GLOW), 9, 6)
	# A cot and a drying line in the nursery.
	var n: Vector3 = region.pt("NURSERY")
	k.box(n + Vector3(1.9, 0.55, -1.6), Vector3(1.5, 0.12, 0.9), Art.c("cream"))
	for z: float in [-2.1, -1.1]:
		for i: int in 6:
			k.box(n + Vector3(1.2 + i * 0.28, 0.75, z), Vector3(0.05, 0.6, 0.05), Art.c("wood_light"))
		k.box(n + Vector3(1.9, 1.06, z), Vector3(1.5, 0.06, 0.08), Art.c("wood_light"))


func _chamber(k: MeshKit) -> void:
	## A dark mirror of a floor with matte tiles round it, brass runners and a low brick kerb.
	var c: Vector3 = region.pt("GB_ARENA") + Vector3.UP * 0.05
	for q: Array in [[0.0, 5.2, "glass_deep"], [5.2, 9.8, "tile_dark"], [9.8, 13.8, "tile_cool"], [13.8, 16.8, "kiln_rock"]]:
		for i: int in 36:
			var a: Vector3 = Vector3(cos(TAU * i / 36.0), 0, -sin(TAU * i / 36.0))
			var b: Vector3 = Vector3(cos(TAU * (i + 1) / 36.0), 0, -sin(TAU * (i + 1) / 36.0))
			var tone: Color = Art.mat(q[2], Art.PAVING) if q[0] > 0.0 else Art.c(q[2])
			k.quad(c + a * float(q[1]), c + b * float(q[1]), c + b * float(q[0]), c + a * float(q[0]), tone.lightened(0.04 * (i % 2)))
		if q[0] > 0.0:
			for i: int in 30:
				k.at(c - Vector3.UP * 0.02, TAU * i / 30.0)
				k.box(Vector3(q[0], 0, 0), Vector3(0.24, 0.09, TAU * float(q[0]) / 30.0 * 0.96), Art.mat("brass_dark", Art.BRASS))
				k.pop()
	# Pipes run round the piers and drop to the four cooling nozzles.
	for i: int in 28:
		var a: float = TAU * i / 28.0
		var b: float = TAU * (i + 1) / 28.0
		if absf(angle_difference(a + 0.1, deg_to_rad(176))) < 0.62:
			continue
		for y: float in [5.4, 6.1]:
			k.cyl(c + Vector3(cos(a) * 16.9, y, -sin(a) * 16.9), c + Vector3(cos(b) * 16.9, y, -sin(b) * 16.9), 0.14, 0.14, Art.c("glass_blue") if y < 6.0 else Art.mat("brass_dark", Art.BRASS), 6)


func _lookout(k: MeshKit, cloth: MeshKit) -> void:
	## A bench, a pennant and a brass glass that points at the ribbon.
	var at: Vector3 = region.pt("LOOKOUT")
	k.box(at + Vector3(-1.8, 0.45, 1.4), Vector3(2.2, 0.12, 0.6), Art.c("wood_light"))
	for x: float in [-2.6, -1.0]:
		k.box(at + Vector3(x, 0.2, 1.4), Vector3(0.14, 0.44, 0.5), Art.c("wood_dark"))
	var hub: Vector3 = at + Vector3(2.4, 1.5, -1.6)
	for i: int in 3:
		var a: float = TAU * i / 3.0
		k.cyl(hub, hub + Vector3(cos(a) * 0.7, -1.5, sin(a) * 0.7), 0.05, 0.04, Art.c("wood_dark"), 5)
	var aim: Vector3 = (region.site("STACK") + Vector3.UP * 60.0 - hub).normalized()
	k.cyl(hub - aim * 0.7, hub + aim * 1.0, 0.09, 0.15, Art.mat("brass", Art.BRASS), 10)
	var pole: Vector3 = at + Vector3(-3.2, 0, -2.4)
	k.cyl(pole, pole + Vector3.UP * 5.4, 0.09, 0.05, Art.c("wood"), 6)
	cloth.flag(pole + Vector3.UP * 5.3, pole + Vector3.UP * 4.3, pole + Vector3(2.6, 4.7, 0.5), Color(Art.c("glass_blue"), 0.0), Color(Art.c("glass_light"), 1.0))
