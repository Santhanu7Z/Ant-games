extends Node
## A controller works by pressing the keys it stands for, so every screen has
## one set of rules. What a button means depends on what is on the screen. While
## a controller is in use, the keys drawn on the screen show its buttons.
const Look = preload("res://src/ui/look.gd")
const DEAD := 0.2
const REPEAT_FIRST := 0.36
const REPEAT := 0.13

const BUTTONS := {
	"explore": {JOY_BUTTON_RIGHT_STICK: KEY_B, JOY_BUTTON_A: KEY_SPACE, JOY_BUTTON_B: KEY_Q, JOY_BUTTON_X: KEY_F, JOY_BUTTON_Y: KEY_E, JOY_BUTTON_LEFT_SHOULDER: KEY_R, JOY_BUTTON_RIGHT_SHOULDER: KEY_G,
		JOY_BUTTON_BACK: KEY_J, JOY_BUTTON_START: KEY_ESCAPE},
	"race": {JOY_BUTTON_START: KEY_ESCAPE},
	"menu": {JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_START: KEY_ESCAPE, JOY_BUTTON_BACK: KEY_ESCAPE},
	"talk": {JOY_BUTTON_B: KEY_BACKSPACE, JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_START: KEY_ESCAPE},
	"bench": {JOY_BUTTON_RIGHT_STICK: KEY_V, JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_X: KEY_T, JOY_BUTTON_Y: KEY_B, JOY_BUTTON_LEFT_STICK: KEY_H,
		JOY_BUTTON_LEFT_SHOULDER: KEY_PAGEUP, JOY_BUTTON_RIGHT_SHOULDER: KEY_PAGEDOWN, JOY_BUTTON_START: KEY_ESCAPE},
	"bench_part": {JOY_BUTTON_RIGHT_STICK: KEY_V, JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_B: KEY_X, JOY_BUTTON_X: KEY_T, JOY_BUTTON_Y: KEY_B, JOY_BUTTON_LEFT_STICK: KEY_H,
		JOY_BUTTON_LEFT_SHOULDER: KEY_Q, JOY_BUTTON_RIGHT_SHOULDER: KEY_E, JOY_BUTTON_START: KEY_ESCAPE},
}
const TRIGGERS := {
	"bench": {JOY_AXIS_TRIGGER_RIGHT: KEY_TAB, JOY_AXIS_TRIGGER_LEFT: KEY_Z},
	"bench_part": {JOY_AXIS_TRIGGER_RIGHT: KEY_TAB, JOY_AXIS_TRIGGER_LEFT: KEY_Z},
}
const ARROWS := {JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN, JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT}
## What to draw in place of a key. An empty name hides it.
const NAMES := {
	"race": {"F": "B", "Shift": "LB", "Space": "X"},
	"explore": {"B": "R3", "WASD": "LS", "Mouse": "RS", "Shift": "L3", "V": "RT", "X": "LT", "Space": "A", "E": "Y", "R": "LB", "G": "RB", "J": "Back", "Esc": "Start", "F": "X", "Q": "B"},
	"menu": {"E": "A", "J": "B", "W": "\u2191", "S": "\u2193", "Enter": "A", "Esc": "B"},
	"bench": {"V": "R3", "Q": "LB", "E": "RB", "Enter": "A", "X": "B", "Tab": "RT", "Esc": "B", "A": "RS", "D": "", "T": "X", "B": "Y", "H": "L3", "Z": "LT"},
}

var world: Node3D
var in_use: bool = false
var _down: Dictionary = {}   # what is held on the controller -> the key it pressed
var _way: int = 0
var _repeat: float = 0.0

func setup(new_world: Node3D) -> void:
	world = new_world
	process_mode = Node.PROCESS_MODE_ALWAYS

## Which set of rules is on the screen now.
func place() -> String:
	if world.state == "games" or world.menus.atlas.visible:
		return "menu"
	if world.state == "event" and not world.hud.pause.visible and not world.hud.journal.visible:
		if world.board.canals != null and world.board.canals.page != "race":
			return "menu"
		return "race"
	if world.state == "intro" or world.hud.pause.visible or world.hud.journal.visible or world.hud.result.visible:
		return "menu"
	if world.story.talking() or world.story.camera.grid_index >= 0:
		return "talk"
	if world.state == "build":
		return "bench" if world.workshop.held.is_empty() and world.workshop.chosen == "" else "bench_part"
	return "race" if world.state == "race" else "explore"

func _input(event: InputEvent) -> void:
	# Native focus navigation owns the save browser. Avoid sending a second A/B.
	if world.menus.browser != null and event is InputEventJoypadButton and event.pressed:
		return
	if event is InputEventJoypadButton:
		in_use = true
		var id := "b%d" % event.button_index
		if event.pressed:
			var here := place()
			var key: int = BUTTONS[here].get(event.button_index, 0)
			if here != "race" and ARROWS.has(event.button_index):
				key = ARROWS[event.button_index]
			if here == "explore" and _native() and key in [KEY_SPACE, KEY_Q, KEY_F]:
				key = 0
			_press(id, key)
		else:
			_release(id)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.35:
		in_use = true
	elif (event is InputEventKey and not event.has_meta("pad")) or event is InputEventMouseButton:
		in_use = false

func _press(id: String, key: int) -> void:
	if key != 0 and not _down.has(id):
		_down[id] = key
		_send(key, true)

func _release(id: String) -> void:
	if _down.has(id):
		_send(_down[id], false)
		_down.erase(id)

func _send(key: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key as Key
	event.physical_keycode = key as Key
	event.pressed = pressed
	event.set_meta("pad", true)
	Input.parse_input_event(event)

func _process(delta: float) -> void:
	if in_use:
		var here := place()
		steer(here, _stick(JOY_AXIS_LEFT_X), _stick(JOY_AXIS_RIGHT_X), delta)
		for axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			if Input.get_joy_axis(0, axis) > 0.4:
				_press("t%d" % axis, int(TRIGGERS.get(here, {}).get(axis, 0)))
			else:
				_release("t%d" % axis)
	_draw_names()

func _stick(axis: int) -> Vector2:
	var at := Vector2(Input.get_joy_axis(0, axis as JoyAxis), Input.get_joy_axis(0, (axis + 1) as JoyAxis))
	return at.normalized() * clampf((at.length() - DEAD) / (0.95 - DEAD), 0.0, 1.0) if at.length() > DEAD else Vector2.ZERO

## Player reads the sticks, jump, dodge and strike by itself once it has its own actions.
func _native() -> bool:
	return InputMap.has_action(&"dodge")

## The left stick walks or moves the choice; the right one looks around.
func steer(here: String, left: Vector2, right: Vector2, delta: float) -> void:
	var walking := here == "explore"
	if not _native():
		for way in [["left", -left.x, KEY_A], ["right", left.x, KEY_D], ["up", -left.y, KEY_W], ["down", left.y, KEY_S]]:
			if walking and way[1] > 0.35:
				_press(way[0], way[2])
			else:
				_release(way[0])
	if walking and not _native():
		_look(right * delta * 2.6)
	elif here.begins_with("bench"):
		if world.workshop.marine.active:
			world.workshop.marine.preview.rotate_y(right.x * delta * 1.8)
		else:
			world.workshop.camera.orbit(right * delta)
	_step(Vector2.ZERO if walking or here == "race" else left, delta)

func _look(by: Vector2) -> void:
	var pip = world.pip
	if pip.can_move:
		pip.yaw -= by.x
		pip.pitch = clampf(pip.pitch - by.y * 0.7, -0.95, 0.28)
		pip.pivot.rotation.y = pip.yaw
		pip.pitch_pivot.rotation.x = pip.pitch

## A stick held over steps through a list, faster after the first step.
func _step(left: Vector2, delta: float) -> void:
	var way := 0
	if left.length() > 0.5:
		way = (KEY_RIGHT if left.x > 0 else KEY_LEFT) if absf(left.x) > absf(left.y) else (KEY_DOWN if left.y > 0 else KEY_UP)
	_repeat -= delta
	if way != 0 and (way != _way or _repeat <= 0.0):
		_repeat = REPEAT_FIRST if way != _way else REPEAT
		_send(way, true)
		_send(way, false)
	_way = way

func _draw_names() -> void:
	for face in get_tree().get_nodes_in_group("keys"):
		var text: String = face.get_meta("key")
		if in_use:
			var where: String = face.get_meta("place", "menu")
			text = NAMES[where].get(text, text)
		if face.get_meta("shown", "") != text:
			Look.set_key(face, text)
