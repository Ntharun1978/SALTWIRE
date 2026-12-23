class_name MotionStage
extends Node
## Brings one animal into the world and lets it do everything it can, so its movement can be measured or photographed.
## Used by tests/test_motion.gd, tests/motion_report.gd and tests/strip.gd.

const FIELD: Array[String] = ["nipper", "misprint", "drummer", "scanner", "repeater", "knot"]
const BOSSES: Array[String] = ["hem", "clerk", "twins", "mother", "bellram", "ray", "eel", "light", "registrar"]
## region, finished quests, start point, first steps towards, how near
const WHERE: Dictionary = {
	"hem": ["A", ["Q_00", "Q_A1"], ["rainroot", "MA_PAD"], ["rainroot", "MA_ARENA"], 5.0],
	"clerk": ["A", ["Q_00", "Q_A1", "B_MA", "Q_A2"], ["rainroot", "GA_PAD"], ["rainroot", "GA_ARENA"], 8.0],
	"twins": ["B", ["Q_00", "Q_B1"], ["kiln", "MB_PAD"], ["kiln", "MB_ARENA"], 6.0],
	"mother": ["B", ["Q_00", "Q_B1", "B_MB", "Q_B2"], ["kiln", "GB_PAD"], ["kiln", "GB_ARENA"], 12.0],
	"bellram": ["C", ["Q_00", "Q_C1"], ["fold", "MC_PAD"], ["fold", "MC_ARENA"], 8.0],
	"ray": ["C", ["Q_00", "Q_C1", "B_MC", "Q_C2"], ["fold", "GC_PAD"], ["fold", "GC_ARENA"], 8.0],
	"eel": ["D", ["Q_00", "Q_D1"], ["deep", "MD_PAD"], ["deep", "MD_ARENA"], 2.0],
	"light": ["D", ["Q_00", "Q_D1", "B_MD", "Q_D2"], ["deep", "GD_PAD"], ["deep", "GD_ARENA"], 9.5],
}

var bot: TestBot = TestBot.new()
var actor: Node3D
var model: Node3D
var pilot: RefCounted
var _id: String = ""
var _clock: float = 0.0


func _ready() -> void:
	bot.up_to = 5
	add_child(bot)


func enter(id: String) -> void:
	## Puts the animal on the stage. `actor` holds its rules, `model` what is seen.
	_id = id
	_clock = 0.0
	if id in FIELD:
		bot.regions = ["H"]
		await bot.start("motion", ["Q_00"], Data.point("quay", "MARKET") + Vector3(0, 0, -8))
		Settings.set_value("invulnerable", true)
		actor = App.world.fights.add_creature(id, bot.p.global_position + Vector3(2.4 if id == "knot" else 7.0, 0, 0))
		model = actor.body
	elif id == "tuck":
		bot.regions = ["H"]
		await bot.start("motion", ["Q_00"], Data.point("quay", "MARKET") + Vector3(0, 0, -8))
		actor = App.world.tuck
		model = actor.model
	elif id == "registrar":
		bot.regions = ["H"]
		await bot.start("motion", HallKit.FULL)
		SaveStore.state["scenes_heard"].append("BF_START")
		var hall: SortingHall = HallKit.hall(App.world)
		await bot.frames(4)
		hall.enter()
		actor = hall.registrar
		pilot = RegistrarPilot.new(bot, hall)
	else:
		await _enter_boss(id)
	if id in BOSSES:
		model = actor.model
		pilot.play(400.0)
	await get_tree().physics_frame


func _enter_boss(id: String) -> void:
	var w: Array = WHERE[id]
	bot.regions = ["H", w[0]]
	await bot.start("motion", w[1])
	SaveStore.state["scenes_heard"].append_array(["C1_ARRIVE", "C2_SCARF"])
	bot.p.place(Data.point(w[2][0], w[2][1]) + Vector3.UP * 0.1, 0.0)
	await bot.frames(20)
	await bot.walk_to(Data.point(w[3][0], w[3][1]), w[4])
	var r: Region = App.world.regions[w[0]]
	match id:
		"hem":
			actor = r.hem
			pilot = HemPilot.new(bot, actor)
		"clerk":
			actor = r.clerk
			pilot = ClerkPilot.new(bot, actor)
		"twins":
			actor = r.twins
			pilot = TwinsPilot.new(bot, actor, 0.0)
		"mother":
			actor = r.mother
			pilot = MotherPilot.new(bot, actor, 0.0)
		"bellram":
			actor = r.stage.ram
			pilot = BellramPilot.new(bot, actor, 0.0)
		"ray":
			actor = r.bowl.ray
			pilot = RayPilot.new(bot, actor, 0.0)
		"eel":
			actor = r.eel
			pilot = EelPilot.new(bot, actor)
		"light":
			actor = r.light
			pilot = LightPilot.new(bot, actor)


func step() -> void:
	## One physics frame. In the field Iri strolls, stops, and strikes now and then.
	await get_tree().physics_frame
	_clock += 1.0 / 60.0
	if _id in BOSSES:
		return
	var t: float = fmod(_clock, 9.0)
	if _id == "tuck":
		if t < 3.0:
			bot.steer(Vector3.RIGHT.rotated(Vector3.UP, 2.1 * t), 0.7)
		else:
			bot.halt()
		if absf(_clock - 18.0) < 0.001:
			actor.point_at(bot.p.global_position + Vector3(6, 1, 2))
		elif absf(_clock - 22.0) < 0.001:
			actor.point_at(null)
		elif absf(_clock - 25.0) < 0.001:
			App.world.fights.add_creature("knot", bot.p.global_position + Vector3(3.5, 0, 0))
		return
	var home: Vector3 = Data.point("quay", "MARKET") + Vector3(0, 0, -8)
	var off: Vector3 = Geo.flat(bot.p.global_position - home)
	if t < 5.0:
		bot.steer(-off if off.length() > (0.4 if _id == "knot" else 6.0) else Vector3(cos(_clock * 0.7), 0, sin(_clock * 0.7)), 0.6)
	else:
		bot.halt()
	if _id == "repeater" and int(_clock * 60.0) % 200 == 0:
		Input.action_press("strike")
	else:
		Input.action_release("strike")


func leave() -> void:
	pilot = null
	actor = null
	model = null
	Settings.set_value("invulnerable", false)
	bot.stop()


func label() -> String:
	## What it is doing, in one word or two.
	if actor is Tuck:
		return Tuck.Mode.keys()[actor.mode]
	var s: String = (Creature.State.keys() if actor is Creature else Boss.State.keys())[actor.state]
	return s + " " + String(actor._move) if actor is Boss and "_move" in actor else s
