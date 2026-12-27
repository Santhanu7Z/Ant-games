extends Control
## The race at a glance: place, lap, clock and the running order. Reads
## `get_telemetry()` where the race offers it, and its status line otherwise.
const Look = preload("res://src/ui/look.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Places = preload("res://src/mission/places.gd")
const ROLE_COLONY := {"pip": "leafcutter", "onyx": "carpenter", "ember": "fire", "mint": "trapjaw", "vale": "weaver"}

var place: Label
var suffix: Label
var detail: Label
var clock: Label
var order: Control
var order_marks: Array = []
var speed_clip: Control
var speed_frame: Control
var message: Label
var countdown: Label
var badge: TextureRect
var _count: int = -1
var _go: float = 0.0
var _place: int = 0

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	Look.picture(self, "tag_s").position = Vector2(-46, 12)
	place = Look.label(self, Look.serif(800), 74, Look.CREAM, true)
	place.position = Vector2(36, 27)
	suffix = Look.label(self, Look.serif(), 32, Look.GOLD, true)
	suffix.position = Vector2(88, 42)
	detail = Look.label(self, Look.serif(), 25, Look.CREAM, true)
	detail.position = Vector2(160, 49)
	clock = Look.label(self, Look.sans(), 23, Look.CREAM, true)
	clock.position = Vector2(161, 80)
	order = Control.new()
	add_child(order)
	order.position = Vector2(34, 150)
	speed_frame = Look.picture(self, "bar_frame", 300)
	speed_frame.position = Vector2(490, 660)
	# The sign for speed, on a bone button like every other mark.
	var button := Look.picture(self, "key", 44)
	button.position = Vector2(452, 657)
	Look.picture(button, "stat_speed", 26).position = Vector2(9, 8)
	speed_clip = Control.new()
	speed_clip.clip_contents = true
	speed_frame.add_child(speed_clip)
	Look.put(speed_clip, 21, 13, 260, 15)
	Look.picture(speed_clip, "bar_stamina", 260)
	speed_clip.custom_minimum_size = Vector2.ZERO
	message = Look.label(self, Look.serif(), 34, Look.GOLD, true)
	Look.put(message, 240, 146, 800, 44)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The count is sewn on a round felt badge; "Go!" fits it too.
	badge = Look.picture(self, "patch", 176)
	badge.position = Vector2(552, 54)
	badge.pivot_offset = Vector2(88, 88)
	countdown = Look.label(badge, Look.serif(900), 104, Look.CREAM)
	Look.put(countdown, 0, 14, 176, 140)
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hide()

func update(race: Node, delta: float) -> void:
	var data: Dictionary = race.get_telemetry() if race.has_method("get_telemetry") else _own_reading(race)
	var position: int = int(data.get("place", 0))
	place.visible = position > 0
	suffix.visible = position > 0
	if position != _place and position > 0:
		_place = position
		place.text = str(position)
		suffix.text = ["", "st", "nd", "rd", "th", "th"][clampi(position, 0, 5)]
		suffix.position.x = 40 + Look.serif(800).get_string_size(place.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 74).x
		place.modulate = Look.GOLD
		place.create_tween().tween_property(place, "modulate", Color.WHITE, 0.6)
	detail.text = "Lap %d of %d" % [int(data.lap), int(data.laps)] if data.has("lap") and data.has("laps") else ""
	clock.text = Look.clock(float(data.time)) if data.has("time") else ""
	_show_order(data.get("order", []), delta)
	speed_frame.visible = data.has("speed") and data.has("top_speed")
	if speed_frame.visible:
		speed_clip.size.x = 260.0 * clampf(float(data.speed) / maxf(0.1, float(data.top_speed)), 0.0, 1.0)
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
	while order_marks.size() < roles.size():
		order_marks.append({"role": "", "mark": Look.picture(order, "crest_leafcutter", 40)})
	for i in range(order_marks.size()):
		if order_marks[i].role == "" and i < roles.size():
			order_marks[i].role = str(roles[i])
			order_marks[i].mark.texture = Look.art("crest_" + ROLE_COLONY.get(str(roles[i]), "leafcutter"))
			order_marks[i].mark.position.y = i * 44.0
	for entry in order_marks:
		var at := roles.find(entry.role)
		entry.mark.visible = at >= 0
		var wide := 48.0 if entry.role == "pip" else 38.0
		entry.mark.size = Vector2(wide, wide)
		entry.mark.position = entry.mark.position.lerp(Vector2(-5.0 if entry.role == "pip" else 0.0, at * 44.0), minf(1.0, delta * 8.0))

func _show_countdown(left: float, delta: float) -> void:
	var count := ceili(left)
	if count != _count:
		if count > 0 or _count > 0:
			countdown.text = str(count) if count > 0 else "Go!"
			countdown.add_theme_font_size_override("font_size", 104 if count > 0 else 72)
			countdown.position.y = 14 if count > 0 else 34
			badge.scale = Vector2.ONE * 1.35  # scale-ok: lettering
			_go = 1.0 if count > 0 else 0.8
		_count = count
	_go -= minf(delta, 0.05)
	badge.scale = badge.scale.lerp(Vector2.ONE, minf(1.0, delta * 9.0))  # scale-ok: lettering
	badge.modulate.a = clampf(_go * 3.0, 0.0, 1.0)

func start() -> void:
	_count = -1
	_place = 0
	_go = 0.0
	for entry in order_marks:
		entry.mark.queue_free()
	order_marks.clear()
	badge.modulate.a = 0.0
	message.modulate.a = 0.0
	show()
