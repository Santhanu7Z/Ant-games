extends Control
## The main menu: New Game plays the opening, Load Game lists the saves.
const World = preload("res://src/world.gd")
const Saves = preload("res://src/saves.gd")
const Look = preload("res://src/ui/look.gd")
const Audio = preload("res://src/audio/audio.gd")
const GAME := "res://world.tscn"

var new_button: Button
var load_button: Button
var has_save: bool = false
var saves: Array = []
var main_column: VBoxContainer
var save_column: VBoxContainer
var _confirming: bool = false

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var args := OS.get_cmdline_user_args()
	# Test runs, smoke runs and the opening capture go straight to the game.
	if "--skip-intro" in args or "--ant-game-test" in args:
		enter.call_deferred("")
		return
	if OS.has_feature("movie"):
		enter.call_deferred("new")
		return
	saves = Saves.listed()
	has_save = not saves.is_empty()
	_build()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.music(&"explore")

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.10, 0.13, 0.05)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	main_column = _column("Ant Games")
	var column := main_column
	new_button = button(column, "New Game", _new_game)
	load_button = button(column, "Load Game", _show_saves)
	load_button.disabled = not has_save
	button(column, "Quit", func(): get_tree().quit())
	(load_button if has_save else new_button).grab_focus()

func _column(title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_CENTER)
	column.grow_horizontal = GROW_DIRECTION_BOTH
	column.grow_vertical = GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var heading := Look.label(column, Look.serif(), 60, Look.CREAM, true)
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return column

func _show_saves() -> void:
	main_column.hide()
	save_column = _column("Load Game")
	var first: Button = null
	for save in saves:
		var made := button(save_column, save.text, _load.bind(save.path))
		first = first if first != null else made
	button(save_column, "Back", _close_saves)
	first.grab_focus()

func _close_saves() -> void:
	save_column.queue_free()
	save_column = null
	main_column.show()
	load_button.grab_focus()

func _load(path: String) -> void:
	World.load_path = path
	enter("load")

func _unhandled_input(event: InputEvent) -> void:
	if save_column != null and event.is_action_pressed("ui_cancel"):
		_close_saves()

static func button(parent: Node, text: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(340, 54)
	result.add_theme_font_override("font", Look.sans(true))
	result.add_theme_font_size_override("font_size", 26)
	result.pressed.connect(action)
	parent.add_child(result)
	return result

## The old save survives until the new game first writes, but ask anyway.
func _new_game() -> void:
	if has_save and not _confirming:
		_confirming = true
		new_button.text = "Start over? Press again"
		return
	enter("new")

func enter(mode: String) -> void:
	World.boot = mode
	get_tree().change_scene_to_file(GAME)
