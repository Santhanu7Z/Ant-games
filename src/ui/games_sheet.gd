extends Control
## A field journal spread. Draw on a fixed design grid for all window sizes.
const Look = preload("res://src/ui/look.gd")
const Games = preload("res://src/mission/games.gd")
const Ink := Look.INK
const Gold := Look.GOLD
const Paper := Look.CREAM
const Rust := Color("#b84428")
const Pine := Color("#184b42")
var board
var _sans := Look.sans(true)
var zoom := 1.0
var origin := Vector2.ZERO

func _gui_input(event: InputEvent) -> void:
	if board.match_game != null or get_tree().paused:
		return
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		var p: Vector2 = (event.position - origin) / zoom
		var index := floori((p.y - (465 if board.chapter >= 0 else 138)) / 51)
		if index >= 0 and index < board.rows().size() and absf(p.x - (640 if board.chapter >= 0 else 826)) < 297:
			board.choice = index
			if event is InputEventMouseButton:
				board.key(KEY_LEFT if p.x < 720 and board.chapter < 0 and index in [1,2,5,6,7] and index < board.rows().size()-1 else KEY_ENTER)
			queue_redraw()

func _text(s: String, x: float, y: float, pt := 24, tint := Paper, title := false) -> void:
	var font := Look.serif() if title else _sans
	draw_string(font, Vector2(x - 620, y), s, HORIZONTAL_ALIGNMENT_CENTER, 1240, pt, tint)

func _draw() -> void:
	if board == null or board.guests.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.09, 0.08, 0.88))
	zoom = minf(size.x / 1280, size.y / 720)
	origin = (size - Vector2(1280, 720) * zoom) / 2
	draw_set_transform(origin, 0, Vector2.ONE * zoom)
	if board.match_game != null:
		_course(board.match_game)
		return
	var c = board.world.campaign
	draw_rect(Rect2(94, 46, 1092, 628), Paper)
	draw_rect(Rect2(106, 58, 1068, 604), Color("#bb9460"), false, 2)
	var chapter: int = board.chapter
	var x := 826
	var y := 138
	if chapter >= 0:
		var page: Array = board.CHAPTERS[chapter]
		_text("THE GREAT OAK     /     %02d" % (chapter + 1), 640, 133, 20, Rust)
		_text(page[0], 640, 221, 54, Pine, true)
		var top := 292
		for line in page[1].split("\n"):
			_text(line, 640, top, 26, Ink)
			top += 43
		if chapter == 4:
			_text(c.flags.verdict + " Ember", 640, 422, 23, Rust)
		x = 640
		y = 465
	else:
		draw_rect(Rect2(118, 70, 366, 508), Pine)
		_text("The Games", 301, 131, 46, Gold, true)
		_text("%d / 10 HELD    ·    %s" % [c.land, Games.LEVELS[c.difficulty].to_upper()], 301, 169, 18)
		for i in Games.PLOTS.size():
			var tint := Gold if i < c.land else Color("#b4c8b4")
			draw_circle(Vector2(159, 207 + i * 37), 6, tint, i < c.land, -1 if i < c.land else 2, true)
			_text(Games.PLOTS[i], 306, 214 + i * 37, 22, tint)
		_text("Boats  3     /     Gliders  6     /     Boxing  8", x, 120, 26, Ink, true)
	for row in board.rows().size():
		var active: bool = board.choice == row
		draw_rect(Rect2(x - 297, y, 594, 47), Rust if active else Color("#ebdab6"))
		_text(board.rows()[row], x, y + 32, 22, Paper if active else Ink)
		y += 51
	_text(board.notice if chapter < 0 and board.notice != "" else "Arrows to choose     ·     Enter to select     ·     Esc to leave", 640, 632, 21, Pine)

func _course(g) -> void:
	var flying: bool = g.sport == 2
	var boxing: bool = g.sport == 3
	var other: String = board.rival.capitalize()
	draw_rect(Rect2(0, 0, 1280, 720), Pine)
	if boxing:
		draw_rect(Rect2(0, 225, 1280, 360), Color("#73873f"))
		for row in 3:
			draw_line(Vector2(0, 260 + row * 60), Vector2(1280, 260 + row * 60), Color("#ecac68"), 7)
		_text(g.cue(), 640, 176, 56, Gold, true)
		_boxer(460 + (75 if g.countered else 0), 1, Gold, g.countered, g.guarding or g.blocked)
		_boxer(820 - (75 if g.cycle >= 1 and g.cycle < 1.25 else 0), -1, Rust, g.cycle >= 1 and g.cycle < 1.25, g.cue() == "Guard!")
		_text("Pip   %d     /     %d   %s          %ds" % [g.score, g.against, other, ceili(45 - g.time)], 640, 63, 32)
		_text("Hold S to guard   ·   Release and tap Space to counter   ·   First to five", 640, 660)
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color("#89cbd2") if flying else Color("#237a78"))
		for i in 80:
			var p := Vector2(posmod(i * 197, 1280), fposmod(i * 89 + g.distance * 46, 830) - 55)
			if flying:
				draw_circle(p, 26 + i % 5 * 9, Color(1, 1, 0.92, 0.19))
			else:
				draw_arc(p, 17, 0.45, 2.7, 10, Color(0.75, 1, 1, 0.42), 2, true)
		for side in [-1, 1]:
			for i in 14:
				var p := Vector2(640 + side * (552 + i % 3 * 21), fposmod(i * 71 + g.distance * 46, 994) - 130)
				draw_circle(p, 78, Color("#63944a") if i % 2 else Pine)
		if flying and g.distance < 8:
			var top: float = 495 + g.distance * 65
			draw_line(Vector2(0, top + 100), Vector2(810, top), Color("#824933"), 95, true)
			for i in 11:
				draw_circle(Vector2(i * 72, top + 42 + 56 * sin(i)), 85, Color("#497538") if i % 2 else Color("#759e39"))
			_text("Great Oak   ·   Crown", 345, top + 62, 26, Paper, true)
		for i in g.GATES.size():
			var p := Vector2(640 + 442 * g.GATES[i], 472 - ((i + 1) * 10 - g.distance) * 46)
			draw_line(p - Vector2(141, 0), p + Vector2(141, 0), Color(1, 0.9, 0.4, 0.7), 7)
			for side in [-141, 141]:
				draw_circle(p + Vector2(side, 0), 18, Rust)
				draw_circle(p + Vector2(side, 0), 12, Gold)
		var finish: float = 472 - (g.FINISH - g.distance) * 46
		for i in 32:
			draw_rect(Rect2(40 * i, finish, 40, 20), Ink if i % 2 else Paper)
		var leap := 0.0
		if flying:
			leap = 62.0 * sin(PI * clampf(g.time / 1.6, 0, 1))
			if g.time >= 0:
				draw_circle(Vector2(640 + g.lane * 442, 492), 23, Color(0,0,0,0.18))
		var ry := clampf(472 - leap - (g.opponent - g.distance) * 46, 171, 560)
		_craft(Vector2(640 + g.rival_lane * 442, ry), Rust, flying, (g.wing + 1) % 3, 1 - g.tail, other, 0)
		_craft(Vector2(640 + g.lane * 442, 472 - leap), Gold, flying, g.wing, g.tail, "Pip", g.drift * 0.18)
		draw_rect(Rect2(0, 0, 1280, 85), Pine)
		_text("%s     ·     Pip %d     /     %s %d     ·     %d gates" % [Games.SPORTS[g.sport], g.distance, other, g.opponent, g.hits], 640, 53, 28)
		draw_rect(Rect2(0, 624, 1280, 96), Pine)
		_text("A / D steer    ·    Hold Space to dive    ·    Gates restore lift    ·    Height %d" % g.height if flying else "A / D steer    ·    Hold Space to paddle    ·    Pass between the buoys for speed", 640, 681, 24)
	if g.time < 0:
		draw_circle(Vector2(640, 326), 59, Pine)
		_text(str(ceili(-g.time)), 640, 349, 72, Gold, true)

func _craft(p: Vector2, tint: Color, flying: bool, wing: int, tail: int, label: String, bank: float) -> void:
	draw_set_transform(origin + p * zoom, bank, Vector2.ONE * zoom)
	if flying:
		var span := 102 - wing * 7
		var fabric: Color = [Color("#87a13d"), Paper, Color(0.86, 1, 1, 0.72)][wing]
		for side in [-1, 1]:
			var tip := Vector2(span * side, 25)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-46), tip, Vector2(0,9)]), fabric)
			draw_line(Vector2(0,-46), tip, Ink, 4, true)
			draw_line(Vector2(0,7), tip, tint, 7, true)
			var knot := tip * 0.57 + Vector2(0,-20)
			var tight: bool = board.match_game.band == 1 if label == "Pip" else false
			draw_line(Vector2(0,8), knot, Color("#ac7847"), 3, true)
			if not tight:
				draw_line(Vector2(0,16), knot, Color("#ac7847"), 2, true)
		draw_line(Vector2.ZERO, Vector2(0,53), Ink, 5)
		for i in 6:
			draw_line(Vector2(0,32 + i * 4), Vector2(19 if tail else -12,44 + i * 4), Paper, 4)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(0,-53),Vector2(32,-4),Vector2(18,49),Vector2(-18,49),Vector2(-32,-4)]), tint)
		draw_line(Vector2(-44,-14), Vector2(44,14), Ink, 6)
		for side in [-1,1]:
			draw_line(Vector2(16 * side,46), Vector2(39 * side,82), Color(1,1,1,0.6), 4)
	for i in 3:
		draw_circle(Vector2(0, i * 16 - 21), 13, Ink)
	draw_circle(Vector2(0,-18), 9, tint)
	draw_set_transform(origin, 0, Vector2.ONE * zoom)
	draw_rect(Rect2(p.x - 58, p.y - 85,116,32), Pine)
	_text(label, p.x, p.y - 62, 18)

func _boxer(x: float, side: int, tint: Color, strike: bool, guard: bool) -> void:
	var head := Vector2(x,328)
	for i in [-1,1]:
		var end := head + Vector2(i * 43,-88)
		draw_line(head,end,Ink,6)
		draw_circle(end,9,Ink)
		draw_line(head + Vector2(0,112), head + Vector2(i * 62,197), Ink, 16, true)
	draw_circle(head + Vector2(-side * 35,110),57,Ink)
	draw_circle(head + Vector2(0,64),36,Ink)
	draw_circle(head,53,Ink)
	draw_circle(head + Vector2(side * 22,-8),13,Paper)
	draw_circle(head + Vector2(side * 27,-8),8,Ink)
	for i in 2:
		var glove := head + Vector2(side * (57 + i * 33), (0 if guard else 54) + i * 22)
		if strike and i:
			glove = head + Vector2(200 * side,0)
		draw_line(head + Vector2(0,64),glove,Ink,17,true)
		draw_circle(glove,33,tint)
		draw_circle(glove - Vector2(9,12),8,Color(1,1,1,0.4))
