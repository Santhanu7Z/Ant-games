extends Control
## Pause: carry on, read the journal, change the settings, or leave.
const Look = preload("res://src/ui/look.gd")
const Audio = preload("res://src/audio/audio.gd")
const Settings = preload("res://src/ui/settings.gd")
const CONTROLS := [
	["Mouse", "Look around"], ["WASD", "Move, steer"], ["Shift", "Run"], ["Space", "Jump"], ["E", "Talk, pick up"],
	["R", "Trolley on, off"], ["W S A/D", "Race drift"],
	["G", "Follow the scent"], ["J", "Journal"], ["F", "Strike, hold for heavy"], ["Q", "Dodge roll"], ["Tab", "Face an enemy"],
]
signal resumed
signal journal_wanted
signal quit_wanted

var settings
var show_quality: bool = false
## On the main menu it is only the settings.
var on_title: bool = false
var paper: TextureRect
var items: Array = []
var selected: int = 0
var _dragging: int = -1

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.01, 0.5)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	paper = Look.picture(self, "panel_menu")
	paper.position = Vector2(230, 46)
	var heading := Look.label(paper, Look.serif(), 38, Look.INK)
	heading.text = "Settings" if on_title else "Paused"
	heading.position = Vector2(58, 32)
	hide()

func build() -> void:
	var y := 104.0
	for row in [["Continue", ""], ["Journal", ""], ["", ""], ["Volume", "Master"], ["Music", "Music"], ["Garden", "Ambience"], ["Effects", "SFX"], ["Voices", "Voice"],
			["Mouse speed", "sensitivity"], ["Picture quality", "quality"], ["Story subtitles", "subtitles"], ["", ""], ["Save and quit", ""]]:
		if on_title and row[0] in ["Continue", "Journal"]:
			continue
		if row[0] == "Save and quit" and on_title:
			row[0] = "Back"
		if row[0] == "":
			y += 14.0
		elif row[1] != "quality" or show_quality:
			_item(row[0], row[1], y)
			y += 39.0 if show_quality else 45.0
	var side := Look.label(paper, Look.serif(), 24, Look.INK)
	side.text = "Controls"
	side.position = Vector2(536, 50)
	for i in range(CONTROLS.size()):
		y = 90.0 + i * 34.0
		var cap := Look.key(paper, CONTROLS[i][0], 32, "explore")
		cap.position = Vector2(566 - cap.size.x * 0.5, y)
		var line := Look.label(paper, Look.sans(), 20, Look.INK)
		line.text = CONTROLS[i][1]
		line.position = Vector2(606, y + 3)
	_refresh()

func _item(text: String, setting: String, y: float) -> void:
	var index := items.size()
	var row := Control.new()
	row.mouse_filter = MOUSE_FILTER_STOP
	paper.add_child(row)
	Look.put(row, 50, y, 440, 40)
	var glow := Look.picture(row, "strip_hot")
	Look.put(glow, -14, -13, 466, 58)
	var name_label := Look.label(row, Look.sans(true), 23, Look.INK)
	name_label.text = text
	name_label.position = Vector2(20, 3)
	var item := {"row": row, "glow": glow, "setting": setting, "text": text}
	if setting in Settings.BUSES or setting == "sensitivity":
		var rail := Look.picture(row, "track", 210)
		rail.position = Vector2(190, 14)
		item.knob = Look.picture(row, "knob", 34)
	elif setting != "":
		item.value = Look.label(row, Look.sans(), 23, Look.INK)
		item.value.position = Vector2(196, 4)
	items.append(item)
	row.mouse_entered.connect(func():
		selected = index
		_refresh())
	row.gui_input.connect(_mouse.bind(index))

func _mouse(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = index if event.pressed and items[index].has("knob") else -1
		if event.pressed:
			if _dragging >= 0:
				_slide(index, event.position.x)
			else:
				_activate(index)
	elif event is InputEventMouseMotion and _dragging == index:
		_slide(index, event.position.x)

func _slide(index: int, x: float) -> void:
	var share := clampf((x - 200.0) / 190.0, 0.0, 1.0)
	_set_share(items[index].setting, share)

func _set_share(setting: String, share: float) -> void:
	settings.put(setting, share if setting != "sensitivity" else lerpf(0.25, 2.5, share))
	_refresh()

func _share(setting: String) -> float:
	return settings.values[setting] if setting != "sensitivity" else inverse_lerp(0.25, 2.5, settings.values.sensitivity)

func _activate(index: int) -> void:
	Audio.sfx(&"ui_accept")
	match items[index].setting:
		"subtitles":
			settings.put("subtitles", not settings.values.subtitles)
		"quality":
			settings.put("quality", posmod(int(settings.values.quality) + 2, 4) - 1)
		"":
			match items[index].text:
				"Continue", "Back": resumed.emit()
				"Journal": journal_wanted.emit()
				_: quit_wanted.emit()
	_refresh()

func open() -> void:
	selected = 0
	_refresh()
	Look.enter(self)

func _refresh() -> void:
	for i in range(items.size()):
		var item: Dictionary = items[i]
		item.glow.visible = i == selected
		if item.has("knob"):
			item.knob.position = Vector2(183 + 190.0 * _share(item.setting), 3)
		elif item.setting == "subtitles":
			item.value.text = "Shown" if settings.values.subtitles else "Hidden"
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
		elif item.setting == "quality":
			settings.put("quality", clampi(int(settings.values.quality) + way, Settings.AUTO, 2))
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
