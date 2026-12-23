class_name RegionKiln
extends Region
## Kiln Sound: salt flats, a workshop on a basalt shelf, the bowl rooms, the annealing chamber and the great glass ribbon.
## Buildings are in kiln_works.gd, dressing in kiln_dressing.gd and everything made of glass in kiln_glass.gd.

const RIVER: Array[Vector2] = [Vector2(38, 114), Vector2(22, 118), Vector2(4, 122), Vector2(-16, 114), Vector2(-28, 98), Vector2(-34, 80), Vector2(-38, 62), Vector2(-52, 36),
	Vector2(-70, 8), Vector2(-80, -20), Vector2(-84, -48), Vector2(-86, -76), Vector2(-86, -96)]

var works: KilnWorks
var glass: KilnGlass
var cart: KilnCart
var twins: CinderTwins
var mother: Glassmother
var commons: KilnCommons
var restored: bool = false
var _gates: Dictionary = {}
var _ground: ShaderMaterial


func _init() -> void:
	area = "kiln"


func ring_spec() -> Dictionary:
	return {
		"PRACTICE_VENT": ["signal", "drum", ""], "PRACTICE_PANE": ["signal", "drum", ""],
		"SHADE_RING_1": ["rope", "leaf", ""], "SHADE_RING_2": ["rope", "leaf", ""],
		"SHADE_RING_3": ["rope", "leaf", ""], "SHADE_RING_4": ["rope", "leaf", ""],
		"VENT_RING": ["signal", "bell", ""], "WINDOW_RING": ["signal", "bell", ""],
	}


func site(id: String) -> Vector3:
	return Terrain.site(id, area)


func berth() -> Dictionary:
	return {"pos": enu(-150.5, -182.5, 0), "yaw": deg_to_rad(-40), "step": enu(-146.5, -177.8, 1.0)}


func _layout() -> void:
	_paint_ground()
	glass = KilnGlass.new()
	glass.region = self
	keep_far(glass)
	works = KilnWorks.new(self)
	works.build()
	var done: Callable = QuestBook.is_done
	_gate("back_door", site("BACK_DOOR"), PI / 2.0, Vector3(0.2, 2.6, 2.2), done.call("Q_B1") or int(QuestBook.puzzle("b1_step", 0)) >= 2)
	_gate("cart", site("CART_GATE"), -0.85, Vector3(0.4, 3.4, 7.6), QuestBook.puzzle("cart_left", false))
	_gate("upper", site("UPPER_GATE"), 1.0, Vector3(0.4, 3.6, 7.6), done.call("Q_B2"))
	_gate("ramp", site("RAMP_GATE"), 0.0, Vector3(0.5, 3.6, 7.6), done.call("B_GB"))
	_gate("weir", site("WEIR"), 1.35, Vector3(0.5, 3.6, 9.4), done.call("B_GB"))
	_gate("gallery", on_ground(-103.6, -167.6), 0.05, Vector3(0.4, 3.4, 4.6), QuestBook.puzzle("gallery_open", false))
	_hot_places()
	restored = done.call("B_GB")
	set_heat(0.0 if restored else 1.0)
	_bosses()


func _hot_places() -> void:
	## Pools in the sun between the barges, the river, and the striped vents up to the kiln rim.
	for i: int in KilnWorks.POOLS.size():
		var q: Array = KilnWorks.POOLS[i]
		var g: HotGlass = HotGlass.pool(self, Vector2(9.5, q[2]), i * 1.6)
		add_child(g)
		g.global_position = on_ground(q[0].x, q[0].y)
		g.rotation.y = q[1]
	add_child(HotGlass.river(self))
	for id: String in ["HEAT_1", "HEAT_2", "HEAT_3"]:
		var u: Updraft = Updraft.make("heat")
		add_child(u)
		u.global_position = pt(id)


func _bosses() -> void:
	twins = CinderTwins.new()
	twins.region = self
	twins.setup("MB", pt("MB_ARENA"))
	twins.world = App.world
	add_child(twins)
	mother = Glassmother.new()
	mother.region = self
	mother.setup("GB", pt("GB_ARENA"))
	mother.world = App.world
	add_child(mother)


func _paint_ground() -> void:
	_ground = Art.own("kiln_ground")
	_ground.set_shader_parameter("cells", KilnGlass.cells())
	for pair: Array in [["salt", "kiln_shore"], ["ash", "kiln_ground"], ["ash_dark", "kiln_ground_deep"], ["rock", "kiln_rock"], ["rock_dark", "kiln_rock_dark"], ["ember", "molten"]]:
		_ground.set_shader_parameter(pair[0], Art.c(pair[1]))
	Dressing.tint(_ground, Dressing.block(area))
	var yard: Vector3 = pt("MB_ARENA")
	_ground.set_shader_parameter("yard_at", Vector4(yard.x, yard.y, yard.z, 13.6))
	_ground.set_shader_parameter("hot_at", site("STACK"))
	_ground.set_shader_parameter("flats_at", enu(-78, -108, 0.99))
	for n: Node in terrain.get_children():
		if n is MeshInstance3D:
			n.material_override = _ground


func _dress() -> void:
	KilnDressing.build(self)
	commons = KilnCommons.new()
	commons.region = self
	add_child(commons)
	commons.show_open(restored)
	_draw_near.call_deferred()
	_hide_stand_in.call_deferred()


func _draw_near() -> void:
	## Small moving things are not drawn from the other end of the island.
	for pair: Array in [[twins, 90.0], [twins.image, 90.0], [mother, 90.0], [mother.ground, 90.0]]:
		for n: Node in (pair[0] as Node).find_children("*", "GeometryInstance3D", true, false):
			(n as GeometryInstance3D).visibility_range_end = pair[1]


func _hide_stand_in() -> void:
	## The horizon shape of this island is added after the regions.
	for n: Node in App.world.get_children():
		if n is Landmarks:
			n.hide_one("B")


# Gates

func _gate(id: String, at: Vector3, yaw: float, size: Vector3, open: bool) -> void:
	var g: StaticBody3D = StaticBody3D.new()
	g.collision_layer = 1
	var s: CollisionShape3D = CollisionShape3D.new()
	var b: BoxShape3D = BoxShape3D.new()
	b.size = size + Vector3(0.4, 1.0, 0)
	s.shape = b
	s.position.y = size.y / 2.0
	g.add_child(s)
	g.add_child(KilnParts.gate(size, id == "back_door"))
	add_child(g)
	g.global_position = at
	g.rotation.y = yaw
	g.set_meta("shut", at.y)
	_gates[id] = g
	if open:
		g.global_position.y = at.y - size.y - 1.6


func is_gate_open(id: String) -> bool:
	return _gates[id].global_position.y < float(_gates[id].get_meta("shut")) - 1.0


func open_gate(id: String) -> void:
	if is_gate_open(id):
		return
	var g: StaticBody3D = _gates[id]
	Audio.play("kiln_gate", g.global_position)
	var t: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(g, "global_position:y", float(g.get_meta("shut")) - 5.4, 1.8).set_trans(Tween.TRANS_SINE)


func set_restored(on: bool) -> void:
	## With the guardian free, the river of glass sets, and becomes the road back down to the dock.
	if on == restored:
		return
	restored = on
	commons.show_open(on)
	open_gate("ramp")
	open_gate("weir")
	create_tween().tween_method(set_heat, 1.0, 0.0, 5.0).set_trans(Tween.TRANS_SINE)


func set_heat(v: float) -> void:
	glass.set_heat(v)
	_ground.set_shader_parameter("heat", v)


func is_hot() -> bool:
	return not restored
