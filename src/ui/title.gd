extends Control
## The main menu: New Game plays the opening, Load Game restores the save.
const World = preload("res://src/world.gd")
const Campaign = preload("res://src/progress.gd")
const Look = preload("res://src/ui/look.gd")
const Audio = preload("res://src/audio/audio.gd")
const GAME := "res://world.tscn"

var new_button: Button
var load_button: Button
var has_save: bool = false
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
	has_save = saved_game(Campaign.SAVE_PATH)
	_build()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.music(&"explore")

## True when there is a campaign at path that can still be played.
static func saved_game(path: String) -> bool:
	var campaign := Campaign.new()
	return campaign.load_campaign(path) and campaign.land > 0

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.10, 0.13, 0.05)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_CENTER)
	column.grow_horizontal = GROW_DIRECTION_BOTH
	column.grow_vertical = GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	var heading := Look.label(column, Look.serif(), 72, Look.CREAM, true)
	heading.text = "Ant Games"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	new_button = button(column, "New Game", _new_game)
	load_button = button(column, "Load Game", func(): enter("load"))
	load_button.disabled = not has_save
	button(column, "Quit", func(): get_tree().quit())
	(load_button if has_save else new_button).grab_focus()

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
