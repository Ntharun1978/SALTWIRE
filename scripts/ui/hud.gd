extends CanvasLayer
## Holds the play interface: status, touch controls, dialogue, captions, notes and big moments.

var status: Control
var touch: Control
var talk: Control
var notes: Control
var moments: Control


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	status = _add(preload("res://scripts/ui/hud_status.gd").new())
	touch = _add(preload("res://scripts/ui/touch_view.gd").new())
	moments = _add(preload("res://scripts/ui/hud_moments.gd").new())
	talk = _add(preload("res://scripts/ui/dialogue_panel.gd").new())
	notes = _add(preload("res://scripts/ui/hud_notes.gd").new())


func _add(c: Control) -> Control:
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	return c


func _process(_delta: float) -> void:
	var photo: bool = App.world != null and App.world.photo_mode
	var clear: bool = App.stack.is_empty()
	var free: bool = clear and not Dialogue.is_blocking() and not Travel.moving and not photo
	status.visible = free
	touch.visible = free
	moments.visible = free
	talk.visible = clear and Dialogue.is_blocking()
	notes.visible = clear and not photo
	notes.slot = _notes_slot()
	notes.floor_y = _notes_floor() if notes.slot == Vector2.ZERO else notes.size.y - 10.0
	status.corner.crowded = moments.is_showing()
	status.controls = touch.logic.layout if App.router.mode == "touch" else {}
	status.compass.crowded = moments.is_showing() or notes.top_y < 48.0 + Ui.px(13) + Ui.px(17) * 2.4


func _notes_slot() -> Vector2:
	## The free strip at the bottom of the screen in a fight, when it is wide enough for words.
	if App.world == null or not touch.visible or App.router.mode != "touch" or not (App.world.in_combat() or App.world.boss != null):
		return Vector2.ZERO
	var stick: Dictionary = touch.logic.layout["move"]
	var near: Dictionary = touch.logic.layout["dodge" if touch.logic.hidden.get("swap", false) else "swap"]
	var a: Dictionary = stick if stick["centre"].x < near["centre"].x else near
	var b: Dictionary = near if a == stick else stick
	var free: Vector2 = Vector2(a["centre"].x + a["diameter"] / 2.0 + 8.0, b["centre"].x - b["diameter"] / 2.0 - 8.0)
	return free if free.y - free.x > 210.0 else Vector2.ZERO


func _notes_floor() -> float:
	## Notes stay above the speech strip, and above the weapon button when it is on screen.
	if talk.visible:
		return talk.top_edge() - 8.0
	var y: float = notes.size.y - 14.0
	if touch.visible and App.router.mode == "touch" and not touch.logic.hidden.get("swap", false):
		var c: Dictionary = touch.logic.layout["swap"]
		y = minf(y, c["centre"].y - c["diameter"] / 2.0 - 8.0)
	return y
