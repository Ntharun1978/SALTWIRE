extends Node

var bot: TestBot = TestBot.new()


## Stands still and counts the damage it takes.
class Dummy extends Node3D:
	var taken: Array = []
	func clasp_point() -> Vector3: return global_position + Vector3.UP * 0.7
	func hit_radius() -> float: return 0.5
	func is_lockable() -> bool: return true
	func take_hit(d: float, _from: Vector3) -> void: taken.append(d)


func _ready() -> void:
	add_child(bot)


func _dummy(at: Vector3) -> Dummy:
	var d: Dummy = Dummy.new()
	App.world.add_child(d)
	d.global_position = at
	d.add_to_group("hittable")
	return d


func _begin(id: String) -> Dummy:
	await bot.start("arms", ["Q_00", "Q_A1", "B_MA"], Data.point("quay", "SPAWN") + Vector3(0, 0, 6), 0.0)
	QuestBook.set_puzzle("weapon", id, false)
	return _dummy(bot.p.global_position + Vector3(0, 0, -1.6))


func _sum(a: Array) -> float:
	return a.reduce(func(t: float, v: float) -> float: return t + v, 0.0)


func test_each_chain_lands_in_order_and_none_dominates() -> String:
	var rate: Dictionary = {}
	for id: String in Data.file("weapons_r1")["order"]:
		var d: Dummy = await _begin(id)
		var length: float = 0.0
		var want: Array = []
		for m: Dictionary in Data.file("weapons_r1")[id]["chain"]:
			length += float(m["at_s"])
			want.append(float(m["damage"]))
		Input.action_press("strike")
		await bot.seconds(length + 0.07)
		bot.release()
		await bot.seconds(0.05)
		var got: Array = d.taken.duplicate()
		bot.stop()
		if got != want:
			return "%s dealt %s, not %s" % [id, got, want]
		rate[id] = _sum(want) / length
	if rate.values().max() / rate.values().min() > 1.08:
		return "damage per second is uneven: %s" % rate
	return ""


func test_only_the_spool_hits_everyone() -> String:
	for pair: Array in [["shuttle", 1], ["needles", 1], ["spool", 3]]:
		var d: Dummy = await _begin(pair[0])
		var all: Array = [d, _dummy(d.global_position + Vector3(0.9, 0, 0.4)), _dummy(d.global_position + Vector3(-0.9, 0, 0.4))]
		await bot.tap("strike")
		await bot.seconds(0.9)
		var hit: int = all.filter(func(x: Dummy) -> bool: return not x.taken.is_empty()).size()
		bot.stop()
		if hit != pair[1]:
			return "%s hit %d" % [pair[0], hit]
	return ""


func test_dash_and_falling_attacks() -> String:
	for id: String in Data.file("weapons_r1")["order"]:
		var arm: Dictionary = Data.file("weapons_r1")[id]
		var d: Dummy = await _begin(id)
		d.global_position += Vector3(0, 0, -4.0)
		Input.action_press("move_up")
		await bot.tap("dodge")
		await bot.seconds(0.2)
		await bot.tap("strike")
		await bot.seconds(1.0)
		bot.release()
		if d.taken != [float(arm["dash"]["damage"])]:
			bot.stop()
			return "%s dash dealt %s" % [id, d.taken]
		await bot.seconds(0.5)
		d.taken.clear()
		d.global_position = bot.p.global_position + Geo.yaw_dir(bot.p.yaw) * 1.4
		await bot.tap("step", 18)
		await bot.tap("strike")
		await bot.seconds(0.9)
		var got: Array = d.taken.duplicate()
		var landed: bool = bot.p.is_on_floor() and bot.p.state == Player.State.GROUND
		bot.stop()
		if got != [float(arm["drop"]["damage"])] or not landed:
			return "%s falling attack dealt %s, landed %s" % [id, got, landed]
	return ""


func test_unlocks_and_swapping() -> String:
	await bot.start("arms", [], Data.point("quay", "SPAWN"))
	await bot.tap("swap")
	if bot.p.combat.weapon() != "shuttle":
		return "swapped to a weapon Iri does not own"
	QuestBook.complete("Q_00")
	await bot.tap("swap")
	if bot.p.combat.weapon() != "spool":
		return "the spool did not unlock"
	QuestBook.complete("Q_A1")
	QuestBook.complete("B_MA")
	if bot.p.combat.owned() != ["shuttle", "needles", "spool"]:
		return "owns %s" % [bot.p.combat.owned()]
	SaveStore.commit("x")
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(4)
	var kept: String = App.world.player.combat.weapon()
	bot.stop()
	return "" if kept == "spool" else "the choice was not saved (%s)" % kept
