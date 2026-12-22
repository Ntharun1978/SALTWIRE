class_name Pace
extends Node
## Watches the frame rate on a phone. If the picture stays slow it lowers the detail once and says so.

const WINDOW_S: float = 6.0
const SLOW_WINDOWS: int = 3
## Below this share of the wanted rate a window counts as slow.
const SLOW: float = 0.85

var _time: float = 0.0
var _frames: int = 0
var _slow: int = 0


func _process(delta: float) -> void:
	watch(delta)


func watch(delta: float) -> void:
	_time += delta
	_frames += 1
	if _time < WINDOW_S:
		return
	_slow = _slow + 1 if _frames / _time < Engine.max_fps * SLOW else 0
	_time = 0.0
	_frames = 0
	if _slow >= SLOW_WINDOWS and Settings.get_value("rich_detail"):
		_slow = 0
		Settings.set_value("rich_detail", false)
		Events.toast.emit(Data.text("detail_lowered"))
