extends Control
## Everything drawn over the bench: the shelf, the notes, the places a find can
## go, the find in Pip's hand, and the keys that mean something just now.
const Look = preload("res://src/ui/look.gd")
const Shelf = preload("res://src/ui/bench_shelf.gd")
const Notes = preload("res://src/ui/bench_notes.gd")

signal pointer(event: InputEvent)

var shelf := Shelf.new()
var notes := Notes.new()
var hand: TextureRect
var speech: TextureRect
var speech_text: Label
var keys: Control
## Set by the workshop every frame: [{at, aimed}] in screen space.
var places: Array = []
var tether: Array = []
var _icons
var _speech_time: float = 0.0
var _key_row: HBoxContainer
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
	keys = Control.new()
	keys.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(keys)
	speech = Look.picture(self, "panel_dialogue_s")
	speech.position = Vector2(366, 14)
	speech_text = Look.label(speech, Look.sans(), 21, Look.CREAM)
	Look.put(speech_text, 48, 32, 464, 62)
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

func say(text: String) -> void:
	speech_text.text = text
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
	queue_redraw()

func _draw() -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
	if tether.size() == 2:
		var a: Vector2 = tether[0]
		var b: Vector2 = tether[1]
		var line := PackedVector2Array()
		for i in range(25):
			var t := i / 24.0
			line.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * minf(40.0, a.distance_to(b) * 0.16)))
		draw_polyline(line, Color(0.12, 0.07, 0.03, 0.55), 6.0, true)
		draw_polyline(line, Look.GOLD, 3.0, true)
	for place in places:
		var strong: bool = place.aimed or place.near
		var chalk := Color(Look.CREAM, 0.95 if strong else 0.6)
		# A place that hangs clear of the cart gets a chalk line back to it.
		if place.at.distance_to(place.foot) > 34.0:
			draw_dashed_line(place.at.move_toward(place.foot, 15.0), place.foot, Color(Look.CREAM, chalk.a * 0.7), 2.5, 7.0, true, true)
		if place.aimed:
			_thread(place.at, 17.0)
		else:
			_chalk(place.at, (13.0 + beat * 2.5) if place.near else 10.5, chalk, 3.4 if place.near else 2.2)

## A ring drawn by hand with a bit of chalk: rough strokes that overshoot.
func _chalk(at: Vector2, r: float, color: Color, width: float) -> void:
	draw_arc(at, r + 1.0, 0, TAU, 32, Color(0.1, 0.05, 0.02, 0.35), width + 3.0, true)
	for stroke in range(3):
		var line := PackedVector2Array()
		for i in range(23):
			var turn := stroke * 2.3 + i * TAU / 20.0
			line.append(at + Vector2.from_angle(turn) * (r + sin(turn * 3.0 + stroke * 1.9) * 0.9 + stroke * 0.5 - 0.5))
		draw_polyline(line, Color(color, color.a * (0.75 - stroke * 0.15)), width - stroke * 0.5, true)

## A loop of the yellow thread, twisted, for the place that will be used.
func _thread(at: Vector2, r: float) -> void:
	draw_arc(at, r, 0, TAU, 40, Color(0.12, 0.06, 0.02, 0.75), 9.0, true)
	draw_arc(at, r, 0, TAU, 40, Look.GOLD, 5.5, true)
	for i in range(20):
		var out := Vector2.from_angle(i * TAU / 20.0)
		var along := out.orthogonal()
		draw_line(at + out * (r - 2.6) - along * 1.6, at + out * (r + 2.6) + along * 1.6, Color(0.42, 0.24, 0.05, 0.9), 1.4, true)
