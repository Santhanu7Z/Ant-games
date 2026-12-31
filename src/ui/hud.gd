extends CanvasLayer
## Everything drawn over the world while Pip is on foot, and the parent of the
## larger panels. It shows only what is useful now and fades the rest away.
const Look = preload("res://src/ui/look.gd")
const DialogueBox = preload("res://src/ui/dialogue_box.gd")
const BenchPanel = preload("res://src/ui/bench_panel.gd")
const FindIcons = preload("res://src/ui/find_icons.gd")
const Journal = preload("res://src/ui/journal.gd")
const PauseMenu = preload("res://src/ui/pause_menu.gd")
const ResultCard = preload("res://src/ui/result_card.gd")
const RaceReadout = preload("res://src/ui/race_readout.gd")
const Places = preload("res://src/mission/places.gd")
const Colonies = preload("res://src/mission/colonies.gd")

signal key_pressed(key: int)

var explore: Control
var tag: NinePatchRect
var objective: Label
var distance: Label
var arrow: TextureRect
var prompt: HBoxContainer
var prompt_text: Label
var bark: Control
var bark_scrap: NinePatchRect
var prompt_scrap: NinePatchRect
var bark_text: Label
var bark_name: Label
var bark_tab: TextureRect
var bark_crest: TextureRect
var health: Dictionary
var stamina: Dictionary
var vitals: Control
var trolley: Control
var trolley_slots: Array = []
var hints: Control

var icons
var dialogue
var workshop
var journal
var pause
var result
var race

var _vital_time: float = 0.0
var _bark_time: float = 0.0
var _hint_time: float = 24.0
var _angle: float = 0.0
var _lid: ColorRect

func _ready() -> void:
	layer = 5
	process_mode = PROCESS_MODE_ALWAYS
	icons = FindIcons.new()
	add_child(icons)
	explore = _plane()
	_build_objective()
	_build_vitals()
	_build_trolley()
	_build_prompt()
	hints = Control.new()
	explore.add_child(hints)
	var band := Look.band(hints)
	var row := Look.key_row(hints, [["WASD", "Walk"], ["Shift", "Run"], ["G", "Follow the scent"], ["J", "Journal"], ["Esc", "Pause"]], 0, 0, Look.CREAM, "explore")
	for child in row.get_children():
		if child is Label:
			child.add_theme_color_override("font_shadow_color", Color(0.06, 0.03, 0.01, 0.7))
			child.add_theme_constant_override("shadow_offset_y", 1)
			child.add_theme_constant_override("shadow_outline_size", 6)
	var across := row.get_combined_minimum_size().x
	Look.cut(band, Rect2(-28, -15, across + 46, 60))
	# Fit between the vitals and all six cargo slots during the gathering mission.
	var hint_scale := minf(1.0, 540.0 / (across + 46.0))
	hints.scale = Vector2.ONE * hint_scale
	hints.position = Vector2(611 - across * hint_scale * 0.5, 668)
	race = RaceReadout.new()
	add_child(race)
	workshop = BenchPanel.new()
	add_child(workshop)
	workshop.setup(icons)
	dialogue = DialogueBox.new()
	add_child(dialogue)
	_build_bark()
	result = ResultCard.new()
	add_child(result)
	journal = Journal.new()
	add_child(journal)
	pause = PauseMenu.new()
	add_child(pause)
	_lid = ColorRect.new()
	_lid.color = Color("#120a05")
	_lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lid)
	_lid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lid.modulate.a = 0.0

## Keys reach the interface first; the world decides what they mean.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		key_pressed.emit(event.physical_keycode if event.physical_keycode != 0 else event.keycode)

## Close the eyes for a moment: used when Pip is moved.
func blink() -> void:
	_lid.modulate.a = 1.0
	_lid.create_tween().tween_property(_lid, "modulate:a", 0.0, 0.9).set_delay(0.15)

func _plane() -> Control:
	var plane := Control.new()
	plane.set_anchors_preset(Control.PRESET_FULL_RECT)
	plane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plane)
	return plane

func _build_objective() -> void:
	tag = Look.band(explore)
	arrow = Look.picture(explore, "compass", 46)
	arrow.position = Vector2(20, 58)
	arrow.pivot_offset = Vector2(23, 23)
	objective = Look.label(explore, Look.serif(), 27, Look.CREAM, true)
	objective.position = Vector2(80, 50)
	distance = Look.label(explore, Look.sans(), 20, Look.CREAM.darkened(0.12), true)
	distance.position = Vector2(81, 81)

func _bar(parent: Control, icon: String, fill_name: String, y: float) -> Dictionary:
	var glyph := Look.picture(parent, icon, 42)
	glyph.position = Vector2(0, y)
	var frame := Look.picture(parent, "bar_frame", 244)
	frame.position = Vector2(38, y + 5)
	var yarn := Yarn.make(frame, fill_name.trim_prefix("bar_"), 30.0)
	yarn.position = Vector2(20, 2)
	yarn.size.x = 212.0
	return {"yarn": yarn, "share": 1.0, "glyph": glyph}

func _build_vitals() -> void:
	vitals = Control.new()
	explore.add_child(vitals)
	vitals.position = Vector2(28, 622)
	vitals.modulate.a = 0.0
	# The bars sit on a strip of hide, level with the strip of keys.
	Look.cut(Look.band(vitals), Rect2(-14, -12, 312, 103))
	health = _bar(vitals, "heart", "bar_health", 0)
	stamina = _bar(vitals, "wind", "bar_stamina", 42)

func _build_trolley() -> void:
	trolley = Control.new()
	explore.add_child(trolley)
	trolley.position = Vector2(1256 - 6 * 62, 632)
	for i in range(6):
		var slot := Look.picture(trolley, "slot", 64)
		slot.position = Vector2(i * 62, 0)
		var part := TextureRect.new()
		part.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		slot.add_child(part)
		Look.put(part, 12, 11, 40, 40)
		trolley_slots.append(part)

func _build_prompt() -> void:
	prompt_scrap = Look.scrap(explore)
	prompt_scrap.hide()
	prompt = HBoxContainer.new()
	prompt.add_theme_constant_override("separation", 10)
	explore.add_child(prompt)
	Look.key(prompt, "E", 44, "explore")
	prompt_text = Look.label(prompt, Look.sans(true), 25, Look.CREAM, true)
	prompt_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prompt.hide()

func _build_bark() -> void:
	bark = _plane()
	bark.modulate.a = 0.0
	bark_scrap = Look.scrap(bark, "scrap_wide")
	Look.tile(bark_scrap)
	bark_tab = Look.picture(bark, "name_tab")
	bark_name = Look.label(bark_tab, Look.serif(), 22, Look.CREAM)
	Look.put(bark_name, 44, 15, 220, 28)
	bark_crest = Look.picture(bark, "crest_leafcutter", 60)
	bark_text = Look.label(bark, Look.sans(), 21, Look.CREAM, true)
	Look.put(bark_text, 0, 0, 440, 30)
	bark_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func set_objective(text: String, metres: float, angle: float) -> void:
	if objective.text != text:
		objective.text = text
		var wide := maxf(220.0, Look.serif().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x)
		Look.cut(tag, Rect2(-260, 34, wide + 122, 88))
		tag.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(tag, "position:x", -20.0, 0.45)
		objective.modulate.a = 0.0
		objective.create_tween().tween_property(objective, "modulate:a", 1.0, 0.5)
	distance.text = "" if metres < 0.0 else ("1 pace" if roundi(metres) == 1 else "%d paces" % roundi(metres))
	arrow.visible = metres >= 0.0
	_angle = angle

func set_prompt(text: String) -> void:
	if text == "":
		prompt.hide()
		prompt_scrap.hide()
		return
	if not prompt.visible or prompt_text.text != text:
		prompt_text.text = text
		prompt.reset_size()
		prompt.position = Vector2(640 - prompt.size.x * 0.5, 610)
		prompt_scrap.show()
		Look.cut(prompt_scrap, Rect2(prompt.position.x - 48, 578, prompt.size.x + 96, 108))
		prompt.set_meta("home", prompt.position)
		Look.enter(prompt, Vector2(0, 8), 0.2)

## A line spoken in passing, without stopping the game: small and low, with
## the speaker's tab and crest as in a conversation.
func say(who: String, text: String, seconds: float = 0.0) -> void:
	var colony := ""
	for speaker in Places.SPEAKERS.values():
		if speaker.name == who:
			colony = str(speaker.colony)
	bark_name.text = who
	var wide := minf(440.0, Look.sans().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 4.0)
	wide = maxf(wide, 220.0)
	var tall := Look.sans().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, 21).y
	var box := Rect2(640.0 - wide * 0.5 - 52.0, 0.0, wide + 104.0, maxf(120.0, tall + 94.0))
	box.position.y = 696.0 - box.size.y
	Look.cut(bark_scrap, box)
	Look.put(bark_text, 640.0 - wide * 0.5, box.position.y + (box.size.y - tall) * 0.5 + 1.0, wide, tall)
	bark_text.text = text
	var across := maxf(130.0, Look.serif().get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 78.0)
	bark_tab.custom_minimum_size = Vector2(across, 58)
	bark_tab.size = bark_tab.custom_minimum_size
	bark_tab.position = box.position + Vector2(34, -38)
	bark_crest.visible = Colonies.INFO.has(colony)
	if bark_crest.visible:
		bark_crest.texture = Look.art("crest_" + colony)
	bark_crest.position = box.position + Vector2(10, -44)
	bark_tab.self_modulate = (Colonies.INFO.get(colony, {"color": Color("#c9b99a")}).color as Color).lerp(Color("#2b1a10"), 0.56)
	_bark_time = maxf(seconds, 2.6 + text.length() * 0.045)

func hush() -> void:
	_bark_time = 0.0
	bark.modulate.a = 0.0

func set_health(current: float, maximum: float) -> void:
	health.share = current / maxf(1.0, maximum)
	_vital_time = 4.0

func set_stamina(current: float, maximum: float) -> void:
	stamina.share = current / maxf(1.0, maximum)
	_vital_time = maxf(_vital_time, 1.6)

func set_cargo(cargo: Array) -> void:
	for i in range(trolley_slots.size()):
		trolley_slots[i].visible = i < cargo.size()
		if i < cargo.size():
			trolley_slots[i].texture = icons.icon(str(cargo[i]))

func _process(delta: float) -> void:
	arrow.rotation = lerp_angle(arrow.rotation, _angle, minf(1.0, delta * 9.0))
	_bark_time -= delta
	var talking: bool = dialogue.visible
	bark.modulate.a = move_toward(bark.modulate.a, 1.0 if _bark_time > 0.0 and not talking else 0.0, delta * 5.0)
	prompt.modulate.a = 0.0 if bark.modulate.a > 0.5 and _bark_time > 0.0 else prompt.modulate.a
	if _bark_time <= 0.0 and prompt.visible:
		prompt.modulate.a = move_toward(prompt.modulate.a, 1.0, delta * 5.0)
	if not explore.visible:
		return
	_vital_time -= delta
	if health.share < 0.995:
		_vital_time = maxf(_vital_time, 1.0)
	vitals.modulate.a = move_toward(vitals.modulate.a, 1.0 if _vital_time > 0.0 else 0.0, delta * 3.0)
	for bar in [health, stamina]:
		bar.yarn.size.x = lerpf(bar.yarn.size.x, 212.0 * bar.share, minf(1.0, delta * 12.0))
	# A heart that is nearly out beats.
	health.glyph.scale = Vector2.ONE * (1.0 + (0.08 * absf(sin(Time.get_ticks_msec() * 0.006)) if health.share < 0.35 else 0.0))
	_hint_time -= delta
	prompt_scrap.modulate.a = prompt.modulate.a
	# The keys step aside for a prompt or a remark.
	var idle: bool = _hint_time > 0.0 and not prompt.visible and _bark_time <= 0.0
	hints.modulate.a = move_toward(hints.modulate.a, 1.0 if idle else 0.0, delta * 5.0)
