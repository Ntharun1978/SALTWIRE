extends Node

var bot: TestBot = TestBot.new()


func _ready() -> void:
	add_child(bot)


func test_talking_is_safe_framed_and_not_frozen() -> String:
	await bot.start("film", ["Q_00"], Data.point("rainroot", "JAYA") + Vector3(1.2, 0.1, -1.2))
	Dialogue.request("SA1_START")
	await bot.frames(4)
	Input.action_press("move_up")
	Input.action_press("strike")
	var from: Vector3 = bot.p.global_position
	await bot.frames(60)
	var shot: bool = not bot.p.camera.shot.is_empty()
	var still: bool = Geo.flat_distance(from, bot.p.global_position) < 0.3 and bot.p.state == Player.State.GROUND
	var safe: bool = not bot.p.combat.hurt("heavy") and bot.p.health == 100.0
	var alive: bool = not get_tree().paused
	bot.release()
	await bot.talk()
	await bot.frames(4)
	var over: bool = bot.p.camera.shot.is_empty() and bot.p.combat.hurt("light")
	bot.stop()
	return "" if shot and still and safe and alive and over else "shot %s still %s safe %s alive %s over %s" % [shot, still, safe, alive, over]
