extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func _at_canal() -> void:
	await bot.start("thread", ["Q_00"], Data.point("quay", "CANAL_RING_E") + Vector3(1.5, 0, 0), PI / 2.0)


func _ring(id: String, at: Vector3, kind: String, partners: Array) -> ThreadRing:
	var r: ThreadRing = ThreadRing.make(id, kind, partners)
	App.world.add_child(r)
	r.global_position = at
	return r


func test_bridge_forms_and_carries_iri() -> String:
	await _at_canal()
	await bot.tap("thread")
	await bot.seconds(0.6)
	var b: ThreadBridge = bot.p.thread.bridge
	if b == null or not b.formed:
		return "no bridge formed in 0.6 s"
	var why: String = await bot.walk_path([Data.point("quay", "CANAL_RING_E"), Data.point("quay", "CANAL_RING_W") + Vector3(-2, 0, 0)])
	bot.stop()
	return why


func test_origin_range_and_partner_range() -> String:
	await _at_canal()
	bot.p.place(Data.point("quay", "CANAL_RING_E") + Vector3(4.6, 0.1, 0), PI / 2.0)
	await bot.frames(10)
	if bot.p.thread.target != null:
		return "an origin 4.6 m away was accepted"
	var far: Vector3 = bot.p.global_position + Vector3(0, 0, 2)
	_ring("Z1", far, "bridge", ["Z2", "Z3"])
	_ring("Z2", far + Vector3(22.6, 0, 0), "bridge", ["Z1"])
	await bot.frames(3)
	if bot.p.thread.target != null:
		return "a partner 22.6 m away was accepted"
	_ring("Z3", far + Vector3(21.8, 0, 0), "bridge", ["Z1"])
	await bot.frames(3)
	var ok: bool = bot.p.thread.target != null and bot.p.thread.target.ring_id == "Z3"
	bot.stop()
	return "" if ok else "a partner 21.8 m away was refused"


func test_target_order() -> String:
	await _at_canal()
	var o: Vector3 = bot.p.global_position + Vector3(0, 0, -30)
	bot.p.place(o + Vector3(0, 0.1, 0), 0.0)
	_ring("O", o, "signal", ["B", "A", "C"]).is_source = true
	_ring("C", o + Vector3(9, 0, -9), "signal", ["O"])
	_ring("B", o + Vector3(0, 0, -14), "signal", ["O"])
	await bot.frames(3)
	if bot.p.thread.target.ring_id != "B":
		return "view angle does not come first"
	_ring("A", o + Vector3(0, 0, -10), "signal", ["O"])
	await bot.frames(3)
	var second: String = bot.p.thread.target.ring_id
	bot.stop()
	return "" if second == "A" else "distance does not break the tie (%s)" % second


func test_preview_cycle_and_cancel() -> String:
	await _at_canal()
	var o: Vector3 = bot.p.global_position + Vector3(0, 0, -30)
	bot.p.place(o + Vector3(0, 0.1, 0), 0.0)
	_ring("O", o, "signal", ["A", "C"]).is_source = true
	_ring("A", o + Vector3(0, 0, -10), "signal", ["O"])
	_ring("C", o + Vector3(9, 0, -9), "signal", ["O"])
	await bot.frames(3)
	Input.action_press("thread")
	await bot.seconds(0.35)
	if not bot.p.thread.is_previewing():
		return "holding for 0.35 s did not preview"
	Look.add(Vector2(20, 0))
	await bot.frames(3)
	if bot.p.thread.target.ring_id != "C":
		return "dragging did not pick the other ring"
	Input.action_release("thread")
	await bot.frames(3)
	if bot.p.thread.link == null or bot.p.thread.link.receiver.ring_id != "C":
		return "release did not connect the picked ring"
	bot.p.thread.drop_link()
	await bot.seconds(0.5)
	Input.action_press("thread")
	await bot.seconds(0.35)
	Look.add(Vector2(0, 60))
	await bot.frames(3)
	Input.action_release("thread")
	await bot.frames(3)
	var none: bool = bot.p.thread.link == null or not is_instance_valid(bot.p.thread.link)
	bot.stop()
	return "" if none else "the cancel zone still connected"


func test_one_bridge_and_occupied() -> String:
	await _at_canal()
	var o: Vector3 = Data.point("quay", "CANAL_RING_E")
	_ring("Y1", o + Vector3(1, 0, 6), "bridge", ["Y2"])
	_ring("Y2", o + Vector3(-11, 0, 6), "bridge", ["Y1"])
	await bot.tap("thread")
	await bot.seconds(0.7)
	var first: ThreadBridge = bot.p.thread.bridge
	var guest: Node3D = Node3D.new()
	App.world.add_child(guest)
	guest.global_position = first.points[10] + Vector3.UP * 0.1
	first.travellers.append(guest)
	await bot.walk_to(o + Vector3(2, 0, 6), 1.0)
	await bot.tap("thread")
	await bot.seconds(0.6)
	if bot.p.thread.bridge != first or not first.formed:
		return "a bridge with someone on it was replaced"
	guest.global_position = o + Vector3(8, 0, 0)
	await bot.tap("thread")
	await bot.seconds(0.8)
	var bridges: int = 0
	for n: Node in App.world.get_children():
		if n is ThreadBridge:
			bridges += 1
	var swapped: bool = bot.p.thread.bridge != first
	bot.stop()
	return "" if swapped and bridges == 1 else "%d bridges after replacing" % bridges


func test_permanent_bridge_uses_no_slot() -> String:
	await _at_canal()
	await bot.tap("thread")
	await bot.seconds(0.6)
	bot.p.thread.keep_bridge()
	await bot.frames(2)
	if not QuestBook.has_bridge("BR_H_CANAL") or bot.p.thread.bridge != null:
		return "the bridge was not kept"
	SaveStore.commit("x")
	App.continue_slot(1)
	App.pop_all()
	await bot.frames(5)
	bot.p.place(Data.point("quay", "CANAL_RING_E") + Vector3(1.5, 0.1, 0), PI / 2.0)
	await bot.frames(10)
	var why: String = await bot.walk_path([Data.point("quay", "CANAL_RING_W") + Vector3(-2, 0, 0)])
	bot.stop()
	return why


func test_signal_link_works_once() -> String:
	await _at_canal()
	var o: Vector3 = bot.p.global_position + Vector3(0, 0, -30)
	bot.p.place(o + Vector3(0, 0.1, 0), 0.0)
	_ring("O", o, "signal", ["A"]).is_source = true
	_ring("A", o + Vector3(0, 0, -10), "signal", ["O"])
	var got: Array = []
	var note: Callable = func(id: String) -> void: got.append(id)
	Events.pulse_returned.connect(note)
	await bot.frames(3)
	await bot.tap("thread")
	await bot.seconds(0.5)
	bot.p.thread.link_from("O").send()
	await bot.seconds(1.2)
	var after: bool = bot.p.thread.link_from("O") == null
	Events.pulse_returned.disconnect(note)
	bot.stop()
	return "" if got == ["A"] and after else "pulses %s, link gone %s" % [got, after]


func test_empty_ring_keeps_input_free() -> String:
	await bot.start("thread", ["Q_00"], Data.point("quay", "SPAWN"))
	await bot.tap("thread")
	await bot.tap("step")
	await bot.frames(4)
	var air: bool = bot.p.state == Player.State.AIR
	bot.stop()
	return "" if air else "Thread with no target blocked the next input"
