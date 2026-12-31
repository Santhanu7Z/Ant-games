extends Control
## North up. Both maps project the same world positions and mission records.
signal closed
const Look = preload("res://src/ui/look.gd")
const Layout = preload("res://src/environment/layout.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const INK := Color("#142921")
const MINT := Color("#80e0c0")
const PAPER := Look.CREAM
const GOLD := Look.GOLD
var world: Node3D
var full := false
var overview := false
var selected := 0
var rows: Array
var sheet := Control.new()
var center: Vector2
var zoom: float
var elapsed := 0.0

func setup(owner_world: Node3D, expanded: bool) -> void:
	world = owner_world
	full = expanded
	size = Vector2(1280, 720) if full else Vector2(208, 249)
	if not full:
		position = Vector2(1046, 24)
	mouse_filter = MOUSE_FILTER_STOP if full else MOUSE_FILTER_IGNORE
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.clip_contents = true
	sheet.position = Vector2(48, 102) if full else Vector2(5, 5)
	sheet.size = Vector2(744, 552) if full else Vector2(198, 174)
	add_child(sheet)
	sheet.draw.connect(_terrain)
	visible = not full
	set_process(not full)

func open() -> void:
	rows = world.guide.missions()
	selected = 0
	for i in rows.size():
		if rows[i].id == world.guide.tracked():
			selected = i
	overview = false
	show()
	_refresh()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.1 and is_visible_in_tree() and world.state in ["explore", "drive"]:
		elapsed = 0
		rows = world.guide.missions()
		_refresh()

func _refresh() -> void:
	queue_redraw()
	sheet.queue_redraw()

func handle_key(key: int) -> void:
	match key:
		KEY_ESCAPE, KEY_M: closed.emit()
		KEY_UP, KEY_W: selected = posmod(selected - 1, rows.size())
		KEY_DOWN, KEY_S: selected = (selected + 1) % rows.size()
		KEY_SPACE, KEY_LEFT, KEY_RIGHT: overview = not overview
		KEY_ENTER, KEY_E:
			if not rows[selected].done:
				world.guide.track(rows[selected].id)
				closed.emit()
	_refresh()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position
		if p.y < 95 and p.x > 1080:
			handle_key(KEY_ESCAPE)
		elif p.x < 800:
			handle_key(KEY_SPACE)
		else:
			for i in rows.size():
				if Rect2(822, 141 + i * 142, 416, 130).has_point(p):
					selected = i
					handle_key(KEY_ENTER)
		accept_event()

func _text(canvas: Control, p: Vector2, label: String, height: int, tint := PAPER, title := false, width := -1) -> void:
	canvas.draw_string(Look.serif() if title else Look.sans(true), p, label, HORIZONTAL_ALIGNMENT_LEFT, width, height, tint)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	draw_rect(Rect2(sheet.position - Vector2.ONE, sheet.size + Vector2.ONE * 2), GOLD, false, 1)
	if not full:
		for row in rows:
			if row.id == world.guide.tracked():
				_text(self, Vector2(12, 204), row.title, 17, GOLD if row.id == "story" else MINT, true, 186)
		_text(self, Vector2(12, 231), "M   Yard map", 16)
		_text(self, Vector2(152, 231), "N ↑", 17, GOLD)
		return
	_text(self, Vector2(47, 69), "The backyard" if overview else "Settlement trails", 44, PAPER, true)
	_text(self, Vector2(532, 64), "SPACE   " + ("Local trails" if overview else "Whole yard"), 18, MINT)
	_text(self, Vector2(1116, 63), "ESC   Close", 19)
	_text(self, Vector2(830, 116), "Missions", 34, PAPER, true)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := 141 + i * 142
		var ink := GOLD if i == 0 else MINT
		var box := Rect2(822, y, 416, 130)
		draw_rect(box, Color("#254438"))
		if selected == i:
			draw_rect(box, ink, false, 2)
		_pin(self, Vector2(854, y + 32), row.mark, ink, false)
		var status := "STORY" if i == 0 else "SIDE   /   " + str(row.id).to_upper()
		if world.guide.tracked() == row.id:
			status += "     •     TRACKED"
		_text(self, Vector2(884, y + 26), status, 15, ink)
		_text(self, Vector2(884, y + 55), row.title, 25, PAPER, true)
		_text(self, Vector2(843, y + 85), row.task, 18, PAPER, false, 382)
		var detail := "Follow the gold marker"
		if i > 0:
			detail = ("Earned" if row.done else "Reward") + "   /   " + row.reward
		_text(self, Vector2(843, y + 112), detail, 16, ink)
	if rows.size() == 1:
		_text(self, Vector2(835, 326), "Meet Juniper to open side missions.", 19, MINT)
	_text(self, Vector2(829, 613), "↑ ↓   Choose       Enter   Track", 20)
	_text(self, Vector2(829, 648), "Press E at the tracked marker.", 18, MINT)
	_text(self, Vector2(48, 691), "▲   Pip          ◎   Tracked          Gold   Story          Mint   Side mission", 17)

func _pin(canvas: Control, p: Vector2, mark: String, tint: Color, active: bool) -> void:
	var radius := 16 if full else 11
	if active:
		canvas.draw_arc(p, radius + 4, 0, TAU, 36, PAPER, 2, true)
	canvas.draw_circle(p, radius + 1, INK, true, -1, true)
	canvas.draw_circle(p, radius, tint, true, -1, true)
	var font := Look.sans(true)
	var h := 20 if full else 14
	var w := font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x
	canvas.draw_string(font, p + Vector2(-w * 0.5, h * 0.36), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, h, INK)

func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

func _project(v: Vector2) -> Vector2:
	return sheet.size * 0.5 + (v - center) * zoom

func _edge(p: Vector2) -> Vector2:
	var half := sheet.size * 0.5
	var scale_xy := (p - half).abs() / (half - Vector2.ONE * (24 if full else 16))
	return half + (p - half) / maxf(1, maxf(scale_xy.x, scale_xy.y))

func _terrain() -> void:
	if rows.is_empty():
		return
	var driving: bool = world.state == "drive"
	var player := _xz(world.trolley.position if driving else world.pip.position)
	center = Vector2.ZERO if overview else Vector2(5, -9) if full else player
	zoom = 0.69 if overview else 7.3 if full else 4.4
	sheet.draw_rect(Rect2(Vector2.ZERO, sheet.size), Color("#355745"))
	if full:
		for x in range(-380, 381, 20):
			for z in range(-380, 381, 20):
				var dot := _project(Vector2(x, z))
				if Rect2(Vector2.ZERO, sheet.size).has_point(dot):
					sheet.draw_circle(dot, 1, Color("#ffffff26"))
		for hill in Layout.HILLS:
			var hill_at := _project(Vector2(hill.x, hill.y))
			for band in 4:
				var radius: float = hill.z * zoom * (1 - band * 0.21)
				sheet.draw_circle(hill_at, radius, Color("#bad77312"))
				sheet.draw_arc(hill_at, radius, 0, TAU, 40, Color("#bedb972d"), 1, true)
	for c in Layout.CLEARINGS:
		sheet.draw_circle(_project(Vector2(c.x, c.y)), c.z * zoom, Color("#516b48"))
	for border in [true, false]:
		var color := Color("#675837") if border else Color("#b99d68")
		for road in Layout.TRAILS:
			var w := maxf(1, road[2] * zoom) + (3 if border else 0)
			var a := _project(road[0])
			var b := _project(road[1])
			sheet.draw_line(a, b, color, w, true)
			sheet.draw_circle(a, w / 2, color)
			sheet.draw_circle(b, w / 2, color)
	for rock in Layout.SOLIDS:
		var at := _project(Vector2(rock.x, rock.y))
		var r: float = rock.z * zoom
		if not Rect2(Vector2.ZERO, sheet.size).grow(r).has_point(at):
			continue
		sheet.draw_circle(at, r, Color("#213e34"))
		sheet.draw_circle(at - Vector2.ONE * r * 0.13, r * 0.8, Color("#48664e"))
		if full and not overview:
			sheet.draw_arc(at, r * 0.8, PI, 1.5 * PI, 18, Color("#89a268"), 2, true)
	var pond := _project(Layout.POND_CENTER)
	sheet.draw_set_transform(pond, 0, Layout.POND_RADII)
	sheet.draw_circle(Vector2.ZERO, zoom * 1.06, Color("#a3c3a4"))
	sheet.draw_circle(Vector2.ZERO, zoom, Color("#46848f"))
	sheet.draw_circle(Vector2.ZERO, zoom * 0.82, Color("#316471"))
	sheet.draw_set_transform(Vector2.ZERO)
	if overview:
		var course := PackedVector2Array()
		for i in 401:
			course.append(_project(_xz(Course.flat_point(Course.LENGTH * i / 400, 0))))
		sheet.draw_polyline(course, Color("#b89c67"), 4, true)
		var tree := _project(Vector2(Layout.TREE.x, Layout.TREE.y))
		sheet.draw_circle(tree, Layout.TREE.z * zoom, Color("#193c2e"))
		_text(sheet, tree + Vector2(-44, 6), "Great Oak", 19)
		sheet.draw_rect(Rect2(_project(Vector2.ONE * -Layout.YARD_HALF), Vector2.ONE * Layout.YARD_HALF * 2 * zoom), Color("#baa479"), false, 1)
	elif full:
		_text(sheet, pond + Vector2(-21, 5), "Pond", 16)
		_text(sheet, _project(Vector2(9, 2)), "Workshop", 16)
		_text(sheet, _project(Vector2(21, -12)), "Race grid", 16)
	if full:
		_text(sheet, Vector2(19, 32), "N ↑", 18)
	var here := _edge(_project(player))
	var occupied := [here]
	var active: String = world.guide.tracked()
	for priority in [true, false]:
		for row in rows:
			if row.done or (row.id == active) != priority:
				continue
			var target := _edge(_project(_xz(row.at)))
			var p := target
			var gap := 39 if full else 27
			for k in 32:
				if occupied.all(func(other): return p.distance_to(other) >= gap):
					break
				p = _edge(target + Vector2.RIGHT.rotated(k * TAU / 8) * gap * (1 + floori(k / 8.0)))
			occupied.append(p)
			if priority and here.distance_to(target) > 1:
				sheet.draw_dashed_line(here, target, PAPER, 2, 6)
			if p != target:
				sheet.draw_line(target, p, PAPER, 1.5)
			_pin(sheet, p, row.mark, GOLD if row.id == "story" else MINT, priority)
	var yaw: float = world.trolley.rotation.y if driving else world.pip.yaw
	sheet.draw_circle(here, 11, INK)
	sheet.draw_set_transform(here, -yaw)
	sheet.draw_colored_polygon(PackedVector2Array([Vector2(0,-10), Vector2(7,7), Vector2(0,4), Vector2(-7,7)]), PAPER)
