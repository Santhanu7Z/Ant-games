extends Control
## The main menu: New Game plays the opening, Load Game lists the saves.
const Driver = preload("res://src/driver.gd")
const World = preload("res://src/world.gd")
const Saves = preload("res://src/saves.gd")
const Look = preload("res://src/ui/look.gd")
const Backdrop = preload("res://src/ui/backdrop.gd")
const Audio = preload("res://src/audio/audio.gd")
const GAME := "res://world.tscn"
const PauseMenu = preload("res://src/ui/pause_menu.gd")
const Settings = preload("res://src/ui/settings.gd")
const Loading = preload("res://src/ui/loading.gd")
const WIDTH := 440.0
const LEFT := 0.065
const WARNING := "Your saved colony and its race saves will be lost."

## A controller's buttons in the settings, as the keys they stand for.
const PAD := {JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN, JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT, JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_B: KEY_ESCAPE}

var new_button: Button
var load_button: Button
var settings_button: Button
var warning: TextureRect
var has_save: bool = false
var saves: Array = []
var main_column: VBoxContainer
var save_column: VBoxContainer
var panel: Control
var settings := Settings.new()
var _confirming: bool = false
## Set by tests/shots_ui.gd to see the menu with the saves it chooses.
var staged: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var args := OS.get_cmdline_user_args()
	# Test runs, smoke runs and the opening capture go straight to the game.
	if not staged:
		if "--skip-intro" in args or "--ant-game-test" in args:
			enter.call_deferred("")
			return
		if Driver.hand_over():
			get_tree().quit()
			return
		if OS.has_feature("movie"):
			enter.call_deferred("new")
			return
		saves = Saves.listed()
		settings.load_settings()
		settings.apply(null, null, null)
		Settings.set_fullscreen(settings.values.fullscreen)
		preload("res://src/ui/window_key.gd").watch(get_tree())
	has_save = not saves.is_empty()
	# A window wider than 16:9 is filled: the picture crops, the column stays put.
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_build()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.music(&"explore")

func _exit_tree() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

func _build() -> void:
	add_child(Backdrop.new())
	main_column = _column("sign_title")
	var column := main_column
	# A place kept for the slip that says what starting over costs, so that
	# nothing moves when it appears.
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(WIDTH, 60)
	column.add_child(slot)
	warning = Look.picture(slot, "slip", WIDTH)
	var cost := Look.label(warning, Look.sans(true), 19, Color("#7a1f0e"))
	cost.text = WARNING
	Look.put(cost, 0, 0, WIDTH, 59)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warning.hide()
	new_button = button(column, "New Game", _new_game, 60.0, WIDTH)
	load_button = button(column, "Load Game", _show_saves, 60.0, WIDTH)
	load_button.disabled = not has_save
	settings_button = button(column, "Settings", _show_settings, 60.0, WIDTH)
	button(column, "Quit", func(): get_tree().quit(), 60.0, WIDTH)
	new_button.focus_exited.connect(_unconfirm)
	(load_button if has_save else new_button).grab_focus()

## The left-hand column: the sign, a stitched rule, then the choices, all one width.
func _column(sign_art: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	column.anchor_left = LEFT
	column.anchor_right = LEFT
	column.anchor_top = 0.0
	column.anchor_bottom = 1.0
	column.offset_right = WIDTH
	Look.picture(column, sign_art, WIDTH)
	var rule := Look.picture(column, "divider", WIDTH)
	rule.modulate = Color(1.6, 1.4, 0.9)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	column.add_child(gap)
	return column

func _show_saves() -> void:
	main_column.hide()
	save_column = _column("sign_load")
	save_column.add_theme_constant_override("separation", 6)
	var first: Button = null
	for save in saves:
		var made := _save_row(save_column, save.name, save.land)
		made.pressed.connect(_load.bind(save.path))
		first = first if first != null else made
	# Back is its own thing: apart from the saves and shorter.
	var gap := Control.new()
	gap.custom_minimum_size.y = 2
	save_column.add_child(gap)
	var back := button(save_column, "Back", _close_saves, 56.0, 220.0, "back_strip")
	back.size_flags_horizontal = SIZE_SHRINK_BEGIN
	first.grab_focus()

## One save on a low strip: its name at the left, the colony's plots at the right.
func _save_row(parent: Node, text: String, held: int) -> Button:
	var row := button(parent, "", func(): pass, 64.0, WIDTH, "row_strip")
	var title := Look.label(row, Look.sans(true), 21, Look.CREAM)
	title.name = "Name"
	Look.put(title, 28, 16, 170, 30)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = text
	for i in 10:
		# A felt clover for a plot held; its stitched outline for one lost.
		var clover := Look.picture(row, "plot_felt" if i < held else "plot_gone", 23.0)
		clover.position = Vector2(WIDTH - 20.0 - (10 - i) * 22.0, 18)
	row.tooltip_text = ""
	return row

func _close_saves() -> void:
	save_column.queue_free()
	save_column = null
	main_column.show()
	new_button.grab_focus()

func _show_settings() -> void:
	main_column.hide()
	panel = PauseMenu.new()
	panel.on_menu = true
	panel.settings = settings
	panel.show_quality = true
	add_child(panel)
	panel.build()
	panel.resumed.connect(_close_settings)
	if not settings.changed.is_connected(_apply_settings):
		settings.changed.connect(_apply_settings)
	panel.open()

func _apply_settings() -> void:
	settings.apply(null, null, null)

func _close_settings() -> void:
	if not staged:
		settings.save_settings()
	panel.queue_free()
	panel = null
	main_column.show()
	settings_button.grab_focus()

func _load(path: String) -> void:
	World.load_path = path
	enter("load")

func _unhandled_input(event: InputEvent) -> void:
	if panel != null:
		if event is InputEventKey and event.pressed and not event.echo:
			panel.handle_key(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
			get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton and event.pressed and PAD.has(event.button_index):
			panel.handle_key(PAD[event.button_index])
			get_viewport().set_input_as_handled()
	elif save_column != null and event.is_action_pressed("ui_cancel"):
		_close_saves()
	elif _confirming and event.is_action_pressed("ui_cancel"):
		_unconfirm()

## A strip of stitched hide; the chosen one is dyed gold. A button marked
## "warn" is dyed madder instead: pressing it loses something.
static func button(parent: Node, text: String, action: Callable, height: float = 60.0, width: float = 360.0, piece: String = "menu_strip") -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(width, height)
	result.add_theme_font_override("font", Look.sans(true))
	result.add_theme_font_size_override("font_size", 25 if height >= 50.0 else 21)
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		result.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var hide := TextureRect.new()
	hide.name = "Hide"
	hide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hide.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide.mouse_filter = MOUSE_FILTER_IGNORE
	hide.texture = Look.art(piece)
	hide.show_behind_parent = true
	result.add_child(hide)
	hide.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dress := func():
		var warn := result.has_meta("warn") and bool(result.get_meta("warn"))
		var chosen := not warn and not result.disabled and (result.has_focus() or result.is_hovered())
		hide.texture = Look.art(piece + "_red" if warn else (piece + "_gold" if chosen else piece))
		hide.modulate = Color(0.6, 0.6, 0.6, 0.65) if result.disabled else Color.WHITE
		var ink: Color = Look.INK if chosen else Look.CREAM
		for colour in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			result.add_theme_color_override(colour, ink)
		result.add_theme_color_override("font_disabled_color", Color(Look.CREAM, 0.45))
		var title := result.get_node_or_null("Name")
		if title != null:
			title.add_theme_color_override("font_color", ink)
	# draw fires on every change of focus, hover and disabled.
	result.draw.connect(func():
		var key := [result.disabled, result.has_focus(), result.is_hovered(), result.get_meta("warn", false)]
		if not result.has_meta("dressed") or result.get_meta("dressed") != key:
			result.set_meta("dressed", key)
			dress.call_deferred())
	dress.call_deferred()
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
		new_button.set_meta("warn", true)
		new_button.queue_redraw()
		warning.show()
		return
	_unconfirm()
	main_column.hide()
	save_column = _column("sign_title")
	for level in World.Games.LEVELS.size():
		var choice := button(save_column, "Difficulty   ·   " + World.Games.LEVELS[level], _choose.bind(level), 60.0, WIDTH)
		if level == 1:
			choice.grab_focus()
	button(save_column, "Back", _close_saves, 56.0, 220.0, "back_strip")

func _choose(level: int) -> void:
	World.initial_difficulty = level
	enter("new")

func _unconfirm() -> void:
	if not _confirming:
		return
	_confirming = false
	new_button.text = "New Game"
	new_button.set_meta("warn", false)
	new_button.queue_redraw()
	warning.hide()

func enter(mode: String) -> void:
	World.boot = mode
	if mode == "" or OS.has_feature("movie") or DisplayServer.get_name() == "headless":
		get_tree().change_scene_to_file(GAME)
	else:
		Loading.enter(get_tree(), GAME)
