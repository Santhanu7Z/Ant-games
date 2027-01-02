extends Control
## The finds at the bench: grouped by what they can do, with a picture, a count
## and what Juniper has to say about the one under the pointer.
const Look = preload("res://src/ui/look.gd")
const Finds = preload("res://src/mission/finds.gd")
const COLUMNS := 3
const CARD := 86.0
const VIEW := Rect2(34, 148, 264, 344)

var icons
var paper: TextureRect
var group: int = 0
var selected: int = 0
var ids: Array = []
var cards: Array = []
var tabs: Array = []
var boat_tab: TextureRect
var boat_label: Label
var marine := false
var window: Control
var sheet: Control
var title: Label
var note: Label
var _quest
var _scroll: float = 0.0

func build(icon_maker) -> void:
	icons = icon_maker
	mouse_filter = MOUSE_FILTER_IGNORE
	paper = Look.picture(self, "panel_shelf")
	var heading := Look.label(paper, Look.serif(), 27, Look.INK)
	heading.text = "What we've got"
	heading.position = Vector2(40, 38)
	for i in range(Finds.GROUPS.size()):
		var backing := Look.picture(paper, "tab", 64)
		var tab := Look.label(paper, Look.sans(true), 17, Look.INK)
		tab.text = Finds.GROUPS[i].name
		tab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tab.set_meta("backing", backing)
		tabs.append(tab)
	boat_tab = Look.picture(paper, "tab", 64)
	boat_tab.position = Vector2(232,108)
	boat_label = Look.label(boat_tab, Look.sans(true), 17, Look.INK)
	boat_label.text = "Boat"
	boat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boat_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Look.put(boat_label,0,-1,64,28)
	boat_tab.hide()
	window = Control.new()
	window.clip_contents = true
	window.mouse_filter = MOUSE_FILTER_IGNORE
	paper.add_child(window)
	Look.put(window, VIEW.position.x, VIEW.position.y, VIEW.size.x, VIEW.size.y)
	sheet = Control.new()
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	window.add_child(sheet)
	Look.picture(paper, "divider", 262).position = Vector2(34, 494)
	title = Look.label(paper, Look.serif(), 21, Look.INK)
	title.position = Vector2(40, 502)
	note = Look.label(paper, Look.sans(), 16, Look.INK)
	Look.put(note, 40, 532, 260, 76)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_constant_override("line_spacing", 2)

func refresh(quest) -> void:
	_quest = quest
	boat_tab.texture = Look.art("tab_hot" if marine else "tab")
	boat_label.add_theme_color_override("font_color", Look.CREAM if marine else Look.INK)
	for i in range(tabs.size()):
		var some: bool = i == 0 or _owned().any(func(id): return Finds.GROUPS[i].id in Finds.groups_of(id))
		var at := Vector2(34 + (i % 4) * 66, 76 + (i / 4) * 32)
		var backing: TextureRect = tabs[i].get_meta("backing")
		backing.texture = Look.art("tab_hot" if not marine and i == group else "tab")
		backing.position = at
		backing.modulate.a = 1.0 if some else 0.45
		tabs[i].modulate.a = 1.0 if some else 0.45
		tabs[i].add_theme_color_override("font_color", Look.CREAM if not marine and i == group else Look.INK)
		Look.put(tabs[i], at.x, at.y - 1, 64, 28)
	ids = Finds.Boats.SOCKET.keys() if marine else _owned().filter(func(id): return group == 0 or Finds.GROUPS[group].id in Finds.groups_of(id))
	selected = clampi(selected, 0, maxi(0, ids.size() - 1))
	while cards.size() < ids.size():
		cards.append(_card(cards.size()))
	for i in range(cards.size()):
		var card: Dictionary = cards[i]
		card.back.visible = i < ids.size()
		if i >= ids.size():
			continue
		var left: int = quest.left(ids[i])
		var status: String = quest.boat_status(ids[i]) if marine else ""
		if marine:
			left = int(status in ["Fit","Fitted"])
		card.image.texture = icons.icon(ids[i])
		# Clear finds are laid over themselves, or they read as missing pictures.
		for layer in card.dense:
			layer.texture = card.image.texture
			layer.visible = left > 0
		card.shade.texture = card.image.texture
		card.shade.visible = left > 0
		# All of them are on the cart: an empty pocket, and it says so.
		card.image.modulate = Color.WHITE if left > 0 else Color(0.7, 0.55, 0.4, 0.45)
		card.count.text = str(left) if left > 1 else ("" if left > 0 else ("On Boat" if ids[i] in quest.boat.values() else "on cart"))
		card.count.position = Vector2(62, 54) if left > 0 else Vector2(19, 58)
		card.count.add_theme_font_size_override("font_size", 18 if left > 0 else 15)
		if marine and status != "Fit":
			card.count.text = status
			card.count.position = Vector2(15,62)
			card.count.add_theme_font_size_override("font_size",15)
		card.spent = left <= 0
	show_note()

func _owned() -> Array:
	var out: Array = []
	for find_group in Finds.GROUPS:
		for id in _quest.inventory:
			if id not in out and _quest.has(id) and find_group.id in Finds.groups_of(id):
				out.append(id)
	if "thread" not in out:
		out.append("thread")
	return out

func _card(index: int) -> Dictionary:
	var back := Look.picture(sheet, "card", CARD)
	back.position = Vector2(index % COLUMNS, index / COLUMNS) * Vector2(CARD + 1.0, CARD)
	# A soft shade behind it keeps white finds visible on pale paper.
	var shade := _picture(back, 17, 17)
	shade.name = "Shade"
	shade.modulate = Color(0.25, 0.14, 0.05, 0.5)
	var image := _picture(back, 14, 12)
	var dense: Array = [_picture(back, 14, 12), _picture(back, 14, 12)]
	var count := Look.label(back, Look.sans(true), 18, Look.INK)
	count.position = Vector2(62, 54)
	return {"back": back, "image": image, "dense": dense, "shade": shade, "count": count, "spent": false}

func _picture(back: Control, x: float, y: float) -> TextureRect:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter = MOUSE_FILTER_IGNORE
	image.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	back.add_child(image)
	Look.put(image, x, y, 58, 58)
	return image

func show_note() -> void:
	for i in range(ids.size()):
		cards[i].back.texture = Look.art("card_hot" if i == selected else ("pocket" if cards[i].spent else "card"))
	title.text = Finds.title(ids[selected]) if not ids.is_empty() else ""
	note.text = Finds.note(ids[selected]) if not ids.is_empty() else "Nothing like that yet."

	if marine and not ids.is_empty():
		note.text = Finds.Boats.SOCKET[current()].capitalize() + "  ·  " + Finds.Boats.EFFECT[current()]

func current() -> String:
	return ids[selected] if not ids.is_empty() else ""

## Show a find that has been taken up, wherever it is on the shelf.
func select(id: String) -> void:
	if id not in ids:
		group = 0
		refresh(_quest)
	if id in ids:
		selected = ids.find(id)
		move(Vector2i.ZERO)

func choose_group(index: int) -> void:
	group = posmod(index, tabs.size())
	selected = 0
	_scroll = 0.0
	refresh(_quest)

func move(by: Vector2i) -> void:
	var to := selected + by.x + by.y * COLUMNS
	if to >= 0 and to < ids.size():
		selected = to
		var top := floorf(selected / float(COLUMNS)) * CARD
		_scroll = clampf(_scroll, top + CARD - VIEW.size.y, top)
		show_note()

func scroll(amount: float) -> void:
	_scroll += amount

func has_point(at: Vector2) -> bool:
	return Rect2(position, paper.size).has_point(at)

## Index of the card at a point on the screen, or -1.
func card_at(at: Vector2) -> int:
	var p := at - position
	if not VIEW.has_point(p):
		return -1
	p -= VIEW.position + sheet.position
	var i := int(p.y / CARD) * COLUMNS + int(p.x / (CARD + 1.0))
	return i if p.x < COLUMNS * (CARD + 1.0) and i < ids.size() else -1

func tab_at(at: Vector2) -> int:
	for i in range(tabs.size()):
		if Rect2(tabs[i].position, tabs[i].size).grow(7).has_point(at - position):
			return i
	return -1

func _process(delta: float) -> void:
	var tall := ceilf(ids.size() / float(COLUMNS)) * CARD
	_scroll = clampf(_scroll, 0.0, maxf(0.0, tall - VIEW.size.y))
	sheet.position.y = lerpf(sheet.position.y, -_scroll, minf(1.0, delta * 14.0))
