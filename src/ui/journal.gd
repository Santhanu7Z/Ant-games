extends Control
## Pip's journal: how the five colonies stand with one another, and what has
## happened, by his hand or without him.
const Look = preload("res://src/ui/look.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Knot = preload("res://src/ui/relation_knot.gd")
const CELL := Vector2(86, 60)

var paper: TextureRect
var grid: Control
var entries: VBoxContainer
var scroll: ScrollContainer
var standing: Label

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.01, 0.45)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	paper = Look.picture(self, "panel_journal")
	paper.position = Vector2(70, 34)
	var heading := Look.label(paper, Look.serif(), 34, Look.INK)
	heading.text = "How things stand"
	heading.position = Vector2(56, 42)
	standing = Look.label(paper, Look.sans(), 20, Look.INK_DIM)
	standing.position = Vector2(58, 86)
	grid = Control.new()
	paper.add_child(grid)
	grid.position = Vector2(56, 126)
	var second := Look.label(paper, Look.serif(), 34, Look.INK)
	second.text = "What has happened"
	second.position = Vector2(620, 42)
	scroll = ScrollContainer.new()
	paper.add_child(scroll)
	Look.put(scroll, 620, 94, 462, 474)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	entries = VBoxContainer.new()
	entries.custom_minimum_size.x = 462
	entries.add_theme_constant_override("separation", 12)
	scroll.add_child(entries)
	Look.key_row(paper, [["J", "Close"], ["W", ""], ["S", "Turn the page"]], 56, 584)
	hide()

func open(campaign) -> void:
	standing.text = "%d race%s run, %d won.%s" % [campaign.races, "" if campaign.races == 1 else "s", campaign.wins, "" if campaign.best_time <= 0.0 else " Best time %s." % Look.clock(campaign.best_time)]
	for child in grid.get_children() + entries.get_children():
		child.queue_free()
	_table(campaign)
	if campaign.journal.is_empty():
		_entry("Nothing yet. The day is young.", "world")
	for i in range(campaign.journal.size() - 1, -1, -1):
		_entry(campaign.journal[i].text, campaign.journal[i].kind)
	scroll.scroll_vertical = 0
	Look.enter(self)

func _table(campaign) -> void:
	var ids: Array = Colonies.IDS
	# Each pair once: the first four colonies across, the last four down.
	for column in range(4):
		var top := Look.picture(grid, "crest_" + ids[column], 46)
		top.position = Vector2(140 + column * CELL.x + (CELL.x - 46) * 0.5, 0)
	for row in range(1, 5):
		var y := 54.0 + (row - 1) * CELL.y
		Look.picture(grid, "crest_" + ids[row], 46).position = Vector2(-2, y + 7)
		var who := Look.label(grid, Look.sans(true), 18, Look.INK)
		who.text = Colonies.INFO[ids[row]].name
		who.position = Vector2(50, y + 8)
		var ground := Look.label(grid, Look.sans(), 16, Look.INK_DIM)
		ground.text = "%d plots" % campaign.colonies.holdings[ids[row]]
		ground.position = Vector2(50, y + 27)
		for column in range(row):
			var cell := Knot.new()
			cell.value = campaign.colonies.relation(ids[column], ids[row])
			grid.add_child(cell)
			Look.put(cell, 140 + column * CELL.x, y, CELL.x, CELL.y)
	var ours := Look.label(grid, Look.sans(), 19, Look.INK)
	Look.put(ours, 0, 308, 480, 52)
	ours.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ours.text = "The Clover Commons holds %d plot%s of nine. %s" % [campaign.land, "" if campaign.land == 1 else "s", _worst(campaign)]
	for i in range(9):
		var leaf := Look.picture(grid, "plot", 48)
		leaf.position = Vector2(-4 + i * 44, 366)
		leaf.modulate = Color.WHITE if i < campaign.land else Color(0.3, 0.2, 0.1, 0.2)

func _worst(campaign) -> String:
	var worst: Array = ["fire", "trapjaw"]
	for a in range(5):
		for b in range(a + 1, 5):
			if campaign.colonies.relation(Colonies.IDS[a], Colonies.IDS[b]) < campaign.colonies.relation(worst[0], worst[1]):
				worst = [Colonies.IDS[a], Colonies.IDS[b]]
	return "The bitterest quarrel is between the %s and the %s." % [str(Colonies.INFO[worst[0]].name).to_lower(), str(Colonies.INFO[worst[1]].name).to_lower()]

func _entry(text: String, kind: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	entries.add_child(row)
	var mark := Look.picture(row, "crest_leafcutter" if kind != "world" else "wind", 28)
	mark.size_flags_vertical = SIZE_SHRINK_BEGIN
	var line := Look.label(row, Look.sans(), 20, Look.INK if kind != "world" else Look.INK.lerp(Look.INK_DIM, 0.6))
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_horizontal = SIZE_EXPAND_FILL

## Returns false when the journal should close.
func handle_key(key: int) -> bool:
	if key in [KEY_S, KEY_DOWN]:
		scroll.scroll_vertical += 90
	elif key in [KEY_W, KEY_UP]:
		scroll.scroll_vertical -= 90
	else:
		return key not in [KEY_J, KEY_ESCAPE, KEY_E]
	return true
