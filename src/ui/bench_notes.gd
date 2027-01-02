extends Control
## Juniper's side of the bench: how the cart measures up, what is wrong with it
## in plain words, and what can be done next.
const Look = preload("res://src/ui/look.gd")
const Build = preload("res://src/build_design.gd")
const Assembly = Build.Assembly
const StatBar = preload("res://src/ui/stat_bar.gd")
## id, name, and the values that make an empty and a full bar.
const STATS := [
	["speed", "Top speed", 3.0, 11.0], ["acceleration", "Pull", 0.8, 8.0], ["handling", "Steering", 1.2, 2.8], ["traction", "Grip", 0.62, 1.12],
	["stability", "Balance", 0.2, 1.5], ["durability", "Strength", 50.0, 150.0], ["weight", "Weight", 0.7, 2.2],
]
const ACTIONS := [["T", "Give it a push", "push"], ["B", "Build it", "build"], ["H", "Ask Juniper to start", "help"], ["Z", "Undo", "undo"]]
signal wanted(action: String)

var paper: TextureRect
var rows: Dictionary = {}
var titles := []
var remarks: Label
var heading: Label
var actions: Dictionary = {}
var _before: Dictionary = {}

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	paper = Look.picture(self, "panel_notes")
	heading = Look.label(paper, Look.serif(), 27, Look.INK)
	heading.text = "How it looks"
	heading.position = Vector2(38, 38)
	for i in range(STATS.size()):
		var y := 80.0 + i * 27.0
		# The mark is burnt into a little slice of wood.
		Look.picture(paper, "chip", 28).position = Vector2(33, y - 2)
		var glyph := Look.picture(paper, "stat_" + STATS[i][0], 18)
		glyph.position = Vector2(38, y + 3)
		glyph.self_modulate = Look.CREAM
		var title := Look.label(paper, Look.sans(), 18, Look.INK)
		titles.append(title)
		title.text = STATS[i][1]
		title.position = Vector2(66, y - 1)
		var bar := StatBar.new()
		paper.add_child(bar)
		Look.put(bar, 150, y + 6, 122, 12)
		rows[STATS[i][0]] = bar
	Look.picture(paper, "divider", 246).position = Vector2(32, 276)
	remarks = Look.label(paper, Look.sans(), 17, Look.INK)
	Look.put(remarks, 38, 288, 240, 90)
	remarks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	remarks.add_theme_constant_override("line_spacing", -1)
	for i in range(ACTIONS.size()):
		_action(ACTIONS[i], 384.0 + i * 42.0)

	_action(["Enter","Fit or remove","fit"],384.)
	_action(["V","Back to cart","cart"],468.)
	cart_mode()

func _action(spec: Array, y: float) -> void:
	var row := Look.picture(paper, "strip_hot")
	Look.put(row, 26, y, 256, 46)
	row.self_modulate.a = 0.0
	row.mouse_filter = MOUSE_FILTER_STOP
	Look.key(row, spec[0], 32, "bench").position = Vector2(12, 6)
	var line := Look.label(row, Look.sans(true), 20, Look.INK)
	line.text = spec[1]
	line.position = Vector2(82 if spec[0] == "Enter" else 54, 9)
	row.mouse_entered.connect(func(): row.self_modulate.a = 1.0)
	row.mouse_exited.connect(func(): row.self_modulate.a = 0.0)
	row.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			wanted.emit(spec[2]))
	actions[spec[2]] = row

func has_point(at: Vector2) -> bool:
	return Rect2(position, paper.size).has_point(at)

func open(design: Dictionary) -> void:
	_before = Build.stats(design)

func refresh(design: Dictionary, can_undo: bool) -> void:
	var now := Build.stats(design)
	if _before.get("ground_points", []).is_empty():
		_before = now   # nothing worth comparing with yet
	for spec in STATS:
		var share := inverse_lerp(spec[2], spec[3], float(now.get(spec[0], spec[2])))
		var old := inverse_lerp(spec[2], spec[3], float(_before.get(spec[0], now.get(spec[0], spec[2]))))
		var gain := share - old
		var color := Look.INK_DIM if absf(gain) < 0.01 or spec[0] == "weight" else (Look.GOOD if gain > 0 else Look.BAD)
		rows[spec[0]].aim(share, old, color)
	var problems := Assembly.problems(design)
	var lines: Array[String] = problems if not problems.is_empty() else Assembly.warnings(design)
	remarks.text = "\n".join(lines.slice(0, 3)) if not lines.is_empty() else "Nothing wrong with it that I can see."
	remarks.add_theme_color_override("font_color", Look.BAD if not problems.is_empty() else Look.INK)
	actions.build.modulate.a = 1.0 if problems.is_empty() or design.get("parts", []).is_empty() else 0.45
	actions.undo.modulate.a = 1.0 if can_undo else 0.45

func cart_mode() -> void:
	heading.text = "How it looks"
	for i in STATS.size():
		titles[i].text = STATS[i][1]
	for id in actions:
		actions[id].visible = id not in ["fit","cart"]

const WATER := [
	["pull","Speed",7.,11.], ["stroke","Stroke",1.,5.], ["turn","Carve",8.,27.],
	["grip","Tracking",2.,8.], ["stability","Balance",.4,1.4],
	["stun","Recovery",2.5,.2], ["jet","Surge",4.,10.]
]

func water_test(plan: Dictionary, previous: Dictionary) -> void:
	const Boats = preload("res://src/vehicles/catalogue/boats.gd")
	heading.text = "On the water"
	var ready := plan.has("hull")
	var stats := Boats.stats(plan) if ready else {}
	var old := Boats.stats(previous) if previous.has("hull") else stats
	for i in WATER.size():
		var spec: Array = WATER[i]
		titles[i].text = spec[1]
		var share := inverse_lerp(spec[2],spec[3],stats.get(spec[0],spec[2]))
		var mark := inverse_lerp(spec[2],spec[3],old.get(spec[0],spec[2]))
		rows[STATS[i][0]].aim(share,mark,Look.INK_DIM if is_equal_approx(share,mark) else (Look.GOOD if share>mark else Look.BAD))
	for id in actions:
		actions[id].visible = id in ["build","fit","cart"]
	actions.build.modulate.a = 1. if ready else .45
	remarks.add_theme_color_override("font_color",Look.INK if ready else Look.BAD)
	remarks.text = "Bring me a hull. There's a curl of bark on the path west of the Oak."
	if ready:
		remarks.text = "Ready for Lotus Landing.\n" + ", ".join(plan.values().map(preload("res://src/mission/finds.gd").title))
