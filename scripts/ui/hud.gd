extends CanvasLayer
## Holds the play interface: status, touch controls, dialogue, captions and notes.

var status: Control
var touch: Control
var talk: Control
var notes: Control


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	status = _add(preload("res://scripts/ui/hud_status.gd").new())
	touch = _add(preload("res://scripts/ui/touch_view.gd").new())
	notes = _add(preload("res://scripts/ui/hud_notes.gd").new())
	talk = _add(preload("res://scripts/ui/dialogue_panel.gd").new())


func _add(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	return c


func _process(_delta: float) -> void:
	var photo: bool = App.world != null and App.world.photo_mode
	var clear: bool = App.stack.is_empty()
	var free: bool = clear and not Dialogue.is_blocking() and not Travel.moving and not photo
	status.visible = free
	touch.visible = free
	talk.visible = clear and Dialogue.is_blocking()
	notes.visible = clear and not photo
