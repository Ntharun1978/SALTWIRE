class_name Interactor
extends Node
## Finds what the Step button would do here, and does it.

var player: Player
var current: Interactable = null
var _call_ready: bool = false


func _physics_process(_delta: float) -> void:
	current = _find() if not Dialogue.is_blocking() else null
	_call_ready = current == null and player.state in [Player.State.GROUND, Player.State.SWIM] and player.world.can_call_skiff() and not player.world.in_combat() \
		and (player.state == Player.State.SWIM or player.idle_time > 1.2)


func _find() -> Interactable:
	if player.state == Player.State.SKIFF:
		return null
	var best: Interactable = null
	var best_score: float = INF
	var fighting: bool = player.world.in_combat()
	for i: Interactable in get_tree().get_nodes_in_group("interact"):
		if i.afloat or not i.is_usable() or (fighting and not i.in_combat):
			continue
		var to: Vector3 = i.global_position - player.global_position
		var d: float = Geo.flat(to).length()
		if d > i.radius or absf(to.y) > i.height:
			continue
		var score: float = d - i.priority * 10.0
		if score < best_score:
			best = i
			best_score = score
	return best


func label() -> String:
	if player.skiff != null:
		return player.skiff.step_label()
	if current != null:
		return Data.text(current.label_key)
	if _call_ready:
		return Data.text("step_call")
	if player.air.label() != "":
		return player.air.label()
	return Data.text("step_jump") if player.state != Player.State.SWIM else ""


func try_step() -> bool:
	if not Input.is_action_just_pressed("step"):
		return false
	if current != null and is_instance_valid(current) and current.is_usable():
		current.use(player)
		return true
	if _call_ready:
		player.world.call_skiff()
		return true
	return false
