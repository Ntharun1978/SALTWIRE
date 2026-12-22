class_name InputRouter
extends Node
## Tracks the active input device and turns mouse movement into look.

const MOUSE_DEG_PER_PX: float = 0.18

var mode: String = "keyboard"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mode = "touch" if DisplayServer.is_touchscreen_available() else "keyboard"


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_set_mode("touch")
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		_set_mode("gamepad")
	elif event is InputEventKey or (event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION):
		if not (event is InputEventMouseMotion and event.relative.length() < 2.0):
			_set_mode("keyboard")
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Look.add(event.relative * MOUSE_DEG_PER_PX)


func _set_mode(next: String) -> void:
	if next == mode:
		return
	mode = next
	Events.input_mode_changed.emit(mode)


func set_captured(on: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if on and mode == "keyboard" else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want
