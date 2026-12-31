extends Node
## F11 or Alt and Enter: full screen on or off, on the menu, while loading and in the game.
const Settings = preload("res://src/ui/settings.gd")

static func watch(tree: SceneTree) -> void:
	if tree.root.has_node("WindowKey"):
		return
	var node := new()
	node.name = "WindowKey"
	node.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(node)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_F11 or (event.alt_pressed and event.keycode == KEY_ENTER)):
		get_viewport().set_input_as_handled()
		Settings.set_fullscreen(not Settings.fullscreen())
		var settings := Settings.new()       # remembered for the next start
		settings.load_settings()
		settings.save_settings()
