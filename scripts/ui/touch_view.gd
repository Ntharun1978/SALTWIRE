extends Control
## Draws the touch controls and feeds fingers to TouchLogic.

const LABELS: Array[String] = ["strike", "dodge", "thread", "step", "heal", "swap"]
## Uses after which a fighting button no longer needs its word.
const TEACH: int = 12

var logic: TouchLogic = TouchLogic.new()
var _press: Dictionary = {}
var _uses: Dictionary = {}
var _calm: float = 0.0
var _rest: float = 0.0
var _last: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_rebuild()
	resized.connect(_rebuild)
	Events.settings_changed.connect(func(_k: String) -> void: _rebuild())
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			logic.cancel_all())


func _rebuild() -> void:
	logic.cancel_all()
	logic.rebuild(get_viewport_rect().size, App.safe_rect())
	_last = []


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		logic.cancel_all()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _on_top_buttons(event.position):
				return
			var role: String = logic.press(event.index, event.position)
			if role in LABELS and Settings.get_value("haptics"):
				Input.vibrate_handheld(12)
		else:
			logic.release(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag:
		logic.drag(event.index, event.position)


func _on_top_buttons(p: Vector2) -> bool:
	var s: Rect2 = App.safe_rect()
	return p.y < 60.0 and p.x > s.end.x - 112.0


func _process(delta: float) -> void:
	var player: Node = App.world.player if App.world != null else null
	if player == null:
		return
	var at_sea: bool = player.skiff != null
	logic.hidden["heal"] = not player.show_heal()
	logic.hidden["swap"] = at_sea or player.combat.owned().size() < 2
	logic.hidden["thread"] = at_sea
	for id: String in LABELS:
		var down: float = 1.0 if Input.is_action_pressed(id) else 0.0
		_press[id] = move_toward(_press.get(id, 0.0), down, delta * (14.0 if down > 0.0 else 7.0))
		if Input.is_action_just_pressed(id):
			_uses[id] = _uses.get(id, 0) + 1
	var busy: bool = player.world.in_combat() or at_sea or _press["strike"] > 0.0 or _press["dodge"] > 0.0
	_calm = 0.0 if busy else _calm + delta
	_rest = move_toward(_rest, 1.0 if _calm > 6.0 and not Ui.strong() else 0.0, delta * 1.5)
	var now: Array = _state(player)
	if now != _last:
		_last = now
		queue_redraw()


func _state(player: Node) -> Array:
	## Everything the picture depends on. The controls are redrawn only when this changes.
	var out: Array = [App.router.mode, logic.stick, logic.stick_centre, snappedf(_rest, 0.05), player.flasks, snappedf(player.dodge_charge, 0.05), player.combat.weapon(), size, Ui.strong()]
	for id: String in LABELS:
		out.append_array([snappedf(_press[id], 0.05), logic.hidden.get(id, false), player.label_for(id), player.is_action_live(id), _uses.get(id, 0) > TEACH])
	return out


func _draw() -> void:
	if App.world == null or App.world.player == null:
		return
	var player: Node = App.world.player
	if App.router.mode != "touch":
		_draw_keys(player)
		return
	var a: float = Settings.get_value("button_opacity")
	var said: Array[Array] = []
	TouchPaint.stick(self, logic.stick_centre, logic.layout["move"]["diameter"] / 2.0, logic.stick, a)
	for id: String in LABELS:
		if logic.hidden.get(id, false):
			continue
		var c: Dictionary = logic.layout[id]
		var text: String = player.label_for(id)
		var live: bool = player.is_action_live(id)
		var look: float = a
		if id in ["strike", "dodge", "swap"]:
			# The fighting hand steps back on a quiet walk. It returns at the first touch.
			look *= lerpf(1.0, 0.55, _rest)
		elif id == "step" and text == "":
			look *= 0.5
		# Strike, Dodge and Drink lose their words once the player has used them a few times.
		var words: String = "" if id in ["strike", "dodge", "heal"] and _uses.get(id, 0) > TEACH else text
		TouchPaint.face(self, c["centre"], c["diameter"] / 2.0, _icon(id, player), words != "", look, _press.get(id, 0.0), live, id == "strike")
		said.append([c["centre"], c["diameter"] / 2.0, words, look, _press.get(id, 0.0)])
		match id:
			"dodge": TouchPaint.charge(self, c["centre"], c["diameter"] / 2.0, player.dodge_charge / player.max_dodges(), look)
			"heal": TouchPaint.badge(self, c["centre"] + Vector2(0.72, -0.72) * c["diameter"] / 2.0, str(player.flasks), look)
	for edge: bool in [true, false]:
		for s: Array in said:
			TouchPaint.words(self, s[0], s[1], s[2], s[3], s[4], edge)


func _icon(id: String, player: Node) -> String:
	match id:
		"strike": return "sail" if player.skiff != null else str(player.combat.weapon())
		"dodge": return "brake" if player.skiff != null else "dodge"
		"swap": return "swap"
		"step": return TouchPaint.step_icon(player)
	return id


func _draw_keys(player: Node) -> void:
	## Away from touch only what Step and Thread would do right now is shown, with its key.
	var y: float = size.y - 26.0
	var right: float = App.safe_rect().end.x if not Settings.get_value("left_handed") else App.safe_rect().position.x + 200.0
	for id: String in ["step", "thread"]:
		var text: String = player.label_for(id)
		if text == "" or logic.hidden.get(id, false) or not (player.is_action_live(id) or (id == "step" and text != Data.text("step_jump"))):
			continue
		TouchPaint.key_hint(self, Vector2(right, y), TouchPaint.key_name(id), text, TouchPaint.step_icon(player) if id == "step" else id)
		y -= 44.0
