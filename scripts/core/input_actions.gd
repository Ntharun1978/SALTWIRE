class_name InputActions
## Registers every action with its keyboard, mouse and gamepad bindings.
## Mouse bindings use device 0, so mouse events that Godot emulates from touch never match them.

const KEYS: Dictionary = {
	"move_left": [KEY_A], "move_right": [KEY_D], "move_up": [KEY_W], "move_down": [KEY_S],
	"dodge": [KEY_SHIFT], "thread": [KEY_E], "step": [KEY_SPACE], "heal": [KEY_Q], "swap": [KEY_R],
	"lock": [KEY_TAB], "chart": [KEY_M], "pause": [KEY_ESCAPE], "strike": [KEY_J], "way": [KEY_F],
	"look_left": [KEY_LEFT], "look_right": [KEY_RIGHT], "look_up": [KEY_UP], "look_down": [KEY_DOWN],
}
const PAD: Dictionary = {
	"strike": JOY_BUTTON_X, "dodge": JOY_BUTTON_B, "thread": JOY_BUTTON_Y, "step": JOY_BUTTON_A,
	"heal": JOY_BUTTON_DPAD_UP, "swap": JOY_BUTTON_DPAD_RIGHT, "lock": JOY_BUTTON_RIGHT_STICK, "chart": JOY_BUTTON_BACK, "way": JOY_BUTTON_DPAD_DOWN, "pause": JOY_BUTTON_START,
}
const AXES: Dictionary = {
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0],
	"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
}
const PLAY: Array[String] = ["strike", "dodge", "thread", "step", "heal", "lock", "swap"]


static func register() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for key: Key in KEYS[action]:
			var k: InputEventKey = InputEventKey.new()
			k.physical_keycode = key
			k.device = -1
			InputMap.action_add_event(action, k)
		if PAD.has(action):
			var b: InputEventJoypadButton = InputEventJoypadButton.new()
			b.button_index = PAD[action]
			b.device = -1
			InputMap.action_add_event(action, b)
		if AXES.has(action):
			var a: InputEventJoypadMotion = InputEventJoypadMotion.new()
			a.axis = AXES[action][0]
			a.axis_value = AXES[action][1]
			a.device = -1
			InputMap.action_add_event(action, a)
	var m: InputEventMouseButton = InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.device = 0
	InputMap.action_add_event("strike", m)


static func release_all() -> void:
	## Clears held inputs on pause, focus loss and scene change.
	for action: String in KEYS:
		Input.action_release(action)
	Look.clear()
