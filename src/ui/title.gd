extends Control
## The main menu: New Game plays the opening, Load Game lists the saves,
## Settings opens the same settings as the pause menu.
const World = preload("res://src/world.gd")
const Saves = preload("res://src/saves.gd")
const Look = preload("res://src/ui/look.gd")
const Backdrop = preload("res://src/ui/backdrop.gd")
const Audio = preload("res://src/audio/audio.gd")
const PauseMenu = preload("res://src/ui/pause_menu.gd")
const Settings = preload("res://src/ui/settings.gd")
## The first column starts here; every strip, title and label lines up with it.
const LEFT := 74.0
const WIDTH := 392.0
const PAD := {JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN, JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT, JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_B: KEY_ESCAPE}
const GAME := "res://world.tscn"

var new_button: Button
var load_button: Button
var has_save: bool = false
var saves: Array = []
var main_column: VBoxContainer
var save_column: VBoxContainer
var settings := Settings.new()
var settings_page
var _warning: Label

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
	settings.load_settings()
	settings.apply(null, null, null)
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
	button(column, "Settings", _show_settings)
	button(column, "Quit", func(): get_tree().quit())
	(load_button if has_save else new_button).grab_focus()
	_warning = Look.label(new_button, Look.sans(), 17, Look.CREAM)
	_warning.position = Vector2(34, 37)
	_warning.hide()
	new_button.focus_exited.connect(_ask.bind(false))
	settings_page = PauseMenu.new()
	settings_page.settings = settings
	settings_page.on_title = true
	settings_page.show_quality = true
	add_child(settings_page)
	settings_page.build()
	settings_page.resumed.connect(_close_settings)
	settings.changed.connect(func():
		settings.apply(null, null, null)
		settings.save_settings())

## The left-hand column: the name of the game or of the page, then the choices.
func _column(title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	column.anchor_bottom = 1.0
	column.offset_left = LEFT
	column.offset_right = LEFT + WIDTH
	if title == "Ant Games":
		var sign := Look.picture(column, "title", 420.0)
		sign.size_flags_horizontal = SIZE_SHRINK_BEGIN
	else:
		var row := MarginContainer.new()
		row.add_theme_constant_override("margin_left", 10)
		column.add_child(row)
		var heading := Look.label(row, Look.serif(800), 52, Look.CREAM, true)
		heading.text = title
	_gap(column, 8)
	return column

func _gap(column: Control, height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	column.add_child(gap)

func _show_saves() -> void:
	main_column.hide()
	save_column = _column("Load Game")
	var first: Button = null
	for save in saves:
		var made := button(save_column, save.name, _load.bind(save.path), "save")
		_plots(made, save.land)
		first = first if first != null else made
	_gap(save_column, 14)
	button(save_column, "Back", _close_saves, "save", 200.0)
	first.grab_focus()

## The land a save holds, as clovers at the right end of its strip.
func _plots(strip: Button, land: int) -> void:
	for i in 9:
		var clover := Look.picture(strip, "plot", 20.0)
		clover.position = Vector2(WIDTH - 214 + i * 21, 20)
		clover.modulate = Color(1.25, 1.25, 1.1) if i < land else Color(0.1, 0.05, 0.02, 0.45)

func _show_settings() -> void:
	main_column.hide()
	settings_page.open()

func _close_settings() -> void:
	settings_page.hide()
	main_column.show()
	main_column.get_child(4).grab_focus()

func _input(event: InputEvent) -> void:
	if settings_page == null or not settings_page.visible:
		return
	if event is InputEventKey and event.pressed:
		settings_page.handle_key(event.physical_keycode if event.physical_keycode else event.keycode)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and PAD.has(event.button_index):
		settings_page.handle_key(PAD[event.button_index])
		get_viewport().set_input_as_handled()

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

## A strip of stitched hide, `art` "menu" or "save"; the chosen one is gold felt,
## or red felt when it would erase something (meta "danger").
static func button(parent: Node, text: String, action: Callable, art: String = "menu", width: float = WIDTH) -> Button:
	var result := Button.new()
	result.text = text
	result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	result.size_flags_horizontal = SIZE_SHRINK_BEGIN
	result.custom_minimum_size = Vector2(width, 69.0 if art == "menu" else 60.0)
	result.add_theme_font_override("font", Look.sans(true))
	result.add_theme_font_size_override("font_size", 26 if art == "menu" else 21)
	var hide := TextureRect.new()
	hide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hide.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide.mouse_filter = MOUSE_FILTER_IGNORE
	hide.show_behind_parent = true
	result.add_child(hide)
	hide.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dress := func():
		var chosen := not result.disabled and (result.has_focus() or result.is_hovered())
		var danger := result.has_meta("danger")
		hide.texture = Look.art(art + ("_red" if danger else "_hot" if chosen else ""))
		hide.modulate = Color(0.6, 0.6, 0.6, 0.65) if result.disabled else Color.WHITE
		var box := StyleBoxEmpty.new()
		box.content_margin_left = 34
		box.content_margin_right = 34
		box.content_margin_bottom = 24 if danger else 2
		for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			result.add_theme_stylebox_override(state, box)
		var ink: Color = Look.INK if chosen and not danger else Look.CREAM
		for colour in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			result.add_theme_color_override(colour, ink)
		result.add_theme_color_override("font_disabled_color", Color(Look.CREAM, 0.45))
	# draw fires on every change of focus, hover and disabled.
	result.draw.connect(func():
		var key := [result.disabled, result.has_focus(), result.is_hovered(), result.has_meta("danger")]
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
	if has_save and not new_button.has_meta("danger"):
		_ask(true)
	else:
		enter("new")

func _ask(asking: bool) -> void:
	if asking:
		new_button.set_meta("danger", true)
		_warning.text = "You will lose your saved game and its %s." % ("one plot" if saves[0].land == 1 else "%d plots" % saves[0].land)
	else:
		new_button.remove_meta("danger")
	new_button.text = "Start over?" if asking else "New Game"
	_warning.visible = asking
	new_button.queue_redraw()

func enter(mode: String) -> void:
	World.boot = mode
	get_tree().change_scene_to_file(GAME)
