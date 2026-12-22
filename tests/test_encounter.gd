extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _field() -> Vector3:
	return Data.point("quay", "MARKET") + Vector3(0, 0, -8)


func test_full_tell_before_harm_and_only_exposed_takes_damage() -> String:
	await bot.start("camp", ["Q_00"], _field())
	var c: Creature = App.world.fights.add_creature("nipper", bot.p.global_position + Vector3(5, 0, 0))
	var told: float = 0.0
	for i: int in 60 * 12:
		await bot.frames(1)
		if c.state == Creature.State.TELL:
			told += 1.0 / 60.0
			c.take_hit(18, Vector3.ZERO)
			if c.health != c.max_health:
				return "it took damage while closed"
		if bot.p.health < 100.0:
			break
	var ok: bool = bot.p.health == 92.0 and told >= float(Data.enemy("nipper")["tell_s"]) - 0.03
	bot.stop()
	return "" if ok else "health %.0f after %.2f s of warning" % [bot.p.health if bot.p != null else -1.0, told]


func test_returns_home_past_its_leash() -> String:
	await bot.start("camp", ["Q_00"], Data.point("rainroot", "GARDENER"))
	var home: Vector3 = bot.p.global_position + Vector3(-5, 0, 0)
	var c: Creature = App.world.fights.add_creature("nipper", home)
	await bot.seconds(1.2)
	if not c.is_hunting():
		return "it never noticed Iri"
	c.global_position = home + Vector3(-36, 0, 0)
	c.global_position.y = App.world.ground_height(c.global_position) + 0.1
	bot.p.place(c.global_position + Vector3(-4, 0.5, 0), 0.0)
	c._go(Creature.State.APPROACH)
	await bot.frames(4)
	if c.state != Creature.State.RETURN:
		return "it kept hunting past 35 m (state %d)" % c.state
	bot.p.place(Data.point("rainroot", "DOCK") + Vector3.UP * 0.1, 0.0)
	await bot.seconds(18.0)
	var d: float = Geo.flat_distance(c.global_position, home)
	bot.stop()
	return "" if d < 3.0 else "it stopped %.1f m from home" % d


func test_at_most_two_attack_and_hits_are_spaced() -> String:
	await bot.start("camp", ["Q_00"], _field())
	Settings.set_value("invulnerable", true)
	for i: int in 4:
		App.world.fights.add_creature("nipper" if i < 3 else "knot", bot.p.global_position + Vector3(cos(i * 1.57), 0, sin(i * 1.57)) * 4.0)
	var most: int = 0
	var strikes: Array[float] = []
	var was: Dictionary = {}
	for f: int in 60 * 25:
		await bot.frames(1)
		var n: int = 0
		for c: Creature in App.world.fights.creatures:
			if c.state == Creature.State.TELL:
				n += 1
			if c.state == Creature.State.ACT and was.get(c, -1) != Creature.State.ACT:
				strikes.append(f / 60.0)
			was[c] = c.state
		most = maxi(most, n)
	bot.stop()
	if most > 2 or strikes.size() < 4:
		return "%d prepared at once, %d strikes" % [most, strikes.size()]
	for i: int in strikes.size() - 1:
		if strikes[i + 1] - strikes[i] < float(Data.tune("threat", "director_gap_s")) - 0.04:
			return "strikes only %.2f s apart" % (strikes[i + 1] - strikes[i])
	return ""


func test_camps_never_appear_in_view_or_near_a_post() -> String:
	await bot.start("camp", ["Q_00"], Data.point("rainroot", "POST_A0") + Vector3(-2, 0, -2))
	var d: EncounterDirector = App.world.fights
	var known: Dictionary = {}
	Settings.set_value("invulnerable", true)
	for goal: Array in [[170, -106], [150, -97], [132, -92], [114, -78], [103, -64], [120, -112], [150, -114]]:
		for i: int in 60 * 9:
			var to: Vector3 = Geo.flat(Data.origin("rainroot") + Geo.to_world(goal[0], goal[1], 0) - bot.p.global_position)
			if to.length() < 2.0:
				break
			bot.steer(to)
			await bot.talk()
			await bot.frames(1)
			for c: Creature in d.creatures:
				if known.has(c):
					continue
				known[c] = true
				if d.in_view(c.global_position):
					return "%s appeared in view" % c.camp
				if d.near_post(c.global_position):
					return "%s appeared by a post" % c.camp
	var n: int = known.size()
	bot.stop()
	return "" if n >= 2 else "only %d creatures met on the way" % n


func test_knot_holds_and_a_strike_frees() -> String:
	await bot.start("camp", ["Q_00"], _field())
	var c: Creature = App.world.fights.add_creature("knot", bot.p.global_position + Vector3(2.0, 0, 0))
	for i: int in 60 * 8:
		await bot.frames(1)
		if c.state == Creature.State.ACT and c.time > 0.2:
			break
	if bot.p.health >= 100.0:
		return "the snare never held"
	await bot.tap("strike")
	await bot.seconds(0.6)
	var freed: bool = c.state == Creature.State.EXPOSED
	bot.stop()
	return "" if freed else "a strike did not free Iri (state %d)" % c.state
