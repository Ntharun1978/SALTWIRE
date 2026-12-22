extends Node
## The four islands in any order: radio scenes, conditional lines, facts, the Quay's changes and the channel.

var bot: TestBot = TestBot.new()

const ISLAND: Dictionary = {"A": ["Q_A1", "B_MA", "Q_A2", "B_GA", "Q_A3"], "B": ["Q_B1", "B_MB", "Q_B2", "B_GB", "Q_B3"], "C": ["Q_C1", "B_MC", "Q_C2", "B_GC", "Q_C3"], "D": ["Q_D1", "B_MD", "Q_D2", "B_GD", "Q_D3"]}


func _ready() -> void:
	add_child(bot)
	bot.up_to = 5


func _orders() -> Array:
	var out: Array = []
	for a: String in "ABCD":
		for b: String in "ABCD":
			for c: String in "ABCD":
				for d: String in "ABCD":
					if [a, b, c, d].all(func(x: String) -> bool: return [a, b, c, d].count(x) == 1):
						out.append([a, b, c, d])
	return out


func _hear(id: String) -> Array:
	## Plays whatever is queued and returns the words of one scene.
	var got: Array = []
	for i: int in 900:
		if Dialogue.current == id and got.is_empty():
			got = Dialogue.lines.map(func(l: Array) -> String: return l[1])
		if Dialogue.is_blocking():
			await bot.talk()
		elif Dialogue.heard(id):
			return got
		await bot.frames(1)
	return got


func test_all_24_orders_end_at_the_northern_channel() -> String:
	var facts: Dictionary = Data.file("dialogue")["facts"]
	await bot.start("orders", ["Q_00"], Data.point("quay", "SPAWN"))
	for order: Array in _orders():
		var clean: Dictionary = SaveStore.state.duplicate(true)
		for n: int in 4:
			if QuestBook.has_grant("northern_channel"):
				return "%s: the channel opened after %d slips" % [order, n]
			for id: String in ISLAND[order[n]]:
				if not QuestBook.complete(id):
					return "%s: %s was locked" % [order, id]
			var said: Array = await _hear("RADIO_%d" % (n + 1))
			if said.is_empty():
				return "%s: no radio scene %d" % [order, n + 1]
			if n == 1:
				var knows_d: bool = "D" in order.slice(0, 2)
				var knows_b: bool = "B" in order.slice(0, 2)
				if ("Somebody closed those shutters by hand." in said) != knows_d or ("What happens if somebody can’t answer?" in said) == knows_d or ("So you saw the copies." in said) != knows_b:
					return "%s: wrong lines in the confession: %s" % [order, said]
			for f: String in QuestBook.known_facts():
				if int(facts[f]) > n + 1:
					return "%s: %s is known after %d slips" % [order, f, n + 1]
		await bot.frames(3)
		if not QuestBook.is_done("Q_40") or QuestBook.max_health() != 140.0:
			return "%s: the channel stayed shut" % [order]
		SaveStore.state = clean
	bot.stop()
	return ""


func test_the_quay_changes_with_each_slip() -> String:
	await bot.start("orders", ["Q_00"], Data.point("quay", "SPAWN"))
	var s: HomeSeason = App.world.story.quay.season
	var shown: Callable = func() -> int: return s._sails.values().filter(func(n: Node3D) -> bool: return n.visible).size()
	if shown.call() != 0 or s.is_jammed() or s._crates.visible or s._wedge.visible:
		return "the Quay starts changed"
	for i: int in 4:
		for id: String in ISLAND["ADCB"[i]]:
			QuestBook.complete(id)
		await _hear("RADIO_%d" % (i + 1))
		await bot.frames(2)
		var ok: bool = shown.call() == i + 1 and s.is_jammed() == (i >= 1) and s._crates.visible == (i >= 2) and s._wedge.visible == (i >= 2) and s._cup.visible == (i >= 3)
		if not ok:
			return "wrong Quay after slip %d" % (i + 1)
	bot.stop()
	return ""


func test_a_dropped_island_can_be_picked_up_again() -> String:
	## Free Hem, leave, finish D and B, come back to A.
	await bot.start("orders", ["Q_00", "Q_A1", "B_MA"], Data.point("rainroot", "MA_PAD"))
	QuestBook.set_puzzle("basket_1", 2)
	for x: String in "DB":
		for id: String in ISLAND[x]:
			QuestBook.complete(id)
	var hem: Hem = App.world.regions["A"].hem
	var ok: bool = not hem.can_begin() and QuestBook.puzzle("basket_1", 0) == 2 and QuestBook.is_open("Q_A2") and QuestBook.slip_count() == 2
	bot.stop()
	return "" if ok else "progress on Rainroot was lost"
