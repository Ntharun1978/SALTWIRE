extends Node3D
## Studio set-ups for characters. Run with tools/shots.sh figure.front figure.run and so on.

var cam: Camera3D
var stage: Node3D


func _studio(eye: Vector3, look: Vector3, fov: float = 30.0) -> void:
	if stage != null:
		stage.queue_free()
		await get_tree().process_frame
	stage = Node3D.new()
	add_child(stage)
	var sky: Dictionary = Data.file("colours_r1")["sky"]
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-42), deg_to_rad(-150), 0)
	sun.light_color = Color(sky["sun"])
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	stage.add_child(sun)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#7FA9AC")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(sky["ambient"])
	env.ambient_light_energy = 0.62
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_mesh.mesh = plane
	var k: MeshKit = MeshKit.new()
	k.jitter = 0.02
	for x: int in range(-20, 20):
		for z: int in range(-8, 8):
			var c: Color = Art.c("stone").darkened(0.12 if (x + z) % 2 == 0 else 0.06)
			k.quad(Vector3(x, 0, z + 1), Vector3(x + 1, 0, z + 1), Vector3(x + 1, 0, z), Vector3(x, 0, z), c)
	stage.add_child(k.node())
	cam = Camera3D.new()
	cam.fov = fov
	cam.near = 0.05
	stage.add_child(cam)
	cam.look_at_from_position(eye, look)
	cam.make_current()


## Stands in for the player, so a pose can be shown at any moment without a world.
class Puppet extends Node3D:
	class Mover:
		var sprinting: bool = false
		var mantle_part: float = 0.5
		var mantle_left: Vector2 = Vector2.ZERO
	class Combat:
		var id: String = "shuttle"
		var swing: Dictionary = {}
		var swing_kind: String = "chain"
		var chain: int = 0
		func weapon() -> String: return id
	var state: int = Player.State.GROUND
	var velocity: Vector3 = Vector3.ZERO
	var state_time: float = 0.0
	var idle_time: float = 0.0
	var world: Node = null
	var floor_on: bool = true
	var mover: Mover = Mover.new()
	var combat: Combat = Combat.new()
	var model: IriModel
	func is_on_floor() -> bool: return floor_on
	func _init() -> void:
		model = IriModel.new()
		add_child(model)
	func to(s: int) -> void:
		state = s
		state_time = 0.0
	func run(seconds: float) -> void:
		## Moves the model and brings the stage back, so a runner stays in frame.
		for i: int in roundi(seconds * 60.0):
			state_time += 1.0 / 60.0
			idle_time += 1.0 / 60.0
			model.global_position += velocity / 60.0
			model.animate(self, 1.0 / 60.0)
	func home() -> void:
		## Puts the model back over the puppet with its cloth in the shape it has.
		var by: Vector3 = global_position - model.global_position
		model.global_position += by


func _iri(at: Vector3 = Vector3.ZERO, yaw_deg: float = 0.0, id: String = "shuttle", settle: float = 1.5) -> Puppet:
	var m: Puppet = Puppet.new()
	stage.add_child(m)
	m.combat.id = id
	m.position = at
	m.model.rotation.y = deg_to_rad(yaw_deg)
	m.run(settle)
	return m


func turn() -> void:
	## Front, three-quarter, side and back.
	await _studio(Vector3(0, 1.05, -6.6), Vector3(0, 0.88, 0), 18)
	var m: Puppet
	for i: int in 4:
		m = _iri(Vector3(1.35 - i * 0.9, 0, 0), [0, 38, 90, 180][i])
	print("iri triangles ", m.model.get_meta("triangles"))


func face() -> void:
	await _studio(Vector3(-0.0, 1.50, -1.9), Vector3(0, 1.48, 0), 18)
	_iri(Vector3(0.15, 0, 0), 0)
	_iri(Vector3(-0.2, 0, 0), -40)


func back() -> void:
	await _studio(Vector3(0.0, 1.35, 3.0), Vector3(0, 1.1, 0), 24)
	_iri(Vector3(-0.35, 0, 0), 0)
	_iri(Vector3(0.35, 0, 0), 40)


func _cycle(speed: float, yaw: float, id: String = "shuttle") -> void:
	## Eight moments of one stride, from the side.
	await _studio(Vector3(0, 1.0, -9.0), Vector3(0, 0.95, 0), 24)
	for i: int in 8:
		var m: Puppet = _iri(Vector3(3.0 - i * 0.86, 0, 0), yaw, id, 0.1)
		m.velocity = Vector3(0, 0, -speed).rotated(Vector3.UP, deg_to_rad(yaw))
		m.run(1.5)
		while m.model.anim.gait.phase > 0.04:
			m.run(1.0 / 60.0)
		m.run(m.model.anim.gait.stride(speed) / speed * i / 8.0)
		m.home()


func walk() -> void:
	await _cycle(1.8, 90)


func run() -> void:
	await _cycle(5.5, 90)


func sprint() -> void:
	await _cycle(7.2, 90)


func run_back() -> void:
	await _cycle(5.5, 180)


func run_spool() -> void:
	await _cycle(5.5, 140, "spool")


func _swing(id: String, kind: String, n: int, yaw: float = 60.0) -> void:
	## One attack at eight moments. The sixth is the contact.
	await _studio(Vector3(0, 1.25, -9.4), Vector3(0, 0.95, 0), 24)
	var arm: Dictionary = Data.file("weapons_r1")[id]
	for i: int in 8:
		var m: Puppet = _iri(Vector3(3.1 - i * 0.88, 0, 0), yaw, id, 0.3)
		m.combat.swing_kind = kind
		var first: int = 0 if kind != "chain" else maxi(n - 1, 0)
		for c: int in range(first, n + 1):
			var move: Dictionary = arm["chain"][c] if kind == "chain" else arm[kind]
			m.combat.swing = move
			m.combat.chain = c
			m.to(Player.State.STRIKE)
			m.model.cue("strike_%d" % (c + 1) if kind == "chain" else "strike_" + kind)
			var u: float = [0.08, 0.3, 0.55, 0.75, 0.9, 1.0, 1.12, 1.25][i] if c == n else 1.0
			if kind == "drop":
				m.floor_on = u >= 1.0
				m.run(minf(u, 0.95) * 0.3)
				if u >= 1.0:
					m.run((u - 0.95) * 0.5)
			else:
				m.run(maxf(u * float(move["at_s"]), 1.0 / 60.0))


func shuttle_1() -> void:
	await _swing("shuttle", "chain", 0)


func shuttle_2() -> void:
	await _swing("shuttle", "chain", 1)


func shuttle_3() -> void:
	await _swing("shuttle", "chain", 2)


func spool_1() -> void:
	await _swing("spool", "chain", 0)


func spool_2() -> void:
	await _swing("spool", "chain", 1)


func spool_dash() -> void:
	await _swing("spool", "dash", 0)


func needles_1() -> void:
	await _swing("needles", "chain", 0)


func needles_4() -> void:
	await _swing("needles", "chain", 3)


func needles_5() -> void:
	await _swing("needles", "chain", 4)


func shuttle_dash() -> void:
	await _swing("shuttle", "dash", 0)


func shuttle_drop() -> void:
	await _swing("shuttle", "drop", 0)


func states() -> void:
	## Air, swim, climb, dodge, drink, cast, skiff, talk, down, glide, lift.
	await _studio(Vector3(0, 1.9, -9.4), Vector3(0, 1.35, 0), 30)
	var list: Array = [["jump", Player.State.AIR, 0.1, 4.5], ["", Player.State.AIR, 0.5, -5.0], ["", Player.State.SWIM, 1.1, 0.0], ["", Player.State.CLIMB, 0.5, 0.0], ["dodge", Player.State.DODGE, 0.14, 0.0], ["drink", Player.State.DRINK, 0.4, 0.0], ["cast", Player.State.THREAD, 0.09, 0.0], ["cast", Player.State.THREAD, 0.20, 0.0], ["", Player.State.SKIFF, 1.0, 0.0], ["", Player.State.TALK, 1.6, 0.0], ["down", Player.State.DOWN, 1.2, 0.0], ["", Player.State.GLIDE, 1.0, -1.5], ["lift", Player.State.AIR, 0.25, 6.0], ["hurt", Player.State.HURT, 0.08, 0.0]]
	for i: int in list.size():
		var row: int = int(i / 7.0)
		var m: Puppet = _iri(Vector3(3.6 - (i % 7) * 1.2, 1.75 if row == 0 else 0.0, 0), 35, "shuttle", 0.4)
		var speed: float = {Player.State.SWIM: 3.0, Player.State.DODGE: 9.0, Player.State.GLIDE: 6.0}.get(list[i][1], 0.0)
		m.velocity = Vector3(0, float(list[i][3]), -speed).rotated(Vector3.UP, deg_to_rad(35))
		if speed == 0.0:
			m.velocity.y = list[i][3]
		m.to(list[i][1])
		if list[i][0] != "":
			m.model.cue(list[i][0])
		m.run(list[i][2])
		m.home()


func sail_back() -> void:
	## The glide from behind and above, and the walk.
	await _studio(Vector3(1.0, 3.0, 4.2), Vector3(0, 0.9, 0), 32)
	for i: int in 2:
		var m: Puppet = _iri(Vector3(-0.9 + i * 1.9, 0, 0), 0, "shuttle", 0.3)
		m.velocity = Vector3(0, -1.5, -7.0)
		m.to(Player.State.GLIDE)
		m.run(0.8 + i * 0.4)
		m.home()


func arms() -> void:
	## The three weapons and the flask, large.
	await _studio(Vector3(0, 0.9, -4.2), Vector3(0, 0.85, 0), 28)
	var a: IriArms = IriArms.new(HumanRig.make())
	stage.add_child(a)
	var x: float = 1.2
	for id: String in ["shuttle", "needles", "spool", "flask"]:
		for n: MeshInstance3D in a.held[id]:
			n.visible = true
			n.position = Vector3(x, 0.65, 0)
			n.rotation = Vector3(-0.2, 0.5, 0.25)
			x -= 0.45


func cost() -> void:
	## Prints the script time of one animated frame.
	await _studio(Vector3(0, 1.0, -5.0), Vector3(0, 0.9, 0), 24)
	var m: Puppet = _iri()
	m.velocity = Vector3(0, 0, -5.5)
	var t: int = Time.get_ticks_usec()
	m.run(10.0)
	print("iri frame ", (Time.get_ticks_usec() - t) / 600.0, " us")
	t = Time.get_ticks_usec()
	for i: int in 600:
		m.model.cape.tick(1.0 / 60.0)
	print("cape ", (Time.get_ticks_usec() - t) / 600.0, " us")


func tuck() -> void:
	## Tuck gliding, beating, perched, pointing and folded.
	await _studio(Vector3(0, 1.35, -1.9), Vector3(0, 1.0, 0), 34)
	var list: Array = [[0.15, 1.0, 0.0, 0.0], [0.8, 1.0, 0.0, 0.0], [-0.6, 1.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.8], [0.0, 0.0, 1.0, 0.0], [0.15, 1.0, 0.0, 0.0]]
	for i: int in list.size():
		var t: TuckModel = TuckModel.new()
		stage.add_child(t)
		t.position = Vector3(0.62 - (i % 3) * 0.62, 1.22 if i < 3 else 0.80, 0)
		t.rotation = Vector3(0.1, 0.6, 0.1) if i < 5 else Vector3(-0.9, 2.4, 0)
		t.pose(list[i][0], list[i][1], list[i][2], Vector2(list[i][3], 0.2), list[i][3], 0.25, 1.0 if i == 3 else 0.0)
		print("tuck triangles ", t.get_meta("triangles"))


func bursts() -> void:
	await _studio(Vector3(0, 1.3, -5.2), Vector3(0, 1.0, 0), 34)
	var kinds: Array = Burst.LOOKS.keys()
	for i: int in kinds.size() * 2:
		var b: Burst = Burst.at(stage, Vector3(2.2 - (i % kinds.size()) * 0.88, 1.6 if i < kinds.size() else 0.5, 0), kinds[i % kinds.size()])
		b.set_process(false)
		b.material_override.set_shader_parameter("age", 0.18 if i < kinds.size() else 0.5)


func _line_up(names: Array, clips: Array, from: int = 0) -> void:
	await _studio(Vector3(0, 1.15, -8.6), Vector3(0, 0.88, 0), 25)
	for i: int in names.size():
		var m: PersonModel = PersonModel.make(names[i])
		stage.add_child(m)
		m.position = Vector3(3.0 - i * 6.0 / (names.size() - 1), 0, 0)
		m.rotation.y = 0.35 - 0.7 * i / (names.size() - 1)
		m.play(clips[i % clips.size()])
		print(names[i], " ", m.get_meta("triangles"))
	for i: int in 70:
		await get_tree().physics_frame


func cast() -> void:
	await _line_up(["Sela", "Teo", "Fish seller", "Lio", "Daughter", "Jaya", "Gardener", "Una", "Venn"], ["idle", "idle", "talk"])


func cast_2() -> void:
	await _line_up(["Rumi", "Rumi's mother", "Dev", "Nim", "Omi", "Potter", "Hat owner", "Nurse", "Porter"], ["idle", "wave", "talk"])


func crowd() -> void:
	await _line_up(["Baker", "Sailor", "Net mender", "Clerk's customer", "Orchard picker", "Cistern keeper", "Festival child", "Villager 1", "Worker 3"], ["idle", "talk", "sit"])


func strangers() -> void:
	await _line_up(["Villager 2", "Villager 3", "Villager 4", "Worker 1", "Worker 2", "Child 1", "Villager 5", "Villager 6", "Worker 5"], ["work", "idle", "wave"])


func faces() -> void:
	## Close portraits of eight people.
	await _studio(Vector3(0, 1.62, -5.2), Vector3(0, 1.05, 0), 22)
	var names: Array = ["Sela", "Teo", "Fish seller", "Lio", "Dev", "Gardener", "Jaya", "Venn"]
	for i: int in names.size():
		var m: PersonModel = PersonModel.make(names[i])
		stage.add_child(m)
		m.position = Vector3(0.93 - (i % 4) * 0.62, 0.02 if i < 4 else -0.66, 0.0 if i < 4 else -0.35)
		m.rotation.y = 0.25 - 0.17 * (i % 4)
	for i: int in 40:
		await get_tree().physics_frame


func costs() -> void:
	## Prints the triangles of every figure mesh, and the script time of one person.
	await _studio(Vector3(0, 1.0, -5.0), Vector3(0, 0.9, 0), 24)
	var m: Puppet = _iri()
	for mesh: Node in m.model.find_children("*", "MeshInstance3D", true, false):
		var got: Mesh = (mesh as MeshInstance3D).mesh
		if got != null and got.get_surface_count() > 0:
			print(mesh.get_path(), " ", got.get_faces().size() / 3)
	var low: int = 99999
	var high: int = 0
	var sum: int = 0
	var ids: Array = (Data.file("people_looks_r1")["looks"] as Dictionary).keys()
	var one: PersonModel = null
	for id: String in ids:
		one = PersonModel.make(id)
		stage.add_child(one)
		one.position = Vector3(randf_range(-2, 2), 0, 1)
		var n: int = one.get_meta("triangles")
		low = mini(low, n)
		high = maxi(high, n)
		sum += n
	print("people ", ids.size(), " low ", low, " high ", high, " mean ", sum / ids.size())
	one.play("talk")
	var t: int = Time.get_ticks_usec()
	for i: int in 300:
		one._step(1.0 / 60.0)
	print("person step ", (Time.get_ticks_usec() - t) / 300.0, " us")


func perch() -> void:
	## Run after `quay`: Tuck resting on her shoulder in the real world.
	await _wait_close(260, Vector3(-1.1, 1.75, -1.7))
	print("tuck ", App.world.tuck.mode, " ", App.world.tuck.global_position - App.world.player.global_position)


func point() -> void:
	## Run after `quay`: Tuck hovers and points.
	App.world.tuck.point_at(App.world.player.global_position + Vector3(6, 1, -6))
	App.world.tuck.chirp()
	await _wait_close(150, Vector3(-1.2, 1.9, 3.4))
	print("tuck ", App.world.tuck.mode, " ", App.world.tuck.global_position - App.world.player.global_position)
	App.world.tuck.point_at(null)


func _wait_close(frames: int, from: Vector3) -> void:
	var p: Player = App.world.player
	p.camera.shot = {"from": p.global_position + from, "look": p.global_position + Vector3.UP * 1.45}
	for i: int in frames:
		await get_tree().physics_frame
