class_name PersonProps
extends RefCounted
## What people carry. A thing in the hand is built around the palm and follows the hand bone.

var body: PersonBody
var kit: SkinKit


func _init(b: PersonBody) -> void:
	body = b
	kit = b.kit


func _palm(s: int) -> Transform3D:
	## x along the fingers, y out past the thumb.
	var f: Vector3 = body.part.f[s]
	var inward: Vector3 = Vector3(-cos(HumanRig.ARM_SLOPE) * HumanParts.side(s), -sin(HumanRig.ARM_SLOPE), 0)
	var thumb: Vector3 = Vector3(0, 0, -1)
	return Transform3D(Basis(f, thumb, f.cross(thumb)), body.rig.rest[HumanRig.HAND_L if s == 0 else HumanRig.HAND_R] + f * 0.078 + inward * 0.032)


func add(id: String) -> void:
	var wood: Color = Art.c("wood")
	var pale: Color = Art.c("wood_light")
	var brass: Color = Art.c("brass")
	match id:
		"oar":
			# Teo's folding oar, strapped across his back.
			kit.bone = HumanRig.CHEST
			var a: Vector3 = Vector3(0.30, 0.78, 0.150)
			var b: Vector3 = Vector3(-0.24, 1.52, 0.150)
			kit.tube(PackedVector3Array([a, a.lerp(b, 0.62), b]), [0.016], 7, [pale])
			var d: Vector3 = (b - a).normalized()
			var side: Vector3 = Vector3(d.y, -d.x, 0)
			kit.slab(a.lerp(b, 0.24) + side * 0.040, Basis(side, d, Vector3.BACK), Vector3(0.115, 0.40, 0.020), wood.lightened(0.1), 0.35)
			kit.gloss = 0.8
			kit.slab(a.lerp(b, 0.52), Basis(side, d, Vector3.BACK), Vector3(0.050, 0.060, 0.044), brass, 0.3)
			kit.gloss = 0.0
		"ledger":
			kit.bone = HumanRig.HAND_L
			kit.xf = _palm(0)
			kit.slab(Vector3(-0.02, 0.03, 0.022), Basis.IDENTITY, Vector3(0.235, 0.170, 0.034), Art.c("teal"), 0.2)
			kit.slab(Vector3(-0.016, 0.028, 0.022), Basis.IDENTITY, Vector3(0.236, 0.158, 0.024), Art.c("paper"), 0.1)
		"fish":
			kit.bone = HumanRig.HAND_L
			kit.xf = _palm(0)
			kit.gloss = 0.7
			kit.tube(PackedVector3Array([Vector3(0.0, 0.03, 0), Vector3(0.0, -0.02, 0), Vector3(0.0, -0.09, 0), Vector3(0.0, -0.17, 0.004), Vector3(0.0, -0.235, 0.010)]), [0.014, 0.030, 0.038, 0.026, 0.008], 8, [Art.c("steel"), Art.c("slate"), Art.c("slate"), Art.c("steel"), Art.c("steel")], true, true, 0.55, Vector3(1, 0, 0))
			kit.tube(PackedVector3Array([Vector3(0, -0.225, 0.010), Vector3(0, -0.255, 0.012), Vector3(0, -0.285, 0.014)]), [0.008, 0.026, 0.034], 6, [Art.c("steel")], true, true, 0.15, Vector3(1, 0, 0))
			kit.gloss = 0.0
		"punch", "mallet", "baton":
			kit.bone = HumanRig.HAND_R
			kit.xf = _palm(1)
			if id == "mallet":
				kit.tube(PackedVector3Array([Vector3(0, -0.08, 0), Vector3(0, 0.22, 0)]), [0.013], 6, [pale])
				kit.slab(Vector3(0, 0.235, 0), Basis.IDENTITY, Vector3(0.135, 0.075, 0.075), wood, 0.25)
			elif id == "baton":
				kit.tube(PackedVector3Array([Vector3(0, -0.06, 0), Vector3(0, -0.02, 0), Vector3(0, 0.30, 0)]), [0.014, 0.007, 0.004], 6, [Art.c("leather"), Art.c("cream")])
			else:
				kit.gloss = 0.8
				kit.slab(Vector3(0.012, 0.03, 0), Basis.IDENTITY, Vector3(0.024, 0.130, 0.022), brass, 0.3)
				kit.slab(Vector3(-0.020, 0.03, 0), Basis.from_euler(Vector3(0, 0, 0.18)), Vector3(0.016, 0.130, 0.022), brass, 0.3)
				kit.gloss = 0.0
		"lantern":
			kit.bone = HumanRig.HAND_L
			kit.xf = _palm(0) * Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2.0 - 0.1)), Vector3.ZERO)
			kit.gloss = 0.7
			kit.lathe(Vector3(0, -0.27, 0), Basis.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.056, 0.0), Vector2(0.058, 0.020), Vector2(0.044, 0.026)]), 10, [brass])
			kit.lathe(Vector3(0, -0.27, 0), Basis.IDENTITY, PackedVector2Array([Vector2(0.050, 0.140), Vector2(0.056, 0.146), Vector2(0.030, 0.185), Vector2(0.010, 0.195), Vector2(0.0, 0.196)]), 10, [brass])
			kit.gloss = 0.0
			kit.glow = 1.0
			kit.lathe(Vector3(0, -0.27, 0), Basis.IDENTITY, PackedVector2Array([Vector2(0.036, 0.024), Vector2(0.046, 0.070), Vector2(0.044, 0.142)]), 10, [Art.c("glow")])
			kit.glow = 0.0
			kit.tube(PackedVector3Array([Vector3(0, -0.08, 0), Vector3(0, -0.02, 0), Vector3(0, 0.0, 0)]), [0.004], 5, [brass])
		"flag":
			kit.bone = HumanRig.HAND_R
			kit.xf = _palm(1)
			kit.tube(PackedVector3Array([Vector3(0, -0.10, 0), Vector3(0, 0.42, 0)]), [0.009], 6, [pale])
			for s: float in [-1.0, 1.0]:
				var p: Array = [Vector3(0, 0.22, 0), Vector3(0.19, 0.22, 0.02), Vector3(0.19, 0.41, 0.02), Vector3(0, 0.41, 0)]
				if s < 0.0:
					p.reverse()
				kit.fan(PackedVector3Array(p), Art.c("lilac"), Art.c("lilac").darkened(0.08))
		"can":
			kit.bone = HumanRig.HAND_R
			kit.xf = _palm(1) * Transform3D(Basis.from_euler(Vector3(0, 0, -PI / 2.0 - 0.1)), Vector3.ZERO)
			var tin: Color = Art.c("steel")
			kit.gloss = 0.4
			kit.lathe(Vector3(0, -0.24, 0), Basis.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.066, 0.0), Vector2(0.060, 0.13), Vector2(0.054, 0.132), Vector2(0.0, 0.110)]), 12, [tin, tin, tin.lightened(0.1), tin, Art.c("slate_dark")])
			kit.tube(PackedVector3Array([Vector3(0, -0.20, 0.05), Vector3(0, -0.15, 0.13), Vector3(0, -0.08, 0.19)]), [0.013, 0.010, 0.014], 6, [tin])
			kit.tube(PackedVector3Array([Vector3(0, -0.12, 0.05), Vector3(0, -0.02, 0.03), Vector3(0, -0.02, -0.03), Vector3(0, -0.12, -0.05)]), [0.006], 5, [tin])
			kit.gloss = 0.0
		"basket":
			kit.bone = HumanRig.SIDE
			_basket(Vector3(-0.235, 0.86, 0.03), true)
		"tray":
			kit.bone = HumanRig.HAND_L
			kit.xf = _palm(0) * Transform3D(Basis.from_euler(Vector3(0, 0, -PI / 2.0)), Vector3(0.0, 0.02, -0.03))
			kit.slab(Vector3(0, 0.0, 0), Basis.IDENTITY, Vector3(0.26, 0.018, 0.34), pale, 0.3)
			for i: int in 5:
				kit.ball(Vector3(-0.06 + 0.12 * (i % 2), 0.030, -0.11 + 0.055 * i), Vector3(0.040, 0.028, 0.034), Art.c("sand").darkened(0.12), 7, 4)
		"sack":
			kit.bone = HumanRig.CHEST
			var c: Color = Art.c("linen").darkened(0.08)
			kit.tube(PackedVector3Array([Vector3(0.10, 1.00, 0.20), Vector3(0.07, 1.09, 0.21), Vector3(0.04, 1.22, 0.19), Vector3(0.05, 1.33, 0.12), Vector3(0.07, 1.36, 0.06)]), [0.095, 0.130, 0.115, 0.055, 0.030], 9, [c.darkened(0.15), c, c, c, c.darkened(0.2)])
	kit.xf = Transform3D.IDENTITY
	kit.gloss = 0.0


func _basket(at: Vector3, full: bool) -> void:
	var c: Color = Art.c("wood_light")
	kit.lathe(at, Basis.IDENTITY, PackedVector2Array([Vector2(0.0, -0.075), Vector2(0.070, -0.075), Vector2(0.084, -0.045), Vector2(0.080, -0.020), Vector2(0.094, 0.005), Vector2(0.090, 0.030), Vector2(0.102, 0.050), Vector2(0.094, 0.054), Vector2(0.0, 0.020)]), 12, [c.darkened(0.3), c.darkened(0.15), c, c.darkened(0.15), c, c.darkened(0.15), c.lightened(0.1), c, c.darkened(0.5)])
	kit.tube(PackedVector3Array([at + Vector3(0, 0.045, -0.095), at + Vector3(0.02, 0.120, -0.055), at + Vector3(0.03, 0.140, 0.0), at + Vector3(0.02, 0.120, 0.055), at + Vector3(0, 0.045, 0.095)]), [0.009], 5, [c.darkened(0.1)])
	if full:
		for i: int in 5:
			kit.ball(at + Vector3(cos(i * 1.26) * 0.048, 0.050, sin(i * 1.26) * 0.048), Vector3.ONE * 0.032, [Art.c("leaf_light"), Art.c("plum"), Art.c("moss")][i % 3], 7, 4)


func fish_badge() -> void:
	## The fish sewn on the daughter's coat.
	var c: Color = Art.c("cream")
	kit.weigh = body.part.weigh_torso
	var at: Vector3 = HumanParts.around(HumanParts.station_at(body.torso, 1.10), deg_to_rad(125.0), 0.008)
	var out: Vector3 = Vector3(-0.55, 0, -0.83)
	var side: Vector3 = Vector3.UP.cross(out).normalized()
	kit.tube(PackedVector3Array([at - side * 0.036, at - side * 0.012, at + side * 0.014, at + side * 0.034]), [0.004, 0.017, 0.012, 0.004], 6, [c], true, true, 0.3, Vector3.UP)
	kit.tube(PackedVector3Array([at + side * 0.030, at + side * 0.048]), [0.004, 0.016], 5, [c], true, true, 0.25, Vector3.UP)
	kit.weigh = Callable()
