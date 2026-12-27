extends SceneTree
## Frames of the main menu and Game Over: godot --path . --script tests/shots_menu.gd
## Writes build/menu/*.png. Saves are made up; nothing is read or written.
const Title = preload("res://src/ui/title.gd")
const GameOver = preload("res://src/ui/game_over.gd")

func _initialize() -> void:
	run.call_deferred()

func _shot(name: String) -> void:
	for i in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/menu"))
	root.get_texture().get_image().save_png("res://build/menu/%s.png" % name)
	print("SHOT: ", name)

func _menu(saves: Array):
	var menu = load("res://menu.tscn").instantiate()
	root.add_child(menu)
	for child in menu.get_children():
		child.free()
	menu.saves = saves
	menu.has_save = not saves.is_empty()
	menu._build()
	return menu

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var saves := [{"path": "", "name": "Latest save", "land": 3}]
	for i in range(4, 0, -1):
		saves.append({"path": "", "name": "Before race %d" % i, "land": 1 if i == 2 else 3})
	var menu = _menu([])
	await _shot("new")
	menu.free()
	menu = _menu(saves)
	await _shot("saves")
	menu.new_button.grab_focus()
	menu._new_game()
	await _shot("start_over")
	menu._show_saves()
	await _shot("load")
	menu._close_saves()
	menu._show_settings()
	await _shot("settings")
	menu._close_settings()
	root.size = Vector2i(2560, 1080)
	await _shot("wide")
	menu.free()
	var over := GameOver.new()
	root.add_child(over)
	await _shot("over_wide")
	root.size = Vector2i(1920, 1080)
	await _shot("over")
	quit()
