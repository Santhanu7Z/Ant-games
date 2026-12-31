extends Control
## The conversation panel: who is speaking, what they say, and Pip's answers.
const Look = preload("res://src/ui/look.gd")
const Places = preload("res://src/mission/places.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Audio = preload("res://src/audio/audio.gd")
const LETTERS_PER_SECOND: float = 62.0
const TEXT: int = 26
## Artwork, width, height and the lines of text it holds, smallest first.
const PANELS := [["panel_dialogue_s", 560.0, 128.0, 1], ["panel_dialogue_m", 760.0, 160.0, 2], ["panel_dialogue", 920.0, 196.0, 3]]
const ROW: float = 62.0
## The answers stay right of Pip, clear of his face and scarf.
const CHOICE_X := 815.0
signal advanced
signal chosen(index: int)

var bars: Control
var caption: Label
var hint: Label
var _tween: Tween
var panel: TextureRect
var words: Label
var speaker_name: Label
var tab: TextureRect
var crest: TextureRect
var nameplate: Control
var more: Control
var choices: Control
var rows: Array[TextureRect] = []
var selected: int = 0
var _shown: float = 0.0

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	bars = Control.new()
	bars.mouse_filter = MOUSE_FILTER_IGNORE
	bars.hide()
	add_sibling(bars)
	get_parent().move_child(bars, get_index())
	for y in [0.0, 360.0 + 640.0 / 2.39]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bars.add_child(bar)
		bar.position.y = y
		bar.size = Vector2(1280, 360.0 - 640.0 / 2.39)
		bar.pivot_offset.y = bar.size.y if y > 0 else 0.0
		bar.scale.y = 0.0
	caption = Look.label(self, Look.serif(), 21, Color("#ffdc89"))
	Look.put(caption, 120, 574, 1040, 32)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint = Look.label(self, Look.sans(), 15, Look.CREAM)
	Look.put(hint, 880, 692, 372, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.text = "E / A   Next      Backspace / B   Skip"
	panel = Look.picture(self, "panel_dialogue")
	words = Look.label(panel, Look.sans(), TEXT, Look.CREAM)
	Look.put(words, 58, 30, 640, 110)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_constant_override("line_spacing", -1)
	more = Look.key(panel, "E", 36)
	choices = Control.new()
	choices.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(choices)
	nameplate = Control.new()
	nameplate.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(nameplate)
	tab = Look.picture(nameplate, "name_tab")
	tab.position = Vector2(26, 0)
	speaker_name = Look.label(tab, Look.serif(), 25, Look.CREAM)
	Look.put(speaker_name, 48, 13, 220, 32)
	crest = Look.picture(nameplate, "crest_leafcutter", 72)
	crest.position = Vector2(-4, -8)
	hide()

func _speaker(id: String) -> void:
	var who: Dictionary = Places.SPEAKERS.get(id, {"name": "", "colony": "leafcutter"})
	speaker_name.text = who.name
	var width := Look.serif().get_string_size(who.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	tab.custom_minimum_size.x = maxf(150.0, width + 92.0)
	tab.size.x = tab.custom_minimum_size.x
	# Thistle belongs to no colony and wears no crest.
	crest.visible = Colonies.INFO.has(who.colony)
	if crest.visible:
		crest.texture = Look.art("crest_" + str(who.colony))
	# Deep enough for cream lettering in every colony's colour.
	tab.self_modulate = (Colonies.INFO.get(who.colony, {"color": Color("#c9b99a")}).color as Color).lerp(Color("#2b1a10"), 0.56)

func show_line(step: Dictionary, text: String, options: Array) -> void:
	var fresh := not visible
	show()
	_speaker(str(step.get("who", "pip")))
	_clear()
	panel.visible = text != ""
	# Size first: a wrapped label that starts without a width grows off the panel.
	_fit(text)
	words.text = text
	words.visible_characters = 0
	_shown = 0.0
	more.visible = options.is_empty()
	var base := panel.position.y - 30.0 if text != "" else 690.0
	for i in range(options.size()):
		# With nothing being said, the answers stand to one side of Pip.
		_add_row(i, str(options[i].say), Vector2(CHOICE_X, base - ROW * (options.size() - i)))
	nameplate.position = panel.position + Vector2(26, -30) if text != "" else Vector2(CHOICE_X + 6.0, base - ROW * options.size() - 58)
	selected = 0
	_highlight()
	var plain := options.is_empty()
	nameplate.visible = not plain
	panel.self_modulate.a = 0.0 if plain else 1.0
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if plain else HORIZONTAL_ALIGNMENT_LEFT
	words.add_theme_constant_override("outline_size", 5 if plain else 0)
	words.add_theme_color_override("font_outline_color", Color("#18120f"))
	caption.visible = plain
	hint.visible = plain
	more.hide()
	if plain:
		caption.text = speaker_name.text
		caption.add_theme_constant_override("outline_size", 5)
		panel.position = Vector2(120, 600)
		Look.put(words, 0, 0, 1040, 92)
		words.add_theme_font_size_override("font_size", 22 if text.length() < 220 else 19)
	else:
		words.add_theme_font_size_override("font_size", TEXT)
	if fresh:
		curtain(true)

func curtain(opened: bool, instant := false) -> void:
	if _tween:
		_tween.kill()
	if instant and not opened:
		bars.hide()
		return
	bars.show()
	_tween = create_tween().set_parallel()
	for bar in bars.get_children():
		_tween.tween_property(bar, "scale:y", 1.0 if opened else 0.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not opened:
		_tween.chain().tween_callback(bars.hide)

## Cut the hide to the line: a short remark gets a small panel.
func _fit(text: String) -> void:
	var font := Look.sans()
	var size_id: Array = PANELS[-1]
	for candidate in PANELS:
		var needed := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, candidate[1] - 116.0, TEXT)
		if needed.y <= candidate[3] * font.get_height(TEXT) + 1.0:
			size_id = candidate
			break
	panel.texture = Look.art(size_id[0])
	panel.custom_minimum_size = Vector2(size_id[1], size_id[2])
	panel.size = panel.custom_minimum_size
	panel.position = Vector2(640.0 - size_id[1] * 0.5, 702.0 - size_id[2])
	Look.put(words, 58, 30, size_id[1] - 112.0, size_id[2] - 50.0)
	more.position = panel.size - Vector2(84, 72)

func _add_row(index: int, text: String, at: Vector2) -> void:
	var row := Look.picture(choices, "strip")
	row.position = at - Vector2(0, 6)
	row.mouse_filter = MOUSE_FILTER_STOP
	row.mouse_entered.connect(func():
		selected = index
		_highlight())
	row.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_pick(index))
	var cap := Look.key(row, str(index + 1), 32)
	cap.position = Vector2(26, 21)
	var line := Look.label(row, Look.sans(), 22, Look.CREAM)
	line.name = "Text"
	# A long answer is set a size down rather than run into the stitches.
	for size in range(22, 15, -1):
		line.add_theme_font_size_override("font_size", size)
		if Look.sans().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= 354.0:
			break
	Look.put(line, 68, 20, 358, 36)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.text = text
	rows.append(row)
	row.modulate.a = 0.0
	row.create_tween().tween_property(row, "modulate:a", 1.0, 0.18).set_delay(0.05 * index)

func _highlight() -> void:
	for i in range(rows.size()):
		rows[i].texture = Look.art("strip_hot" if i == selected else "strip")
		# Ochre, so that it is not as bright as Pip's scarf beside it.
		rows[i].self_modulate = Color(0.93, 0.84, 0.72) if i == selected else Color.WHITE
		rows[i].get_node("Text").add_theme_color_override("font_color", Look.INK if i == selected else Look.CREAM)

func _clear() -> void:
	for row in rows:
		row.queue_free()
	rows.clear()

func close() -> void:
	curtain(false)
	_clear()
	hide()

func typing() -> bool:
	return panel.visible and words.visible_characters >= 0 and words.visible_characters < words.text.length()

func finish_typing() -> void:
	words.visible_characters = -1

func _pick(index: int) -> void:
	Audio.sfx(&"ui_accept")
	chosen.emit(index)

func _process(delta: float) -> void:
	if not visible:
		return
	if typing():
		_shown += delta * LETTERS_PER_SECOND
		words.visible_characters = int(_shown)
	more.modulate.a = 0.0 if typing() else 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.004)

## Returns true when the key meant something here.
func handle_key(key: int) -> bool:
	if rows.is_empty():
		if key in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			if typing():
				finish_typing()
			else:
				Audio.sfx(&"ui_move")
				advanced.emit()
			return true
		return false
	if key >= KEY_1 and key < KEY_1 + rows.size():
		_pick(key - KEY_1)
	elif key in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
		selected = posmod(selected + (-1 if key in [KEY_UP, KEY_W] else 1), rows.size())
		Audio.sfx(&"ui_move")
		_highlight()
	elif key in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
		_pick(selected)
	else:
		return false
	return true
