extends Node
## Close studio views of people. Run with tools/shots.sh people_portrait people_hands and so on.

var studio: Node


func _scene(eye: Vector3, look: Vector3, fov: float) -> void:
	if studio == null:
		studio = load("res://tests/figure_views.gd").new()
		add_child(studio)
	await studio._studio(eye, look, fov)
	# MSAA=2 asks for four samples, the only smoothing a software renderer may offer.
	if _env("MSAA", "") != "":
		get_viewport().msaa_3d = _env("MSAA", "0").to_int() as Viewport.MSAA
	# The light of the game outdoors: the same sun, tone curve and colour as in sea_sky.gd.
	var air: Dictionary = Dressing.block("sea")["air"]
	for n: Node in studio.stage.get_children():
		if n is WorldEnvironment:
			var e: Environment = (n as WorldEnvironment).environment
			e.ambient_light_color = Art.sky("ambient")
			e.ambient_light_energy = air["ambient_power"]
			e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			e.tonemap_white = 5.0
			e.tonemap_exposure = 1.0
			e.adjustment_enabled = true
			e.adjustment_contrast = 1.06
			e.adjustment_saturation = 1.14
		elif n is DirectionalLight3D:
			(n as DirectionalLight3D).light_color = Art.sky("sun")
			(n as DirectionalLight3D).light_energy = air["sun_power"]
			(n as DirectionalLight3D).directional_shadow_max_distance = _env("REACH", "12").to_float()
			(n as DirectionalLight3D).shadow_enabled = _env("SHADOW", "1") == "1"


func _loose(ids: Array, colours: Dictionary, faces: Dictionary, at: Vector3, yaw: float) -> void:
	## Shows single sculpted pieces without a skeleton.
	var kit: SkinKit = SkinKit.new()
	for id: String in ids:
		kit.part(id, colours, faces, Transform3D.IDENTITY, {}, id == "head")
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = kit.mesh(Art.shader("figure"))
	print(ids, " ", kit.triangles())
	studio.stage.add_child(m)
	m.position = at
	m.rotation.y = deg_to_rad(yaw)


func people_piece() -> void:
	## PIECES="head,hand_r" FACES="male=1,old=0.5" SKIN=skin_c LOOK="x,y,z,fov" TURN="0,40,90" SPAN=0.25
	var at: PackedFloat64Array = _env("LOOK", "0,1.475,0,15").split_floats(",")
	await _scene(Vector3(at[0], at[1], at[2] - 1.6), Vector3(at[0], at[1], at[2]), at[3])
	var faces: Dictionary = {}
	for q: String in _env("FACES", "").split(",", false):
		faces[q.get_slice("=", 0)] = q.get_slice("=", 1).to_float()
	var skin: Color = Art.c(_env("SKIN", "skin"))
	var c: Dictionary = {"skin": skin, "hand": skin, "iris": Art.c("iris"), "hair": Art.c("hair"), "brow": Art.c("hair").lerp(skin, 0.22), "lash": Art.c("hair"), "mouth": Color("#3a1414"), "teeth": Color("#d8d0c0")}
	for id: String in _env("PAINT", "").split(",", false):
		c[id.get_slice("=", 0)] = Art.c(id.get_slice("=", 1)) if not "red" in id.get_slice("=", 1) else Art.vermilion()
	var turns: PackedFloat64Array = _env("TURN", "0,-40,-90").split_floats(",")
	for i: int in turns.size():
		var pivot: Vector3 = Vector3(at[0], 0, at[2])
		var kit_at: Vector3 = Vector3(((turns.size() - 1) / 2.0 - i) * _env("SPAN", "0.25").to_float(), 1.36 if "head" in _env("PIECES", "") else 0.0, 0)
		_loose(_env("PIECES", "head").split(","), c, faces, pivot + kit_at - pivot.rotated(Vector3.UP, deg_to_rad(turns[i])), turns[i])


func _env(id: String, other: String) -> String:
	return OS.get_environment(id) if OS.has_environment(id) else other


func people_row() -> void:
	## WHO="Sela,Teo" LOOK="x,y,z,fov" SPAN=0.7 YAW="20,-20" CLIP=idle
	var at: PackedFloat64Array = _env("LOOK", "0,0.85,0,30").split_floats(",")
	await _scene(Vector3(at[0], at[1] + 0.12, at[2] - 4.4), Vector3(at[0], at[1], at[2]), at[3])
	var who: PackedStringArray = _env("WHO", "Sela,Teo,Dev,Jaya").split(",")
	var yaw: PackedFloat64Array = _env("YAW", "0").split_floats(",")
	for i: int in who.size():
		var t: int = Time.get_ticks_usec()
		var m: PersonModel = PersonModel.make(who[i])
		studio.stage.add_child(m)
		print(who[i], " ", m.get_meta("triangles"), " triangles, ", (Time.get_ticks_usec() - t) / 1000.0, " ms")
		m.position = Vector3(((who.size() - 1) / 2.0 - i) * _env("SPAN", "0.7").to_float(), 0, 0)
		m.rotation.y = deg_to_rad(yaw[i % yaw.size()])
		m.play(_env("CLIP", "idle"))
	for i: int in 40:
		await get_tree().physics_frame
	if _env("BLINK", "") != "":
		# Eyes in the middle of a blink.
		for q: Node in studio.stage.get_children():
			if q is PersonModel:
				q.set_physics_process(false)
				q.set("_blink", -0.07)
				q.call("_step", 0.0)


func people_faces() -> void:
	## SETS="male=1;male=-0.3,child=0.3" HAIRS="hair_short,hair_bun": the town head with different faces, side by side.
	var at: PackedFloat64Array = _env("LOOK", "0,1.475,0,16").split_floats(",")
	await _scene(Vector3(at[0], at[1], at[2] - 1.6), Vector3(at[0], at[1], at[2]), at[3])
	var sets: PackedStringArray = _env("SETS", ";male=1").split(";")
	var hairs: PackedStringArray = _env("HAIRS", "").split(",")
	var skins: PackedStringArray = _env("SKIN", "skin_c").split(",")
	for i: int in sets.size():
		var faces: Dictionary = {}
		for q: String in sets[i].split(",", false):
			faces[q.get_slice("=", 0)] = q.get_slice("=", 1).to_float()
		var skin: Color = Art.c(skins[i % skins.size()])
		var c: Dictionary = {"skin": skin, "iris": Art.c("wood_dark"), "hair": Art.c("hair"), "beard": Art.c("hair"), "band": Art.c("leather"), "hat": Art.c("sand"), "brow": Art.c("hair").lerp(skin, 0.22), "lash": Art.c("hair"), "mouth": Color("#3a1414"), "teeth": Color("#d8d0c0")}
		var ids: Array = ["head"]
		if hairs[i % hairs.size()] != "":
			ids.append_array(hairs[i % hairs.size()].split("+"))
		_loose(ids, c, faces, Vector3(((sets.size() - 1) / 2.0 - i) * _env("SPAN", "0.21").to_float(), 1.36, 0), _env("YAW", "-20").to_float())


func people_iri() -> void:
	## LOOK="x,y,z,fov" YAW="0,180" SPAN=0.8 HOLD=shuttle SPEED=7.5
	var at: PackedFloat64Array = _env("LOOK", "0,0.85,0,24").split_floats(",")
	await _scene(Vector3(at[0], at[1] + 0.12, at[2] - 4.4), Vector3(at[0], at[1], at[2]), at[3])
	var yaw: PackedFloat64Array = _env("YAW", "0,40,90,180").split_floats(",")
	for i: int in yaw.size():
		var t: int = Time.get_ticks_usec()
		var m: Node3D = studio._iri(Vector3(((yaw.size() - 1) / 2.0 - i) * _env("SPAN", "0.85").to_float(), 0, 0), yaw[i], _env("HOLD", "shuttle"))
		var speed: float = _env("SPEED", "0").to_float()
		if speed > 0.0:
			m.set("velocity", Vector3(0, 0, -speed).rotated(Vector3.UP, deg_to_rad(yaw[i])))
			m.get("mover").set("sprinting", speed > 6.0)
			m.call("run", 1.0 + i * 0.09)
			m.call("home")
		_turned(m.get("model"))
		print("iri ", (m.get("model") as Node).get_meta("triangles"), " triangles, ", (Time.get_ticks_usec() - t) / 1000.0, " ms")
	for i: int in 20:
		await get_tree().physics_frame


func _turned(model: Node) -> void:
	## TURN=45: the head turned that far to one side.
	if _env("TURN", "") == "":
		return
	model.set_process(false)
	model.set_physics_process(false)
	var rig: HumanRig = model.get("rig")
	var by: float = deg_to_rad(_env("TURN", "0").to_float())
	rig.set_bone_pose_rotation(HumanRig.NECK, Quaternion(Vector3.UP, by * 0.4))
	rig.set_bone_pose_rotation(HumanRig.HEAD, Quaternion(Vector3.UP, by * 0.6))


func people_heads() -> void:
	## WHO="Sela,Una" YAW="0,35" TALK=0.8 SHUT=1: heads of real townspeople side by side, all with their eyes at one height.
	var who: PackedStringArray = _env("WHO", "Sela,Una,Nurse,Teo").split(",")
	var yaw: PackedFloat64Array = _env("YAW", "0").split_floats(",")
	await _scene(Vector3(0, 1.62, -4.4), Vector3(0, _env("HIGH", "1.485").to_float(), 0), _env("FOV", "5.4").to_float())
	var count: int = maxi(who.size(), yaw.size())
	for i: int in count:
		var m: PersonModel = PersonModel.make(who[i % who.size()])
		studio.stage.add_child(m)
		m.rotation.y = deg_to_rad(yaw[i % yaw.size()])
		m.play("idle")
		await get_tree().physics_frame
		m.set_physics_process(false)
		_turned(m)
		m.rig.look(_env("SHUT", "0").to_float(), Vector2.ZERO, _env("BROW", "0").to_float(), _env("TALK", "0").to_float())
		var eyes: Vector3 = m.rig.global_transform * m.rig.get_bone_global_pose(HumanRig.EYES).origin
		m.position += Vector3(((count - 1) / 2.0 - i) * _env("SPAN", "0.21").to_float(), 1.5, 0) - Vector3(eyes.x, eyes.y, eyes.z + 0.03)
	for i: int in 3:
		await get_tree().physics_frame


func people_lod() -> void:
	## WHO=Lio TALL=1080 FROM=8 MANY=12: how many triangles one person is drawn with at each distance, with the lens of the game.
	var lens: float = Data.tune("camera", "fov_deg")
	get_window().size = Vector2i(int(_env("TALL", "720").to_float() * 16.0 / 9.0), _env("TALL", "720").to_int())
	await _scene(Vector3(0, 1.1, 0), Vector3(0, 1.0, -5), lens)
	var who: Array[Node3D] = []
	if _env("WHO", "Lio") == "Iri":
		who.append(studio._iri(Vector3.ZERO, 0.0, "shuttle"))
	else:
		var m: PersonModel = PersonModel.make(_env("WHO", "Lio"))
		studio.stage.add_child(m)
		who.append(m)
	var last: int = -1
	for i: int in _env("MANY", "160").to_int():
		var far: float = _env("FROM", "1.5").to_float() + i * 0.25
		who[0].position = Vector3(0, 0, -far)
		var seen: Array[int] = []
		for on: bool in [true, false]:
			who[0].visible = on
			for k: int in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			seen.append(get_tree().root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		who[0].visible = true
		if seen[0] - seen[1] != last:
			last = seen[0] - seen[1]
			print("%s at %.2f m: %d triangles" % [_env("WHO", "Lio"), far, last])


func people_shimmer() -> void:
	## WHO="Teo,Lio" FAR=6 MSAA=2: moves the camera by a quarter of a pixel at a time and prints how much the picture of the heads changes.
	var far: float = _env("FAR", "6").to_float()
	await _scene(Vector3(0, 1.62, -far), Vector3(0, 1.62, 0), Data.tune("camera", "fov_deg"))
	var who: PackedStringArray = _env("WHO", "Teo,Lio,Porter,Una,Iri").split(",")
	for i: int in who.size():
		var at: Vector3 = Vector3((i - (who.size() - 1) / 2.0) * 0.5, 0, 0)
		if who[i] == "Iri":
			studio._iri(at, 20.0, "shuttle")
		else:
			var m: PersonModel = PersonModel.make(who[i])
			studio.stage.add_child(m)
			m.position = at
	for i: int in 20:
		await get_tree().physics_frame
	get_tree().paused = true
	var cam: Camera3D = get_viewport().get_camera_3d()
	var pixel: float = 2.0 * far * tan(deg_to_rad(cam.fov * 0.5)) / get_window().size.y
	var sum: float = 0.0
	var last: Image = null
	var home: Vector3 = cam.position
	for k: int in 9:
		cam.position = home + cam.basis.x * pixel * 0.25 * k + cam.basis.y * pixel * 0.11 * k
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var now: Image = get_viewport().get_texture().get_image()
		if last != null:
			var change: Dictionary = now.compute_image_metrics(last, true)
			sum += float(change["mean_squared"])
		last = now
	get_tree().paused = false
	print("shimmer at %.1f m: %.3f" % [far, sum / 8.0])


func people_moods() -> void:
	## MOODS="calm,glad" or DO="blink=1;open=0.6,smile=0.5" YAW="0,30" LOOK="x,y,z,fov" SPAN=0.26: Iri's face, once for each.
	var at: PackedFloat64Array = _env("LOOK", "0,1.485,0,7").split_floats(",")
	await _scene(Vector3(at[0], at[1] + 0.03, at[2] - 4.4), Vector3(at[0], at[1], at[2]), at[3])
	var moods: PackedStringArray = _env("MOODS", "calm").split(",")
	var does: PackedStringArray = _env("DO", "").split(";", false)
	var yaw: PackedFloat64Array = _env("YAW", "0").split_floats(",")
	var count: int = maxi(maxi(moods.size(), does.size()), yaw.size())
	for i: int in count:
		var m: Node3D = studio._iri(Vector3(((count - 1) / 2.0 - i) * _env("SPAN", "0.30").to_float(), 0.0, 0), yaw[i % yaw.size()])
		await get_tree().physics_frame
		m.set_process(false)
		m.set_physics_process(false)
		m.set("process_mode", Node.PROCESS_MODE_DISABLED)
		var face: FaceModel = (m.get("model") as IriModel).face
		var shapes: Dictionary = FaceModel.MOODS[moods[i % moods.size()]].duplicate()
		if not does.is_empty():
			for q: String in does[i % does.size()].split(","):
				shapes[q.get_slice("=", 0)] = q.get_slice("=", 1).to_float()
		face.show_now(shapes)
	for i: int in 3:
		await get_tree().process_frame


func people_place() -> void:
	## WHERE="rainroot,JAYA" SIDE=25 FAR=1.1 HIGH=1.5 FACE=0 MOOD=glad: Iri in the real game, seen from the front.
	var v: Node = load("res://tests/shot_views.gd").new()
	add_child(v)
	var where: PackedStringArray = _env("WHERE", "rainroot,JAYA").split(",")
	await v.call("_world", where[0], where[1], 0)
	var iri: Player = App.world.player
	var yaw: float = deg_to_rad(_env("FACE", "0").to_float())
	iri.place(Data.point(where[0], where[1]) + Vector3(1.4, 0.1, -1.4), yaw)
	for i: int in 60:
		await get_tree().physics_frame
	var high: float = _env("HIGH", "1.50").to_float()
	var at: Vector3 = iri.global_position + Vector3.UP * high
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, (iri.visual as IriModel).global_rotation.y + deg_to_rad(_env("SIDE", "25").to_float()))
	iri.camera.shot = {"from": at + way * _env("FAR", "1.1").to_float() + Vector3.UP * 0.04, "look": at}
	for i: int in 30:
		await get_tree().physics_frame
	(iri.visual as IriModel).process_mode = Node.PROCESS_MODE_DISABLED
	iri.set_physics_process(false)
	iri.set_process(false)
	(iri.visual as IriModel).face.show_now(FaceModel.MOODS[_env("MOOD", "calm")])
	App.pop_all()
	App.hud.visible = false
	for i: int in 3:
		await get_tree().process_frame
