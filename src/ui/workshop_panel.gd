extends Control
## Juniper's bench notes: three choices, and what each does to seven qualities.
## Bars are measured against the best and worst cart that can be built at all.
const Look = preload("res://src/ui/look.gd")
const Build = preload("res://src/build_design.gd")
const StatBar = preload("res://src/ui/stat_bar.gd")
## What Juniper would tell you about each part. Two short lines at most.
const NOTES := {
	"Twig": "Does the job. Hard to break.", "Leaf": "Light and quick to turn. Tears.", "Matchstick": "Fast in a straight line. Splits.",
	"Button": "Light, and rolls true.", "Cap": "Grips in the mud. A bit slow.", "Washer": "Fast and tough. Slides on moss.",
	"Thread": "Pulls evenly all the way.", "Seed": "Slow to start, then very fast.", "Spring": "Quick away, then it runs down.",
}
const STATS := [
	["speed", "Top speed"], ["acceleration", "Acceleration"], ["handling", "Handling"], ["traction", "Traction"],
	["stability", "Stability"], ["durability", "Durability"], ["weight", "Weight"],
]
signal picked(slot: int, kind: String)

var paper: TextureRect
var slot_rows: Array = []
var stat_rows: Dictionary = {}
var _ranges: Dictionary = {}
var _before: Dictionary = {}

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	paper = Look.picture(self, "panel_workshop")
	paper.position = Vector2(756, 26)
	var heading := Look.label(paper, Look.serif(), 33, Look.INK)
	heading.text = "Juniper's bench"
	heading.position = Vector2(46, 36)
	for i in range(Build.SLOTS.size()):
		_slot_row(i, 90.0 + i * 98.0)
	Look.picture(paper, "divider", 400).position = Vector2(50, 380)
	for i in range(STATS.size()):
		_stat_row(STATS[i][0], STATS[i][1], 397.0 + i * 28.5)
	Look.key_row(paper, [["Enter", "Build it"], ["Esc", "Leave"], ["A", ""], ["D", "Turn"]], 42, 604)
	hide()

func _slot_row(index: int, y: float) -> void:
	var slot: String = Build.SLOTS[index]
	Look.key(paper, str(index + 1), 32).position = Vector2(42, y + 2)
	var chosen := Look.label(paper, Look.serif(), 23, Look.INK)
	chosen.position = Vector2(84, y + 1)
	var trade := Look.label(paper, Look.sans(), 17, Look.INK)
	Look.put(trade, 84, y + 30, 172, 60)
	trade.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trade.add_theme_constant_override("line_spacing", -2)
	var cards: Dictionary = {}
	var options := Build.options(slot)
	for i in range(options.size()):
		var card := Look.picture(paper, "card", 72)
		card.position = Vector2(464 - 69 * (options.size() - i), y + 6)
		card.mouse_filter = MOUSE_FILTER_STOP
		var kind := str(options[i])
		card.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				picked.emit(index, kind))
		var image := Look.picture(card, "part_" + kind.to_lower(), 52)
		image.position = Vector2(10, 9)
		cards[kind] = {"card": card, "image": image}
	slot_rows.append({"slot": slot, "chosen": chosen, "trade": trade, "cards": cards})

func _stat_row(id: String, title: String, y: float) -> void:
	var glyph := Look.picture(paper, "stat_" + id, 23)
	glyph.position = Vector2(48, y + 1)
	glyph.self_modulate = Look.INK
	var title_label := Look.label(paper, Look.sans(), 19, Look.INK)
	title_label.text = title
	title_label.position = Vector2(80, y - 1)
	var bar := StatBar.new()
	paper.add_child(bar)
	Look.put(bar, 194, y + 6, 190, 13)
	var change := Look.label(paper, Look.sans(true), 19, Look.INK)
	change.position = Vector2(396, y - 1)
	stat_rows[id] = {"bar": bar, "change": change, "glyph": glyph, "title": title_label}

func open(design: Dictionary, inventory: Dictionary) -> void:
	_measure()
	_before = Build.stats(design)
	Look.enter(self, Vector2(40, 0), 0.34)
	refresh(design, inventory)

func refresh(design: Dictionary, inventory: Dictionary) -> void:
	for row in slot_rows:
		var kind := str(design[row.slot])
		row.chosen.text = Look.PART_NAMES.get(kind, kind)
		row.trade.text = NOTES.get(kind, "")
		for option in row.cards:
			var owned: bool = Build.count_part(inventory, option) > 0
			row.cards[option].card.texture = Look.art("card_hot" if option == kind else "card")
			row.cards[option].card.self_modulate = Color.WHITE if owned else Color(1, 1, 1, 0.5)
			row.cards[option].image.modulate = Color.WHITE if owned else Color(0.25, 0.17, 0.1, 0.25)
	var now := Build.stats(design)
	var y := 397.0
	for id in stat_rows:
		var row: Dictionary = stat_rows[id]
		for part in row.values():
			part.visible = now.has(id)
		if not now.has(id):
			continue
		for part in row:
			row[part].position.y = y + {"bar": 6.0, "glyph": 1.0}.get(part, -1.0)
		y += 28.5
		var span: Vector2 = _ranges[id]
		var width := maxf(0.001, span.y - span.x)
		var share := (float(now[id]) - span.x) / width
		var old := (float(_before.get(id, now[id])) - span.x) / width
		var gain := share - old
		# More weight is neither better nor worse, so it stays ink.
		var color := Look.INK_DIM if absf(gain) < 0.01 or id == "weight" else (Look.GOOD if gain > 0 else Look.BAD)
		row.bar.aim(share, old, color)
		row.change.text = "" if absf(gain) < 0.01 else "%s%d" % ["+" if gain > 0 else "\u2212", maxi(1, roundi(absf(gain) * 10.0))]
		row.change.add_theme_color_override("font_color", color)

func _measure() -> void:
	_ranges.clear()
	for a in Build.options("chassis"):
		for b in Build.options("wheels"):
			for c in Build.options("propulsion"):
				var stats := Build.stats({"chassis": a, "wheels": b, "propulsion": c})
				for id in stats:
					var value := float(stats[id])
					var span: Vector2 = _ranges.get(id, Vector2(value, value))
					_ranges[id] = Vector2(minf(span.x, value), maxf(span.y, value))
