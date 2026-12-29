extends Control
## Everything drawn over the bench: the shelf, the notes, the places a find can
## go, the find in Pip's hand, and the keys that mean something just now.
const Look = preload("res://src/ui/look.gd")
const Shelf = preload("res://src/ui/bench_shelf.gd")
const Notes = preload("res://src/ui/bench_notes.gd")
const Places = preload("res://src/mission/places.gd")
const Colonies = preload("res://src/mission/colonies.gd")

signal pointer(event: InputEvent)

var shelf := Shelf.new()
var notes := Notes.new()
var hand: TextureRect
var speech: Control
var speech_box: NinePatchRect
var speech_text: Label
var keys: Control
## Set by the workshop every frame: [{at, aimed}] in screen space.
var places: Array = []
var tether: Array = []
var _icons
var _speech_time: float = 0.0
var _key_row: HBoxContainer
var _band: NinePatchRect
var _keys_for: String = ""

func setup(icons) -> void:
	_icons = icons
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shelf)
	shelf.build(icons)
	shelf.position = Vector2(4, 40)
	add_child(notes)
	notes.position = Vector2(966, 40)
	_band = Look.band(self)
	_band.hide()
	keys = Control.new()
	keys.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(keys)
	_build_speech()
	speech_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speech_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech.modulate.a = 0.0
	hand = TextureRect.new()
	hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hand.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hand)
	Look.put(hand, 0, 0, 104, 104)
	hand.hide()
	hide()

## Juniper speaks from a scrap cut to the line, under her own tab and crest.
func _build_speech() -> void:
	speech = Control.new()
	speech.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(speech)
	speech_box = Look.scrap(speech, "scrap_wide")
	Look.tile(speech_box)
	speech_text = Look.label(speech, Look.sans(), 21, Look.CREAM)
	var juniper: Dictionary = Places.SPEAKERS.juniper
	var tab := Look.picture(speech, "name_tab")
	tab.custom_minimum_size = Vector2(150, 58)
	tab.size = tab.custom_minimum_size
	tab.position = Vector2(498, 21)
	tab.self_modulate = (Colonies.INFO.get(juniper.colony, {"color": Color("#c9b99a")}).color as Color).lerp(Color("#2b1a10"), 0.56)
	var who := Look.label(tab, Look.serif(), 22, Look.CREAM)
	who.text = juniper.name
	Look.put(who, 44, 15, 100, 28)
	if Colonies.INFO.has(juniper.colony):
		Look.picture(speech, "crest_" + str(juniper.colony), 60).position = Vector2(474, 15)

func say(text: String) -> void:
	speech_text.text = text
	var wide := clampf(Look.sans().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 4.0, 220.0, 440.0)
	var tall := Look.sans().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, 21).y
	var box := Rect2(646.0 - wide * 0.5 - 52.0, 48.0, wide + 104.0, maxf(120.0, tall + 94.0))
	Look.cut(speech_box, box)
	Look.put(speech_text, 646.0 - wide * 0.5, box.position.y + (box.size.y - tall) * 0.5 + 1.0, wide, tall)
	speech.get_child(2).position.x = box.position.x + 34
	if speech.get_child_count() > 3:
		speech.get_child(3).position.x = box.position.x + 10
	_speech_time = 2.4 + text.length() * 0.045

func carry(id: String, at: Vector2) -> void:
	hand.visible = id != ""
	if id != "":
		hand.texture = _icons.icon(id)
		hand.position = at - hand.size * 0.5

func show_keys(id: String, pairs: Array) -> void:
	if id == _keys_for:
		return
	_keys_for = id
	for child in keys.get_children():
		child.queue_free()
	var row := Look.key_row(keys, pairs, 0, 0, Look.CREAM, "bench")
	for child in row.get_children():
		if child is Label:
			child.add_theme_color_override("font_shadow_color", Color(0.06, 0.03, 0.01, 0.75))
			child.add_theme_constant_override("shadow_outline_size", 6)
	_key_row = row

func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventMouse and not get_tree().paused:
		pointer.emit(make_input_local(event))

func _process(delta: float) -> void:
	if not visible:
		return
	_speech_time -= delta
	speech.modulate.a = move_toward(speech.modulate.a, 1.0 if _speech_time > 0.0 else 0.0, delta * 5.0)
	if _key_row != null:
		_key_row.reset_size()
		keys.position = Vector2(646 - _key_row.size.x * 0.5, 668)
		_band.visible = _key_row.size.x > 0.0
		Look.cut(_band, Rect2(keys.position.x - 28, 653, _key_row.size.x + 32, 60))
	queue_redraw()

func _draw() -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
	# The ring the find would go to: the one pointed at, or else the nearest to it.
	var holding := hand.visible and hand.texture != null
	var from := hand.position + hand.size * 0.5
	var chosen: Variant = null
	for place in places:
		if place.aimed:
			chosen = place
			break
		if holding and (chosen == null or from.distance_to(place.at) < from.distance_to(chosen.at)):
			chosen = place
	if chosen != null:
		# Its shadow and a ghost of the find show where it will sit.
		draw_set_transform(chosen.at + Vector2(0, 22), 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2.ZERO, 30.0, Color(0.06, 0.03, 0.01, 0.4))
		draw_set_transform(Vector2.ZERO)
		draw_circle(chosen.at, 34.0 + beat * 3.0, Color(Look.GOLD, 0.22))
		if holding:
			draw_texture_rect(hand.texture, Rect2(chosen.at - Vector2(30, 34), Vector2(60, 60)), false, Color(1, 1, 1, 0.5))
			_stitch(tether[0] if tether.size() == 2 else from, chosen.at)
	for place in places:
		# A ring under the deck is held back, so that none seems to float on the ground.
		var under: bool = place.at.y > place.foot.y + 10.0
		if chosen != null and place.at == chosen.at:
			_loop("loop_gold", place.at, 28.0 + beat * 2.0, 1.0)
		else:
			_loop("loop", place.at, 17.0 if place.near else 14.0, 0.35 if under else 0.95)

## A twine ring, drawn from the same rendered thread as the rest.
func _loop(piece: String, at: Vector2, r: float, alpha: float) -> void:
	draw_texture_rect(Look.art(piece), Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, alpha))

## The sagging thread from the find in hand to its place, in running stitches.
func _stitch(a: Vector2, b: Vector2) -> void:
	var line := PackedVector2Array()
	for i in range(33):
		var t := i / 32.0
		line.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * minf(46.0, a.distance_to(b) * 0.2)))
	draw_polyline(line, Color(0.12, 0.07, 0.03, 0.55), 5.0, true)
	draw_polyline(line, Color("#b9831c"), 2.6, true)
	for i in range(0, 32, 2):
		draw_line(line[i], line[i + 1], Color("#ffd25a"), 3.6, true)
