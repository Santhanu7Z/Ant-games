extends Control
## The race at a glance: place, lap, clock and the running order. Reads
## `get_telemetry()` where the race offers it, and its status line otherwise.
const Look = preload("res://src/ui/look.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Places = preload("res://src/mission/places.gd")
const ROLE_COLONY := {"pip": "leafcutter", "onyx": "carpenter", "ember": "fire", "mint": "trapjaw", "vale": "weaver"}

const Tools = preload("res://src/vehicles/race_traps.gd")
var invited := ""
var held: Label
var rear_hint: Label
var warning: Label
var icon := 0
var haze := 0.0
var place: Label
var suffix: Label
var detail: Label
var clock: Label
var order: Control
var you: Label
var order_marks: Array = []
var speed_yarn: Yarn
var you_tag: TextureRect
var speed_frame: Control
var message: Label
var countdown: Label
var patch: TextureRect
var badge: Control
var ribbon: TextureRect
var guest: Label             # the friend in a race for two, named beside their mark
var guest_tag: TextureRect
var _numbers: Array[Label] = []
var _full := Vector2.ZERO
var _count: int = -1
var _go: float = 0.0
var _place: int = 0

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	Look.picture(self, "tag_s", 330).position = Vector2(-40, 12)
	# The find in hand hangs on leather like the place, from the other edge.
	var tag := Look.picture(self, "tag_s", 330)
	tag.position = Vector2(990, 6)
	tag.flip_h = true
	badge = Control.new()
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	badge.draw.connect(_draw_find)
	add_child(badge)
	held = Look.label(self, Look.sans(true), 20, Look.CREAM, true)
	held.position = Vector2(1092, 45)
	rear_hint = Look.label(self, Look.sans(true), 15, Look.CREAM, true)
	rear_hint.position = Vector2(1092, 62)
	rear_hint.text = "Hold Shift / LB for rear"
	rear_hint.hide()
	warning = Look.label(self, Look.serif(800), 30, Look.GOLD, true)
	Look.put(warning, 320, 68, 640, 48)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place = Look.label(self, Look.serif(800), 66, Look.CREAM, true)
	place.position = Vector2(34, 23)
	suffix = Look.label(self, Look.serif(), 32, Look.GOLD, true)
	suffix.position = Vector2(80, 36)
	var spaced := FontVariation.new()
	spaced.base_font = Look.serif()
	spaced.spacing_space = 4
	detail = Look.label(self, spaced, 23, Look.CREAM, true)
	detail.position = Vector2(138, 39)
	clock = Look.label(self, Look.sans(), 23, Look.CREAM, true)
	clock.position = Vector2(139, 68)
	order = Control.new()
	add_child(order)
	order.position = Vector2(34, 160)
	# The running order is sewn down a ribbon, first at the top, and Pip is named.
	ribbon = Look.picture(order, "ribbon")
	ribbon.position = Vector2(-30, -17)
	_full = ribbon.size
	ribbon.custom_minimum_size = Vector2.ZERO
	for i in range(5):
		var number := Look.label(order, Look.sans(true), 17, Look.CREAM)
		number.text = str(i + 1)
		number.position = Vector2(-13, i * 46.0 + 8)
		_numbers.append(number)
	you_tag = Look.picture(order, "tab", 58)
	you_tag.size.y = 30
	you = Look.label(order, Look.serif(800), 21, Look.INK)
	you.text = "You"
	guest_tag = Look.picture(order, "tab", 58)
	guest_tag.size.y = 30
	guest = Look.label(order, Look.serif(800), 21, Look.INK)
	speed_frame = Look.picture(self, "bar_frame", 300)
	speed_frame.position = Vector2(490, 660)
	# The sign for speed, on a bone button like every other mark.
	var button := Look.picture(self, "chip", 48)
	button.position = Vector2(448, 655)
	var gauge := Look.picture(button, "stat_speed", 28)
	gauge.position = Vector2(10, 9)
	gauge.self_modulate = Look.CREAM
	speed_yarn = Yarn.make(speed_frame, "stamina", 37.0)
	speed_yarn.position = Vector2(25, 3)
	message = Look.label(self, Look.serif(), 34, Look.GOLD, true)
	Look.put(message, 240, 146, 800, 44)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The count is painted on a round of red felt sewn with cream thread.
	patch = Look.picture(self, "patch", 176)
	patch.position = Vector2(640 - 88, 34)
	patch.pivot_offset = Vector2(88, 87)
	countdown = Look.label(patch, Look.serif(900), 92, Look.CREAM)
	Look.put(countdown, 0, 24, 176, 124)
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown.add_theme_constant_override("outline_size", 10)
	countdown.add_theme_color_override("font_outline_color", Color("#5a170c"))
	hide()

func update(race: Node, delta: float) -> void:
	var data: Dictionary = race.get_telemetry() if race.has_method("get_telemetry") else _own_reading(race)
	icon = data.get("item", 0)
	haze = data.get("haze", 0.0)
	warning.text = data.get("warning", "")
	var prompt := "F / B" if data.get("ready", 0) <= 0 else "%.1fs" % data.ready
	rear_hint.visible = icon == Tools.BURR
	held.position.y = 34 if rear_hint.visible else 45
	held.text = Tools.NAMES[icon] + "   " + prompt if icon else ("Armored" if data.get("armor", 0) > 0 else "Find a parcel")
	queue_redraw()
	badge.queue_redraw()
	var position: int = int(data.get("place", 0))
	place.visible = position > 0
	suffix.visible = position > 0
	if position != _place and position > 0:
		_place = position
		place.text = str(position)
		suffix.text = ["", "st", "nd", "rd", "th", "th"][clampi(position, 0, 5)]
		suffix.position.x = 33 + Look.serif(800).get_string_size(place.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 66).x
		place.modulate = Look.GOLD
		place.create_tween().tween_property(place, "modulate", Color.WHITE, 0.6)
	detail.text = "Lap %d of %d" % [int(data.lap), int(data.laps)] if data.has("lap") and data.has("laps") else ""
	clock.text = Look.clock(float(data.time)) if data.has("time") else ""
	if invited != "":
		data.order = data.order.map(func(id): return id if id == "pip" else invited)
	_show_order(data.get("order", []), delta)
	speed_frame.visible = data.has("speed") and data.has("top_speed")
	if speed_frame.visible:
		speed_yarn.size.x = 260.0 * clampf(float(data.speed) / maxf(0.1, float(data.top_speed)), 0.0, 1.0)
	var text := str(data.get("message", ""))
	if text == "" and bool(data.get("off_track", false)):
		text = "Off the track"
	if text != "":
		message.text = text if text != text.to_upper() else text.capitalize()
	message.modulate.a = move_toward(message.modulate.a, 1.0 if text != "" else 0.0, delta * 6.0)
	_show_countdown(float(data.get("countdown", 0.0)), delta)

## The older race keeps these as plain fields.
func _own_reading(race: Node) -> Dictionary:
	if not "positions" in race or race.positions.is_empty():
		return {"message": race.status_text()}
	var ranking := range(race.positions.size())
	ranking.sort_custom(func(a, b): return race.positions[a] > race.positions[b])
	return {
		"place": race.rank, "lap": mini(race.laps, 1 + int(race.positions[0] / race.LENGTH)), "laps": race.laps, "time": race.elapsed,
		"countdown": race.countdown, "message": race.message if race.message_timer > 0.0 else "",
		"order": ranking.map(func(i): return race.RACER_ROLES[i]),
	}

func _show_order(roles: Array, delta: float) -> void:
	# Only as many places as there are carts.
	for i in _numbers.size():
		_numbers[i].visible = i < roles.size()
	ribbon.size = Vector2(_full.x, _full.y - 46.0 * maxi(0, _numbers.size() - roles.size()))
	guest.visible = invited != "" and invited in roles
	guest_tag.visible = guest.visible
	if guest.visible:
		guest.text = invited.capitalize()
		guest_tag.size.x = Look.serif(800).get_string_size(guest.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 20.0
	while order_marks.size() < roles.size():
		order_marks.append({"role": "", "mark": Look.picture(order, "crest_leafcutter", 40)})
	for i in range(order_marks.size()):
		if order_marks[i].role == "" and i < roles.size():
			order_marks[i].role = str(roles[i])
			order_marks[i].mark.texture = Look.art("crest_" + ROLE_COLONY.get(str(roles[i]), "leafcutter"))
			order_marks[i].mark.position = Vector2(4, i * 46.0)
	for entry in order_marks:
		var at := roles.find(entry.role)
		entry.mark.visible = at >= 0
		var wide := 42.0 if entry.role == "pip" else 34.0
		entry.mark.size = Vector2(wide, wide)
		entry.mark.position = entry.mark.position.lerp(Vector2(2.0 if entry.role == "pip" else 6.0, at * 46.0), minf(1.0, delta * 8.0))
		if entry.role == "pip":
			you.position = Vector2(56, entry.mark.position.y + 7)
			you_tag.position = you.position + Vector2(-9, -1)
		elif entry.role == invited:
			guest.position = Vector2(56, entry.mark.position.y + 7)
			guest_tag.position = guest.position + Vector2(-9, -1)

func _show_countdown(left: float, delta: float) -> void:
	var count := ceili(left)
	if count != _count:
		if count > 0 or _count > 0:
			countdown.text = str(count) if count > 0 else "Go!"
			patch.scale = Vector2.ONE * 1.25  # scale-ok: interface
			_go = 1.0 if count > 0 else 0.8
		_count = count
	_go -= minf(delta, 0.05)
	patch.scale = patch.scale.lerp(Vector2.ONE, minf(1.0, delta * 9.0))  # scale-ok: interface
	countdown.add_theme_font_size_override("font_size", 92 if countdown.text.length() < 2 else 70)
	patch.modulate.a = clampf(_go * 3.0, 0.0, 1.0)

func start() -> void:
	_count = -1
	_place = 0
	_go = 0.0
	you.position = Vector2(56, 7)
	you_tag.position = you.position + Vector2(-9, -1)
	for entry in order_marks:
		entry.mark.queue_free()
	order_marks.clear()
	patch.modulate.a = 0.0
	message.modulate.a = 0.0
	show()

func _draw() -> void:
	if haze > 0.0:
		for i in 16:
			var w := size.x * 0.009
			var color := Color(1.0, 0.73, 0.18, haze * 0.38 * (1.0 - i / 16.0))
			for x in [i*w, size.x-(i+1)*w]:
				draw_rect(Rect2(x, 0, w, size.y), color)

func _draw_find() -> void:
	var at := Vector2(1060, 59)
	badge.draw_circle(at, 28, Color("#392418"))
	badge.draw_arc(at, 23, 0, TAU, 36, Look.GOLD, 2, true)
	var ink: Color = [Color("#89b847"), Color("#ff87ad"), Color("#db9a46"), Color("#98bbcf"), Look.CREAM, Look.GOLD, Color("#f94542")][icon]
	match icon:
		Tools.POLLEN, Tools.BURR:
			for n in 10:
				var ray := Vector2.RIGHT.rotated(n * TAU / 10)
				badge.draw_line(at, at + ray * 17, ink, 2, true)
				if icon == Tools.POLLEN:
					badge.draw_circle(at + ray * 14, 3, ink)
			badge.draw_circle(at, 10 if icon == Tools.BURR else 5, ink)
		Tools.NECTAR, Tools.STONE:
			var points := PackedVector2Array()
			for n in 6:
				points.append(at + Vector2.UP.rotated(n * TAU / 6) * (15 if icon == Tools.NECTAR or n%2 else 10))
			badge.draw_colored_polygon(points, ink)
			if icon == Tools.NECTAR:
				badge.draw_circle(at, 7, Color("#95441f"))
		_:
			badge.draw_circle(at, 13, ink)
			badge.draw_circle(at - Vector2(4,4), 4, Look.CREAM)
			if icon == Tools.GUM:
				badge.draw_circle(at + Vector2(10,6), 7, ink)
			else:
				badge.draw_line(at + Vector2(0,-9), at + Vector2(9,-17), Color("#b9ed65"), 4, true)
