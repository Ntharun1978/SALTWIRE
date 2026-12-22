class_name Region
extends Node3D
## Base for an island: terrain, solid blocks, rings, posts and safe pads.

var id: String = ""
var area: String = ""
var terrain: Terrain
var solids: Solids
var rings: Dictionary = {}
var loaded: bool = false


func build() -> void:
	terrain = Terrain.new()
	add_child(terrain)
	terrain.setup(area)
	solids = Solids.new()
	add_child(solids)
	_layout()
	_place_rings()
	for p: String in Travel.posts():
		if Travel.posts()[p]["area"] == area:
			var post: StampPost = StampPost.make(p)
			add_child(post)
	_dress()
	solids.finish()


func _layout() -> void:
	pass


func _dress() -> void:
	pass


func pt(point_id: String) -> Vector3:
	return Data.point(area, point_id)


func enu(east: float, north: float, up: float) -> Vector3:
	return Data.origin(area) + Geo.to_world(east, north, up)


func on_ground(east: float, north: float, lift: float = 0.0) -> Vector3:
	var p: Vector3 = enu(east, north, 0)
	return Vector3(p.x, terrain.height_at(p) + lift, p.z)


func ring_spec() -> Dictionary:
	## Ring id to [kind, etching, bridge id].
	return {}


func _place_rings() -> void:
	var spec: Dictionary = ring_spec()
	for pair: Array in Data.file("layout_r1")["thread_pairs"]:
		if pair[0] != area:
			continue
		for i: int in 2:
			var me: String = pair[1 + i]
			var other: String = pair[2 - i]
			var s: Array = spec.get(me, ["bridge", "ring", ""])
			var r: ThreadRing = ThreadRing.make(me, s[0], [other], s[1])
			r.bridge_id = s[2]
			r.is_source = s[0] == "signal" and i == 0
			r.needs_rootline = pair[3] == "rootline"
			add_child(r)
			r.global_position = pt(me)
			rings[me] = r


func restore_bridges() -> void:
	for r: ThreadRing in rings.values():
		if r.bridge_id != "" and QuestBook.has_bridge(r.bridge_id) and r.ring_id < r.partners[0]:
			var b: ThreadBridge = ThreadBridge.new()
			b.permanent = true
			App.world.add_child(b)
			b.setup(r, rings[r.partners[0]], true)
