class_name RegionRainroot
extends Region
## Rainroot: the landing, two routes to the drum sluice, Hem's arches, the orchard, the cistern and the crown.

var gate: StaticBody3D
var gate_open: float = 0.0
var restored: bool = false
var hem: Hem
var clerk: RootClerk
var wheel: Node3D
var _arch: StaticBody3D


func _init() -> void:
	area = "rainroot"


func ring_spec() -> Dictionary:
	return {
		"PLANTER_RING_1": ["rope", "leaf", ""], "PLANTER_RING_2": ["rope", "leaf", ""],
		"SLUICE_RING": ["signal", "drum", ""], "DRUM_RING": ["signal", "drum", ""],
		"SHORTCUT_RING_TOP": ["bridge", "ring", "BR_A_SHORTCUT"], "SHORTCUT_RING_LOW": ["bridge", "ring", "BR_A_SHORTCUT"],
		"CROWN_RING_1": ["bridge", "leaf", "BR_A_CROWN"], "CROWN_RING_2": ["bridge", "leaf", "BR_A_CROWN"],
	}


func site(id: String) -> Vector3:
	return Terrain.site(id)


func berth() -> Dictionary:
	return {"pos": enu(203.5, -137.5, 0), "yaw": deg_to_rad(45), "step": enu(199.0, -133.6, 1.0)}


func _layout() -> void:
	var wood: Color = Art.c("wood_light")
	# The pier runs south-east from the landing.
	solids.plank(enu(188.5, -124.0, 1.9), enu(192, -127, 1.02), 4.0, wood)
	solids.plank(enu(192, -127, 1.0), enu(200.5, -135, 1.0), 4.0, wood, 0.5)
	# Canopy route: a ladder, three platforms and rope walks down to the sluice.
	add_child(Ladder.make(site("LADDER_CANOPY"), 9.0, Geo.to_world(1, 0)))
	var a: Vector3 = site("CANOPY_A")
	var b: Vector3 = site("CANOPY_B")
	var c: Vector3 = site("CANOPY_C")
	var d: Vector3 = site("CANOPY_D")
	for p: Vector3 in [a, b, c]:
		solids.block(p - Vector3.UP * 0.2, Vector3(4.6, 0.4, 4.6), Art.c("wood"), 0.62, true, wood)
	solids.plank(a, b, 1.5, wood)
	solids.plank(b, c, 1.5, wood)
	solids.plank(c, d, 1.5, wood)
	# The drum gate closes the ramp up to the arches.
	gate = StaticBody3D.new()
	gate.collision_layer = 1
	var s: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.6, 5.0, 8.0)
	s.shape = box
	s.position.y = 2.0
	gate.add_child(s)
	var k: MeshKit = MeshKit.new()
	PropKit.gate(k)
	gate.add_child(k.node())
	add_child(gate)
	gate.global_position = site("GATE")
	gate.rotation.y = 0.12
	if QuestBook.is_done("Q_A1"):
		gate_open = 1.0
		gate.global_position.y -= 6.0
	# The aqueduct from the arches to the orchard, and a ladder back up for anyone who falls.
	solids.plank(site("AQUEDUCT_START"), site("AQUEDUCT_END"), 3.2, Art.c("stone"), 1.0)
	add_child(Ladder.make(on_ground(8.6, 16.6), 14.0 - on_ground(8.6, 16.6).y, Geo.to_world(0.65, -0.76), func() -> bool: return QuestBook.puzzle("orchard_seen", false)))
	# The crown: a landing on a branch and a root path up to the nest.
	var ring: Vector3 = pt("CROWN_RING_2")
	var nest: Vector3 = pt("DISC_CROWN_NEST")
	solids.block(ring - Vector3.UP * 0.25, Vector3(6.5, 0.5, 6.5), Art.c("bark"), 0.6, true, Art.c("bark_light"))
	solids.plank(ring + (nest - ring).normalized() * 2.0, nest, 2.4, Art.c("bark_light"), 0.6)
	solids.block(nest - Vector3.UP * 0.25, Vector3(7, 0.5, 7), Art.c("bark"), 0.6, true, Art.c("bark_light"))


	_build_arena()


func _build_arena() -> void:
	## Three arches stand around the pool. The middle one falls at the halfway mark.
	var centre: Vector3 = pt("MA_ARENA")
	for i: int in 3:
		var a: float = deg_to_rad([150.0, 205.0, 268.0][i])
		var at: Vector3 = centre + Vector3(cos(a), 0, -sin(a)) * 15.0
		var arch: StaticBody3D = StaticBody3D.new()
		arch.collision_layer = 1
		var k: MeshKit = MeshKit.new(20 + i)
		ArchKit.arch(k, 7.0, 7.5, 1.6)
		arch.add_child(k.node())
		for x: float in [-3.5, 3.5]:
			var s: CollisionShape3D = CollisionShape3D.new()
			var b: BoxShape3D = BoxShape3D.new()
			b.size = Vector3(1.6, 7.0, 1.6)
			s.shape = b
			s.position = Vector3(x, 3.5, 0)
			arch.add_child(s)
		add_child(arch)
		arch.global_position = Vector3(at.x, 7.8, at.z)
		arch.rotation.y = a - PI / 2.0
		if i == 1:
			_arch = arch
	var w: ThreadRing = ThreadRing.make("WHEEL_RING", "signal", [], "wheel")
	add_child(w)
	w.global_position = pt("WHEEL_RING")
	rings["WHEEL_RING"] = w
	wheel = Node3D.new()
	var kw: MeshKit = MeshKit.new()
	kw.ring(Vector3.ZERO, Vector3.BACK, 1.3, 0.1, Art.c("brass"), 22, 6)
	for i: int in 6:
		kw.push(Transform3D(Basis(Vector3.BACK, TAU * i / 6.0), Vector3.ZERO))
		kw.cyl(Vector3.ZERO, Vector3(0, 1.3, 0), 0.05, 0.05, Art.c("brass_dark"), 5)
		kw.pop()
	wheel.add_child(kw.node())
	add_child(wheel)
	wheel.global_position = pt("WHEEL_RING") + Vector3(-1.4, 1.6, -0.9)
	hem = Hem.new()
	hem.region = self
	hem.wheel = w
	hem.setup("MA", pt("MA_ARENA"))
	hem.world = App.world
	add_child(hem)
	clerk = RootClerk.new()
	clerk.region = self
	clerk.setup("GA", pt("GA_ARENA"))
	clerk.world = App.world
	add_child(clerk)


func drop_arch() -> void:
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(_arch, "rotation:x", 1.35, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(_arch, "position:y", _arch.position.y - 1.6, 1.1).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: Events.shake.emit(0.6))


func spin_wheel() -> void:
	create_tween().tween_property(wheel, "rotation:z", wheel.rotation.z + TAU, 1.6).set_ease(Tween.EASE_OUT)


func set_restored(on: bool) -> void:
	## Rain falls downhill again once the guardian is free.
	restored = on


func open_gate() -> void:
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(gate, "global_position:y", site("GATE").y - 6.0, 1.8).set_trans(Tween.TRANS_SINE)
	gate_open = 1.0


func _dress() -> void:
	RainrootDressing.build(self)
