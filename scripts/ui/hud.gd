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
	notes.floor_y = _notes_floor()
	status.compass.crowded = moments.is_showing() or notes.top_y < 48.0 + Ui.px(13) + Ui.px(17) * 2.4


func _notes_floor() -> float:
	## Notes stay above the speech strip, and above the weapon button when it is on screen.
	if talk.visible:
		return talk.top_edge() - 8.0
	var y: float = notes.size.y - 14.0
	if touch.visible and App.router.mode == "touch" and not touch.logic.hidden.get("swap", false):
		var c: Dictionary = touch.logic.layout["swap"]
		y = minf(y, c["centre"].y - c["diameter"] / 2.0 - 8.0)
	return y
