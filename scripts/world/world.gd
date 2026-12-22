extends Node3D
## One play session: the regions, Iri, the skiff and the questions other systems ask about them.

var player: Player
var skiff: Skiff
var boss: Node3D = null
var regions: Dictionary = {}
var sky: SeaSky
var fights: EncounterDirector
var story: StoryDirector
var tuck: Node3D
var pin: Variant = null
var photo_mode: bool = false
var region_now: String = "H"
var _autosave: float = 0.0
var _pursuit: float = 99.0
var _music_region: String = ""
var _last_safe: Dictionary = {}


func _ready() -> void:
	App.world = self
	Travel.world = self
	sky = SeaSky.new()
	add_child(sky)
	_add_region("H", RegionQuay.new(), "a")
	_add_region("A", RegionRainroot.new(), "b")
	add_child(Landmarks.new())
	player = Player.new()
	player.world = self
	add_child(player)
	skiff = Skiff.new()
	skiff.world = self
	add_child(skiff)
	fights = EncounterDirector.new()
	fights.world = self
	add_child(fights)
	tuck = Tuck.new()
	add_child(tuck)
	story = StoryDirector.new()
	story.world = self
	add_child(story)
	for r: Region in regions.values():
		r.restore_bridges()
	_place_from_save()
	Events.player_downed.connect(fights.on_player_down)


func _add_region(id: String, r: Region, slot: String) -> void:
	regions[id] = r
	r.id = id
	add_child(r)
	r.build()
	r.loaded = true
	sky.add_shore(slot, r.terrain)
	Events.region_ready.emit.call_deferred(id)


func _place_from_save() -> void:
	var t: Dictionary = SaveStore.state["safe_transform"]
	var at: Vector3 = Vector3(t["pos"][0], t["pos"][1], t["pos"][2])
	region_now = region_at(at)
	player.place(at, t["yaw"])
	_last_safe = {"pos": at, "yaw": float(t["yaw"])}
	recall_skiff_to_dock(region_now)
	# The physics server needs a frame before ground queries work.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree() and dry_spot(at) == null and player.state != Player.State.SKIFF:
		var post: String = Travel.fallback_post(region_now)
		player.place(Travel.landing_spot(post) + Vector3.UP * 0.1, Geo.yaw_to(Travel.pad(post), Travel.facing_point(post)))


func _physics_process(delta: float) -> void:
	SaveStore.state["playtime_s"] = float(SaveStore.state["playtime_s"]) + delta
	Dialogue.held = in_combat() or player.state in [Player.State.DOWN, Player.State.STRIKE, Player.State.HURT, Player.State.DODGE]
	_pursuit = 0.0 if fights.is_hunted() else _pursuit + delta
	region_now = region_at(player.global_position)
	_music()
	if photo_mode and Input.is_action_just_pressed("step"):
		photo_mode = false
	if player.is_settled() and not in_combat():
		_last_safe = {"pos": player.global_position, "yaw": player.yaw}
		_autosave += delta
		if _autosave >= float(Data.tune("save", "autosave_s")):
			safe_autosave()
	if player.global_position.y < -14.0:
		player.place(_last_safe["pos"] + Vector3.UP * 0.2, _last_safe["yaw"])


func _music() -> void:
	var fight: bool = in_combat()
	Audio.set_layer("danger_layer", 0.8 if fight else 0.0)
	Audio.set_layer("travel_layer", 0.5 if player.skiff != null or player.mover.sprinting else 0.0)
	if _music_region != region_now:
		_music_region = region_now
		Audio.set_layer("quay_loop", 0.7 if region_now == "H" else 0.0)
		Audio.set_layer("rainroot_loop", 0.7 if region_now == "A" else 0.0)
		Audio.set_layer("sea_loop", 0.6)


# Ground and regions

func region_at(at: Vector3) -> String:
	return "H" if Geo.flat_distance(at, Vector3.ZERO) < Geo.flat_distance(at, Data.origin("rainroot")) else "A"


func ground_height(at: Vector3) -> float:
	var h: float = -8.0
	for r: Region in regions.values():
		h = maxf(h, r.terrain.height_at(at))
	return h


func dry_spot(at: Vector3) -> Variant:
	## A standable point near `at`, or null.
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(at.x, at.y + 3.0, at.z), Vector3(at.x, at.y - 3.0, at.z), 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit["position"].y < 0.12 or hit["normal"].y < 0.8:
		return null
	return hit["position"]


func is_pad_safe(at: Vector3) -> bool:
	## Standing on top of something in the way does not count.
	if dry_spot(at) == null or absf(dry_spot(at).y - at.y) > 0.8:
		return false
	var s: SphereShape3D = SphereShape3D.new()
	s.radius = 0.35
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.collision_mask = 1
	q.transform.origin = dry_spot(at) + Vector3.UP * 0.9
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func map_outlines() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for r: Region in regions.values():
		out.append(r.terrain.outline())
	return out


func bridge_line_at(at: Vector3) -> Variant:
	for b: Node in get_children():
		if b is ThreadBridge and b.holds(at):
			return [b.points[0], b.points[-1]]
	return null


# The skiff

func berths() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Region in regions.values():
		out.append(r.berth())
	return out


func recall_skiff_to_dock(region: String) -> void:
	var b: Dictionary = regions[region].berth()
	skiff.moor(b["pos"], b["yaw"])


func can_call_skiff() -> bool:
	if not QuestBook.has_grant("skiff") or in_combat() or Geo.flat_distance(skiff.global_position, player.global_position) < 22.0:
		return false
	return _call_point() != null


func _call_point() -> Variant:
	var at: Vector3 = player.global_position
	if at.y > 3.0:
		return null
	for r: float in [5.0, 8.0, 11.0]:
		for i: int in 16:
			var p: Vector3 = at + Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * r
			if ground_height(p) < -1.0 and _open_water(p):
				return p
	return null


func _open_water(at: Vector3) -> bool:
	var s: SphereShape3D = SphereShape3D.new()
	s.radius = 1.7
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.collision_mask = 1
	q.transform.origin = Vector3(at.x, 1.3, at.z)
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func call_skiff() -> void:
	var p: Variant = _call_point()
	if p != null:
		skiff.moor(p, Geo.yaw_to(player.global_position, p))
		Audio.play("motif_1", p)


func fog_return(at: Vector3) -> Vector3:
	## Zero inside the open water of Release 1, otherwise the direction back.
	var a: Vector3 = Vector3.ZERO
	var b: Vector3 = Geo.flat(Data.origin("rainroot"))
	var t: float = clampf((at - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	var near: Vector3 = a.lerp(b, t)
	var limit: float = lerpf(270.0, 400.0, t)
	if Geo.flat_distance(at, near) < limit:
		return Vector3.ZERO
	story.at_fog()
	return Geo.flat(near - at).normalized()


func on_landed() -> void:
	story.on_landed(region_at(player.global_position))


# Fights

func in_combat() -> bool:
	return fights.is_fighting()


func active_encounter() -> String:
	return fights.current_id()


func retry_encounter() -> void:
	fights.retry()


func leave_encounter() -> void:
	fights.leave()


# Travel

func travel_block() -> String:
	if Dialogue.current != "" and not Dialogue.is_bark(Dialogue.current):
		return "travel_talk"
	if boss != null:
		return "travel_boss"
	if _pursuit < float(Data.tune("post", "safe_after_combat_s")):
		return "travel_pursuit"
	if player.state in [Player.State.TALK, Player.State.THREAD, Player.State.DRINK]:
		return "travel_talk"
	if not player.is_settled():
		return "travel_ground"
	return ""


func can_stamp(_id: String) -> bool:
	return not in_combat() and story.allows_stamp()


func snapshot_player() -> Dictionary:
	return {"pos": player.global_position, "yaw": player.yaw, "health": player.combat.health, "flasks": player.combat.flasks}


func restore_player(s: Dictionary) -> void:
	player.place(s["pos"], s["yaw"])
	player.combat.health = s["health"]
	player.combat.flasks = s["flasks"]


func ensure_region(id: String) -> bool:
	await get_tree().physics_frame
	return regions.has(id) and regions[id].loaded


func arrive(at: Vector3, face_yaw: float, region: String) -> void:
	player.thread.retract_empty()
	player.thread.drop_link()
	player.place(dry_spot(at) + Vector3.UP * 0.03 if dry_spot(at) != null else at, face_yaw)
	player.combat.refill()
	player.combat.forgive(float(Data.tune("post", "arrival_protection_s")))
	region_now = region
	_remember(player.global_position, face_yaw)


func _remember(at: Vector3, face_yaw: float) -> void:
	_last_safe = {"pos": at, "yaw": face_yaw}
	SaveStore.state["safe_transform"] = {"pos": [at.x, at.y, at.z], "yaw": face_yaw}
	SaveStore.state["region"] = region_at(at)


func safe_autosave() -> void:
	## Saves progress with the last safe place, never a place in mid-air or in a fight.
	_autosave = 0.0
	if not _last_safe.is_empty() and not Travel.moving:
		_remember(_last_safe["pos"], _last_safe["yaw"])
	SaveStore.commit("autosave")


func is_radio_time() -> bool:
	if not player.is_settled() or in_combat():
		return false
	return QuestBook.is_done("Q_A3") or region_now != "A"


# What the HUD asks

func camera_yaw() -> float:
	return player.camera.yaw


func tracked_point() -> Variant:
	return pin if pin is Vector3 else story.goal_point()


func objective_text() -> String:
	return story.goal_text()


func set_pin(at: Variant) -> void:
	pin = at


func enter_photo_mode() -> void:
	photo_mode = true
	Events.toast.emit(Data.text("photo_help"))
