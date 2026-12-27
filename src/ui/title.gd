extends Control
## The main menu: New Game plays the opening, Load Game lists the saves.
const World = preload("res://src/world.gd")
const Saves = preload("res://src/saves.gd")
const Look = preload("res://src/ui/look.gd")
const Backdrop = preload("res://src/ui/backdrop.gd")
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
	add_child(Backdrop.new())
	main_column = _column("Ant Games")
	var column := main_column
	new_button = button(column, "New Game", _new_game)
	load_button = button(column, "Load Game", _show_saves)
	load_button.disabled = not has_save
	button(column, "Quit", func(): get_tree().quit())
	(load_button if has_save else new_button).grab_focus()

## The left-hand column: crest, name, a stitched rule, then the choices.
func _column(title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	column.anchor_left = 0.065
	column.anchor_right = 0.065
	column.anchor_top = 0.0
	column.anchor_bottom = 1.0
	column.offset_right = 360.0
	var crest := Look.picture(column, "crest_leafcutter", 76.0)
	crest.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var heading := Look.label(column, Look.serif(800), 68 if title == "Ant Games" else 48, Look.CREAM, true)
	heading.text = title
	var rule := Look.picture(column, "divider", 340.0)
	rule.modulate = Color(1.6, 1.4, 0.9)
	rule.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	column.add_child(gap)
	return column

func _show_saves() -> void:
	main_column.hide()
	save_column = _column("Load Game")
	var first: Button = null
	for save in saves:
		var made := button(save_column, save.text, _load.bind(save.path), 46.0)
		first = first if first != null else made
	button(save_column, "Back", _close_saves, 46.0)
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

## A strip of stitched hide; the chosen one is dyed gold.
static func button(parent: Node, text: String, action: Callable, height: float = 60.0) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(360, height)
	result.add_theme_font_override("font", Look.sans(true))
	result.add_theme_font_size_override("font_size", 25 if height >= 50.0 else 20)
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		result.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var hide := TextureRect.new()
	hide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hide.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide.mouse_filter = MOUSE_FILTER_IGNORE
	hide.texture = Look.art("scrap")
	hide.show_behind_parent = true
	result.add_child(hide)
	hide.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dress := func():
		var chosen := not result.disabled and (result.has_focus() or result.is_hovered())
		# The same piece of hide, dyed gold when chosen and faded when unusable.
		var dye := Color(2.3, 1.95, 0.95) if chosen else Color.WHITE
		hide.modulate = Color(0.6, 0.6, 0.6, 0.65) if result.disabled else dye
		var ink: Color = Color.WHITE if chosen else Look.CREAM
		for colour in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			result.add_theme_color_override(colour, ink)
		result.add_theme_color_override("font_disabled_color", Color(Look.CREAM, 0.45))
		# Light lettering with a dark edge reads on both the gold weave and the plain hide.
		result.add_theme_color_override("font_outline_color", Color(0.16, 0.07, 0.02, 0.95))
		result.add_theme_constant_override("outline_size", 7 if chosen else 3)
	# draw fires on every change of focus, hover and disabled.
	result.draw.connect(func():
		var key := [result.disabled, result.has_focus(), result.is_hovered()]
		if not result.has_meta("dressed") or result.get_meta("dressed") != key:
			result.set_meta("dressed", key)
			dress.call_deferred())
	dress.call()
	result.mouse_entered.connect(func():
		if not result.disabled and result.is_inside_tree():
			result.grab_focus())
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
