extends Node
## The rules that keep Bellwake hidden until the reply, and what it remembers.

var bot: TestBot = TestBot.new()
var route: BellwakeRoute = BellwakeRoute.new(bot)


func _ready() -> void:
	add_child(bot)


func _relaunch() -> void:
	## As if the app was closed after its last save: only the file on disk survives.
	bot.release()
	App.world.safe_autosave()
	App.pop_all()
	App.leave_world()
	SaveStore.close()
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(12)


func _done(why: String) -> String:
	bot.stop()
	return why


func test_the_town_is_hidden_until_the_reply_and_stays_open_after_a_relaunch() -> String:
	await route.begin("bell_hidden")
	var middle: Vector3 = route.region.middle()
	var outlines: int = App.world.map_outlines().size()
	if App.world.region_at(middle) == "E" or Travel.posts().has("POST_E0") or route.region.town.visible or route.region.awake:
		return _done("something of the town shows before the reply")
	await route.afloat(route.e(-30, -178))
	if route.region.turn_back(App.world.skiff.global_position) != Vector3.ZERO:
		return _done("the fog turns the skiff away at the buoys")
	await route.afloat(route.e(0, -110))
	if route.region.turn_back(App.world.skiff.global_position) == Vector3.ZERO:
		return _done("the fog lets a skiff in without a reply")
	route.region.reveal.reply(0)
	await bot.seconds(20.0)
	for again: int in 2:
		if App.world.region_at(middle) != "E" or not Travel.posts().has("POST_E0") or not route.region.town.visible or App.world.map_outlines().size() != outlines + 1:
			return _done("the town is not open after the reply (round %d)" % again)
		if route.region.reveal.beat != BellReveal.Beat.DONE or route.region.turn_back(route.e(0, -110)) != Vector3.ZERO:
			return _done("the fog is still there (round %d)" % again)
		await _relaunch()
	return _done("")


func test_the_other_answer_and_a_relaunch_half_way_through_the_platform() -> String:
	await route.begin("bell_boat", ["Q_41"], {"bell_reply": true})
	route.answer = 1
	await route.stand(route.e(0, 57, 1.2))
	var why: String = await route.platform(1)
	if why == "":
		await _relaunch()
		why = "" if route.region.brace.done() == 1 else "the first lashing was lost"
	if why == "": why = await route.platform(3)
	if why == "": why = await route.hear_teo()
	if why == "" and (BellwakeStory.answer_scene() != "Q42_BOAT" or not SaveStore.state["choices"].has("C_APOLOGY") or not Dialogue.heard("Q42_BOAT") or Dialogue.heard("Q42_SEAT")):
		why = "the answer was not kept: %s" % [SaveStore.state["choices"]]
	return _done(why)


func test_night_belongs_to_the_town_and_day_comes_back_outside() -> String:
	await route.begin("bell_night", ["Q_41"], {"bell_reply": true})
	var sea: ShaderMaterial = App.world.sky.sea.material_override
	var far_out: Vector3 = route.e(0, -900)
	await route.afloat(far_out)
	await bot.seconds(6.0)
	var day: Color = sea.get_shader_parameter("deep")
	var sun: float = App.world.sky.sun.light_energy
	await route.afloat(route.e(0, -120))
	await bot.seconds(2.0)
	if route.region.reveal.night.depth < 0.99 or sea.get_shader_parameter("deep") == day:
		return _done("no night at the harbour mouth")
	await route.afloat(far_out)
	await bot.seconds(6.0)
	var now: Color = sea.get_shader_parameter("deep")
	if not now.is_equal_approx(day) or absf(App.world.sky.sun.light_energy - sun) > 0.03:
		return _done("the sea stays dark: %s, sun %.2f, was %s, %.2f" % [now, App.world.sky.sun.light_energy, day, sun])
	return _done("" if not route.region.reveal.night.get_child(0).visible else "the night dome is still up")
