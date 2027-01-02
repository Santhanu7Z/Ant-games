extends Control
## A heading-up pocket compass and a north-up planning chart, in yard cm.
signal closed
const Look = preload("res://src/ui/look.gd")
const INK := Look.INK
const SIDE := Color("#c2da83")
const PAPER := Look.CREAM
const GOLD := Look.GOLD
const DIM := Look.INK_DIM
const PANEL := 326
const RADIUS := 84
const LOCAL := 10.5
const Districts = preload("res://src/environment/district_plan.gd")
const WIDE := 0.60
var world: Node3D
var full := false
var overview := false
var selected := 0
var rows: Array
var chart := ColorRect.new()
var overlay := Control.new()
var ink := ShaderMaterial.new()
var center: Vector2
var zoom := LOCAL
var yaw := 0.0
var elapsed := 1.0
var pins := {}
var dragging := false
var reserved: Array[Rect2] = []

func setup(owner_world: Node3D, expanded: bool) -> void:
	world = owner_world
	full = expanded
	size = Vector2(1280, 720) if full else Vector2.ONE * RADIUS * 2
	if not full:
		position = Vector2(32, 523)
		world.settings.changed.connect(_visibility)
	mouse_filter = MOUSE_FILTER_STOP if full else MOUSE_FILTER_IGNORE
	ink.shader = preload("res://shaders/yard_chart.gdshader")
	ink.set_shader_parameter("radar", not full)
	chart.material = ink
	chart.position.x = PANEL if full else 0
	chart.size = size - chart.position
	chart.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(chart)
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.size = size
	add_child(overlay)
	overlay.draw.connect(_paint)
	visible = not full and world.settings.values.minimap

func _ready() -> void:
	set_process(not full)

func _visibility() -> void:
	visible = world.settings.values.minimap

func _player() -> Vector2:
	return _xz(world.trolley.position if world.state == "drive" else world.pip.position)

func open() -> void:
	rows = world.guide.missions()
	selected = 0
	for i in rows.size():
		if rows[i].id == world.guide.tracked():
			selected = i
	dragging = false
	show()
	_view(false)

func _view(wide: bool) -> void:
	overview = wide
	zoom = WIDE if wide else LOCAL
	center = Vector2(0, 120) if wide else Vector2(4, -8)
	if not wide and _player().distance_to(center) > 36:
		center = _player()
	_refresh()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed < 0.05 or not is_visible_in_tree() or world.state not in ["explore", "drive"]:
		return
	elapsed = 0
	center = _player()
	yaw = world.trolley.rotation.y if world.state == "drive" else world.pip.yaw
	zoom = 2.6 if world.state == "drive" else 3.9
	rows = world.guide.missions()
	_refresh()

## The charts come into graphics memory with the first map on the screen: the opening film needs
## every piece a small chip has.
func _unroll() -> void:
	if ink.get_shader_parameter("meadow") == null:
		ink.set_shader_parameter("local_chart", load("res://assets/ui/settlement_chart.webp"))
		ink.set_shader_parameter("meadow", load("res://assets/ui/meadow_chart.webp"))

func _refresh() -> void:
	_unroll()
	ink.set_shader_parameter("origin", center)
	ink.set_shader_parameter("span", chart.size / zoom)
	ink.set_shader_parameter("yaw", yaw)
	overlay.queue_redraw()

func handle_key(key: int) -> void:
	if rows.is_empty() and key in [KEY_UP, KEY_W, KEY_DOWN, KEY_S, KEY_ENTER, KEY_E]:
		return
	match key:
		KEY_ESCAPE, KEY_M: closed.emit()
		KEY_UP, KEY_W: selected = posmod(selected - 1, rows.size())
		KEY_DOWN, KEY_S: selected = (selected + 1) % rows.size()
		KEY_SPACE, KEY_LEFT, KEY_RIGHT: _view(not overview)
		KEY_H: world.settings.put("minimap", not world.settings.values.minimap)
		KEY_ENTER, KEY_E:
			if not rows[selected].done:
				world.guide.track(rows[selected].id)
				closed.emit()
	if key in [KEY_UP, KEY_W, KEY_DOWN, KEY_S] and not rows[selected].done:
		var target := _xz(rows[selected].at)
		if not Rect2(chart.position, chart.size).grow(-48).has_point(_project(target)):
			center = target
	_refresh()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and dragging:
		center = (center - event.relative / zoom).clamp(Vector2(-620,-380), Vector2(620,620))
		_refresh()
	if not event is InputEventMouseButton:
		return
	accept_event()
	var p: Vector2 = event.position
	if event.button_index == MOUSE_BUTTON_LEFT:
		dragging = false
		if not event.pressed:
			return
		if p.x < PANEL:
			if p.y > 658:
				handle_key(KEY_H)
			elif p.y > 602:
				handle_key(KEY_SPACE)
			else:
				for i in rows.size():
					if Rect2(0, 146 + i * 139, PANEL, 139).has_point(p):
						selected = i
						handle_key(KEY_ENTER)
		elif p.y < 64 and p.x > 1140:
			handle_key(KEY_ESCAPE)
		else:
			for i in pins:
				if p.distance_to(pins[i]) < 22:
					selected = i
					handle_key(KEY_ENTER)
					return
			dragging = true
	elif event.pressed and p.x > PANEL and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var before := zoom
		zoom = clampf(zoom * (1.3 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.3), WIDE, 16)
		center += (p - _middle()) * (1 / before - 1 / zoom)
		center = center.clamp(Vector2(-620,-380), Vector2(620,620))
		overview = zoom < 3
		_refresh()

func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

func _middle() -> Vector2:
	return chart.position + chart.size / 2

func _project(v: Vector2) -> Vector2:
	return _middle() + (v - center).rotated(yaw) * zoom

func _edge(p: Vector2) -> Vector2:
	var delta := p - _middle()
	if not full:
		return _middle() + delta.limit_length(RADIUS - 17)
	var ratio := delta.abs() / (chart.size / 2 - Vector2(29, 66))
	return _middle() + delta / maxf(1, maxf(ratio.x, ratio.y))

func _text(p: Vector2, label: String, h: int, tint := PAPER, title := false) -> void:
	overlay.draw_string(Look.serif() if title else Look.sans(true), p, label, HORIZONTAL_ALIGNMENT_LEFT, -1, h, tint)

func _disc(p: Vector2, r: float, tone: Color) -> void:
	overlay.draw_circle(p, r, tone, true, -1, true)

func _pin(p: Vector2, row: Dictionary, focus: bool) -> void:
	var story: bool = row.id == "story"
	var r := 16 if full else 11
	var tone := GOLD if story else SIDE
	if row.done:
		tone = DIM
	if focus:
		_disc(p, r + 6, INK)
		_disc(p, r + 4, Color.WHITE)
	for j in [2, 0]:
		var color := INK if j else tone
		if story:
			_disc(p, r + j, color)
		else:
			var side: float = (r + j) * 1.54
			overlay.draw_rect(Rect2(p - Vector2.ONE * side / 2, Vector2.ONE * side), color)
	var h := 19 if full else 14
	var w := Look.sans(true).get_string_size(row.mark, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x
	_text(p + Vector2(-w/2, h*0.36), row.mark, h, INK)

func _art(id: String, box: Rect2) -> void:
	overlay.draw_texture_rect(Look.art(id), box, false)

func _panel() -> void:
	overlay.draw_rect(Rect2(0, 0, PANEL, 720), Look.INK)
	_art("panel_notes", Rect2(-18, -8, PANEL + 38, 740))
	_text(Vector2(37, 91), "Yard map", 44, INK, true)
	_text(Vector2(39, 124), "Missions", 23, DIM, true)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := 146 + i * 139
		var focus := selected == i
		if focus:
			_art("back_strip", Rect2(10, y - 12, PANEL - 20, 158))
		elif i > 0 and selected != i - 1:
			overlay.draw_line(Vector2(36, y), Vector2(PANEL - 36, y), Color("#94623270"), 1.5)
		_pin(Vector2(53, y+35), row, false)
		var status := "Story" if row.id == "story" else str(row.id).capitalize() + ("  ·  Active" if world.guide.current() == row.id else "  ·  Available")
		if row.id == world.guide.tracked() and world.guide.current() == "":
			status += "  ·  Tracked"
		_text(Vector2(78, y+41), status, 16, GOLD if focus else DIM)
		_text(Vector2(36, y+68), row.title, 23, PAPER if focus else INK, true)
		overlay.draw_multiline_string(Look.sans(), Vector2(37, y+90), row.task, HORIZONTAL_ALIGNMENT_LEFT, 252, 17, 2, PAPER if focus else INK)
		_text(Vector2(37, y+132), row.reward, 15, GOLD if focus else INK)
	if rows.is_empty():
		_text(Vector2(36, 183), "No open jobs", 22, INK, true)
		_text(Vector2(36, 218), "Press B to enter the Games.", 17, DIM)
	_text(Vector2(201, 124), "%d marks" % world.campaign.marks, 17, INK)
	overlay.draw_line(Vector2(36, 566), Vector2(PANEL - 36, 566), Color("#94623270"), 1.5)
	_text(Vector2(36, 595), "↑ ↓   Choose      Enter   Track", 16, INK)
	_text(Vector2(36, 633), "Space     " + ("Settlement" if overview else "Whole yard"), 17, INK)
	_text(Vector2(36, 671), "H     Minimap    " + ("On" if world.settings.values.minimap else "Off"), 17, INK)
	_art("scrap", Rect2(1132, 9, 140, 54))
	_text(Vector2(1160, 42), "Esc   Close", 17)
	_art("scrap_wide", Rect2(338, 656, 320, 55))
	_text(Vector2(360, 690), "Drag to pan    /    Scroll to zoom", 16)

func _label(at: Vector2, text: String) -> void:
	var font := Look.serif()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var p := _project(at) - Vector2(w/2, -6)
	var bounds := Rect2(p - Vector2(5, 22), Vector2(w + 10, 32))
	if not Rect2(PANEL + 5, 56, 1270 - PANEL, 600).encloses(bounds):
		return
	for other in reserved:
		if bounds.intersects(other):
			return
	reserved.append(bounds)
	overlay.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 5, INK)
	_text(p, text, 21, PAPER, true)

func _route(row: Dictionary) -> void:
	var points := PackedVector2Array()
	for v in world.scent.route(world.pip.position, row.at):
		var p := _project(_xz(v))
		var edge := _edge(p)
		points.append(edge)
		if p.distance_to(edge) > 1.0:
			break
	if points.size() < 2:
		return
	overlay.draw_polyline(points, INK, 8 if full else 5, true)
	overlay.draw_polyline(points, GOLD if row.id == "story" else SIDE, 5 if full else 3, true)

func _paint() -> void:
	if rows.is_empty():
		return
	var mid := _middle()
	var north := mid + Vector2.UP.rotated(yaw) * RADIUS
	if full:
		north = Vector2(370, 46)
	else:
		overlay.draw_arc(mid, RADIUS, 0, TAU, 96, INK, 7, true)
		overlay.draw_arc(mid, RADIUS-2, 0, TAU, 96, GOLD, 1.5, true)
		for i in 16:
			var direction := Vector2.UP.rotated(i * TAU / 16)
			overlay.draw_line(mid + direction * 79, mid + direction * 83, PAPER, 1.5)
	var here := _edge(_project(_player()))
	var occupied := [here, north]
	var active: String = world.guide.tracked()
	pins.clear()
	for priority in [true, false]:
		for i in rows.size():
			var row: Dictionary = rows[i]
			if row.done or (row.id == active) != priority:
				continue
			var target := _edge(_project(_xz(row.at)))
			var p := target
			var gap := 42 if full else 29
			for k in 32:
				if occupied.all(func(other): return p.distance_to(other) >= gap):
					break
				p = _edge(target + Vector2.RIGHT.rotated(k * TAU / 8) * gap * (1 + floori(k / 8.0)))
			occupied.append(p)
			if priority:
				_route(row)
			if p != target:
				overlay.draw_line(target, p, INK, 2)
			pins[i] = p
	for id in Districts.TOWNS:
		var stall := _project(_xz(Districts.counter(id)))
		if (full and Rect2(PANEL + 10, 28, 1256 - PANEL, 626).has_point(stall)) or (not full and stall.distance_to(mid) < RADIUS - 10):
			_disc(stall, 8, INK)
			_disc(stall, 5, Districts.TOWNS[id].dye)
	if full:
		reserved.clear()
		for id in Districts.TOWNS:
			var town: Dictionary = Districts.TOWNS[id]
			_label(town.at + Vector2.DOWN * (24.0 / zoom), town.title if overview else town.shop)
		for point in occupied:
			reserved.append(Rect2(point - Vector2.ONE * 23, Vector2.ONE * 46))
		if overview:
			_label(Vector2(-220,-265), "Great Oak")
			_label(Vector2(181,-200), "Meadow circuit")
			_label(Vector2(0, 93), "Settlement")
		else:
			_label(Vector2(-25,-17), "Pond")
			_label(Vector2(10,-11), "Workshop")
			_label(Vector2(24,-6), "Race grid")
			_label(Vector2(18,8), "Dandelion Hill")
	for i in pins:
		_pin(pins[i], rows[i], rows[i].id == active)
		if full and selected == i:
			overlay.draw_arc(pins[i], 25, 0, TAU, 48, INK, 2, true)
	_disc(north, 13, INK)
	_text(north + Vector2(-6, 6), "N", 16)
	overlay.draw_set_transform(here, -world.pip.yaw if full else 0.0)
	var arrow := PackedVector2Array([Vector2(0,-14), Vector2(10,10), Vector2(0,6), Vector2(-10,10)])
	overlay.draw_colored_polygon(arrow, INK)
	overlay.draw_set_transform(here, -world.pip.yaw if full else 0.0, Vector2.ONE * 0.69)
	overlay.draw_colored_polygon(arrow, Color.WHITE)
	overlay.draw_set_transform(Vector2.ZERO)
	if full:
		_panel()
