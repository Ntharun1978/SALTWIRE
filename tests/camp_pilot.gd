class_name CampPilot
extends RefCounted
## Frees a camp of Scanners and Knots through the real buttons.

var bot: TestBot


func _init(b: TestBot) -> void:
	bot = b


func play(limit: float) -> bool:
	for i: int in int(limit * 60.0):
		await bot.frames(1)
		await bot.talk()
		var foe: Creature = _pick()
		if foe == null:
			bot.release()
			return true
		if bot.p.state == Player.State.DOWN:
			break
		_think(foe)
	bot.release()
	return false


func _pick() -> Creature:
	var best: Creature = null
	for c: Creature in App.world.fights.creatures:
		if c.is_released():
			continue
		var cost: float = Geo.flat_distance(c.global_position, bot.p.global_position) - (12.0 if c.state == Creature.State.EXPOSED else 0.0)
		if best == null or cost < Geo.flat_distance(best.global_position, bot.p.global_position) - (12.0 if best.state == Creature.State.EXPOSED else 0.0):
			best = c
	return best


func _think(c: Creature) -> void:
	var p: Player = bot.p
	var to: Vector3 = Geo.flat(c.global_position - p.global_position)
	Input.action_release("dodge")
	Input.action_release("heal")
	if p.health < 45.0 and p.flasks > 0:
		Input.action_press("heal")
	for s: Creature in App.world.fights.creatures:
		if s is Scanner and s.state in [Creature.State.TELL, Creature.State.ACT] and Geo.flat_distance(s.global_position, p.global_position) < 11.0:
			# Out of the drawn fan the short way: under the ray, and round behind it.
			Input.action_release("strike")
			var gap: Vector3 = Geo.flat(p.global_position - s.global_position)
			if gap.length() > 2.0:
				bot.steer(-gap)
			else:
				bot.steer(-s._dir)
			return
	if c.state == Creature.State.EXPOSED:
		if to.length() > 1.9:
			Input.action_release("strike")
			bot.steer(to)
		else:
			bot.halt()
			Input.action_press("strike")
		return
	Input.action_release("strike")
	if c is Knot and c.state == Creature.State.TELL and to.length() < 5.0:
		bot.steer(-to)
		if c.time > c.tell_length() - 0.15:
			Input.action_press("dodge")
	elif to.length() > 5.5:
		bot.steer(to)
	else:
		bot.halt()
