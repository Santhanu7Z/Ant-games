extends Control
## Pause: carry on, read the journal, change the settings, or leave.
const Look = preload("res://src/ui/look.gd")
const Audio = preload("res://src/audio/audio.gd")
const Settings = preload("res://src/ui/settings.gd")
const CONTROLS := [
	["Mouse", "Look around"], ["WASD", "Move, steer"], ["Shift", "Run"], ["Space", "Jump"], ["E", "Talk, pick up"],
	["R", "Trolley on, off"], ["W S A/D", "Race drift"], ["F", "Race: use your find", "race"], ["Shift", "+ F: burr behind", "race"],
	["G", "Follow the scent"], ["J", "Journal"], ["B", "Games"], ["F", "Strike"], ["V", "Heavy strike"], ["X", "Block, catch a blow"], ["Q", "Dodge roll"], ["Tab", "Face an enemy"],
]
signal resumed
signal map_wanted
signal journal_wanted
signal quit_wanted
signal saves_wanted

signal difficulty_changed
var campaign
var settings
var show_quality: bool = false
## On the main menu there is no game to carry on, only the settings and the way back.
var on_menu: bool = false
var paper: TextureRect
var items: Array = []
var selected: int = 0
var _dragging: int = -1
## The world behind the sheet is put out of focus and dimmed.
const BLUR := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float dim = 0.55;
void fragment() {
	vec3 c = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			c += textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * SCREEN_PIXEL_SIZE * 5.0, 2.5).rgb;
		}
	}
	COLOR = vec4(c / 9.0 * dim * vec3(1.0, 0.95, 0.9), 1.0);
}
"""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	var blur := Shader.new()
	blur.code = BLUR
	shade.material = ShaderMaterial.new()
	shade.material.shader = blur
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	paper = Look.picture(self, "panel_menu")
	paper.position = Vector2(230, 46)
	var heading := Look.label(paper, Look.serif(), 38, Look.INK)
	heading.name = "Heading"
	heading.text = "Paused"
	heading.position = Vector2(58, 32)
	hide()

func build() -> void:
	if on_menu:
		paper.texture = Look.art("panel_settings")
		paper.custom_minimum_size = Vector2(820, 546)
		paper.size = paper.custom_minimum_size
		paper.position.y = (720.0 - paper.size.y) * 0.5
	var y := 104.0
	for row in [["Continue", ""], ["Journal", ""], ["Yard map", ""], ["Save / Load", ""], ["Difficulty", "difficulty"], ["Volume", "Master"], ["Music", "Music"], ["Garden", "Ambience"], ["Effects", "SFX"], ["Voices", "Voice"],
			["Mouse speed", "sensitivity"], ["Picture quality", "quality"], ["Full screen", "fullscreen"], ["Story subtitles", "subtitles"], ["", ""], ["Save and quit", ""]]:
		if on_menu:
			if row[0] in ["Continue", "Journal", "Yard map", "Save / Load"]:
				continue
			if row[0] == "Save and quit":
				row = ["Back", ""]
		if row[1] == "difficulty" and campaign == null:
			continue
		if row[0] == "":
			y += 14.0
		elif row[1] != "quality" or show_quality:
			_item(row[0], row[1], y)
			y += (38.5 if show_quality else 45.0) - (7 if campaign != null else 0)
	var side := Look.label(paper, Look.serif(), 24, Look.INK)
	side.text = "Controls"
	side.position = Vector2(536, 45)
	for i in range(CONTROLS.size()):
		y = 78.0 + i * 25.0 if on_menu else 88.0 + i * 28.0
		var cap := Look.key(paper, CONTROLS[i][0], 27 if on_menu else 30, CONTROLS[i][2] if CONTROLS[i].size() > 2 else "explore")
		cap.position = Vector2(566 - cap.size.x * 0.5, y)
		var line := Look.label(paper, Look.sans(), 20, Look.INK)
		line.text = CONTROLS[i][1]
		line.position = Vector2(606, y + 3)
	if on_menu:
		paper.get_node("Heading").text = "Settings"
	_refresh()

func _item(text: String, setting: String, y: float) -> void:
	var index := items.size()
	var row := Control.new()
	row.mouse_filter = MOUSE_FILTER_STOP
	paper.add_child(row)
	Look.put(row, 50, y, 440, 40)
	var glow := Look.picture(row, "strip_hot")
	Look.put(glow, -30, -13, 482, 58)
	var name_label := Look.label(row, Look.sans(true), 23, Look.INK)
	name_label.text = text
	name_label.position = Vector2(20, 3)
	var item := {"row": row, "glow": glow, "setting": setting, "text": text}
	if setting in Settings.BUSES or setting == "sensitivity":
		var rail := Look.picture(row, "track", 210)
		rail.position = Vector2(190, 11)
		item.knob = Look.picture(row, "knob", 34)
	elif setting != "":
		# Arrows either side say that it can be changed.
		Look.picture(row, "arrow_l", 30).position = Vector2(190, 5)
		Look.picture(row, "arrow_r", 30).position = Vector2(340, 5)
		item.value = Look.label(row, Look.sans(true), 19 if setting == "quality" else 21, Look.INK)
		item.value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Look.put(item.value, 222, 6, 116, 28)
	elif text in ["Back", "Save and quit"]:
		# Leaving is a button of its own.
		item.button = Look.picture(row, "back_strip", 230)
		item.button.position = Vector2(0, -9)
		item.name_label = name_label
		row.move_child(name_label, -1)
		name_label.position = Vector2(0, 5)
		name_label.size = Vector2(230, 32)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items.append(item)
	row.mouse_entered.connect(func():
		selected = index
		_refresh())
	row.gui_input.connect(_mouse.bind(index))

func _mouse(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = index if event.pressed and items[index].has("knob") else -1
		if event.pressed:
			if items[index].setting == "difficulty":
				_level(-1 if event.position.x < 264 else 1)
			elif _dragging >= 0:
				_slide(index, event.position.x)
			else:
				_activate(index)
	elif event is InputEventMouseMotion and _dragging == index:
		_slide(index, event.position.x)

func _slide(index: int, x: float) -> void:
	var share := clampf((x - 206.0) / 178.0, 0.0, 1.0)
	_set_share(items[index].setting, share)

func _set_share(setting: String, share: float) -> void:
	settings.put(setting, share if setting != "sensitivity" else lerpf(0.25, 2.5, share))
	_refresh()

func _share(setting: String) -> float:
	return settings.values[setting] if setting != "sensitivity" else inverse_lerp(0.25, 2.5, settings.values.sensitivity)

func _activate(index: int) -> void:
	Audio.sfx(&"ui_accept")
	match items[index].setting:
		"difficulty":
			_level(1)
		"subtitles":
			settings.put("subtitles", not settings.values.subtitles)
		"fullscreen":
			Settings.set_fullscreen(not Settings.fullscreen())
		"quality":
			settings.put("quality", posmod(int(settings.values.quality) + 2, 4) - 1)
		"":
			match items[index].text:
				"Continue": resumed.emit()
				"Yard map": map_wanted.emit()
				"Journal": journal_wanted.emit()
				"Save / Load": saves_wanted.emit()
				"Back": resumed.emit()
				_: quit_wanted.emit()
	_refresh()

func open() -> void:
	if campaign != null:
		var minutes := floori(campaign.hour * 60.0)
		paper.get_node("Heading").text = "Paused    ·    %02d:%02d" % [minutes / 60, minutes % 60]
	selected = 0
	if on_menu:
		# Centred whatever the window's shape.
		paper.position.x = (get_viewport_rect().size.x - paper.size.x) * 0.5
	_refresh()
	Look.enter(self)

func _refresh() -> void:
	for i in range(items.size()):
		var item: Dictionary = items[i]
		item.glow.visible = i == selected and not item.has("button")
		if item.has("button"):
			item.button.texture = Look.art("back_strip_gold" if i == selected else "back_strip")
			item.name_label.add_theme_color_override("font_color", Look.INK if i == selected else Look.CREAM)
		if item.has("knob"):
			item.knob.position = Vector2(189 + 178.0 * _share(item.setting), 3)
		elif item.setting == "difficulty":
			item.value.text = campaign.Games.LEVELS[campaign.difficulty]
		elif item.setting == "subtitles":
			item.value.text = "Shown" if settings.values.subtitles else "Hidden"
		elif item.setting == "fullscreen":
			item.value.text = "On" if Settings.fullscreen() else "Off"
		elif item.setting == "quality":
			item.value.text = Settings.quality_name(int(settings.values.quality))

func handle_key(key: int) -> bool:
	if key in [KEY_UP, KEY_W]:
		selected = posmod(selected - 1, items.size())
	elif key in [KEY_DOWN, KEY_S]:
		selected = posmod(selected + 1, items.size())
	elif key in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
		var way := 1 if key in [KEY_RIGHT, KEY_D] else -1
		var item: Dictionary = items[selected]
		if item.has("knob"):
			_set_share(item.setting, clampf(_share(item.setting) + 0.1 * way, 0.0, 1.0))
		elif item.setting == "difficulty":
			_level(way)
		elif item.setting == "quality":
			settings.put("quality", clampi(int(settings.values.quality) + way, Settings.AUTO, 2))
		elif item.setting == "fullscreen":
			Settings.set_fullscreen(way > 0)
		elif item.setting == "subtitles":
			settings.put("subtitles", way > 0)
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE]:
		_activate(selected)
		return true
	elif key == KEY_ESCAPE:
		Audio.sfx(&"ui_back")
		resumed.emit()
		return true
	else:
		return true
	Audio.sfx(&"ui_move")
	_refresh()
	return true

func _level(way: int) -> void:
	campaign.difficulty = posmod(campaign.difficulty + way, campaign.Games.LEVELS.size())
	difficulty_changed.emit()
	_refresh()
