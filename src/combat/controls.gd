extends RefCounted
## Registers the player's InputMap actions in code, for keyboard, mouse and gamepad.

const KEYS := {
	&"heavy": [KEY_V], &"brace": [KEY_X],
	&"move_left": [KEY_A, KEY_LEFT], &"move_right": [KEY_D, KEY_RIGHT],
	&"move_forward": [KEY_W, KEY_UP], &"move_back": [KEY_S, KEY_DOWN],
	&"sprint": [KEY_SHIFT], &"jump": [KEY_SPACE], &"sneak": [KEY_CTRL, KEY_C],
	&"attack": [KEY_F], &"dodge": [KEY_Q], &"interact": [KEY_E], &"lock_on": [KEY_TAB],
	&"lock_prev": [KEY_BRACKETLEFT], &"lock_next": [KEY_BRACKETRIGHT],
	&"look_left": [], &"look_right": [], &"look_up": [], &"look_down": [],
}
const MOUSE := {&"heavy": MOUSE_BUTTON_RIGHT, &"attack": MOUSE_BUTTON_LEFT, &"lock_prev": MOUSE_BUTTON_WHEEL_UP, &"lock_next": MOUSE_BUTTON_WHEEL_DOWN}
const PAD := {
	&"jump": JOY_BUTTON_A, &"dodge": JOY_BUTTON_B, &"attack": JOY_BUTTON_X, &"interact": JOY_BUTTON_Y,
	&"sprint": JOY_BUTTON_LEFT_STICK, &"sneak": JOY_BUTTON_LEFT_SHOULDER, &"lock_on": JOY_BUTTON_RIGHT_STICK,
}
const AXES := {
	&"heavy": [JOY_AXIS_TRIGGER_RIGHT, 1.0], &"brace": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	&"move_left": [JOY_AXIS_LEFT_X, -1.0], &"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_forward": [JOY_AXIS_LEFT_Y, -1.0], &"move_back": [JOY_AXIS_LEFT_Y, 1.0],
	&"look_left": [JOY_AXIS_RIGHT_X, -1.0], &"look_right": [JOY_AXIS_RIGHT_X, 1.0],
	&"look_up": [JOY_AXIS_RIGHT_Y, -1.0], &"look_down": [JOY_AXIS_RIGHT_Y, 1.0],
}

static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		if MOUSE.has(action):
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE[action]
			InputMap.action_add_event(action, click)
		if PAD.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = PAD[action]
			InputMap.action_add_event(action, button)
		if AXES.has(action):
			var stick := InputEventJoypadMotion.new()
			stick.axis = AXES[action][0]
			stick.axis_value = AXES[action][1]
			InputMap.action_add_event(action, stick)
