extends Control
## Shared by the title and pause menus. All slot paths come from Saves.
const Saves = preload("res://src/saves.gd")
const Look = preload("res://src/ui/look.gd")
const HideButton = preload("res://src/ui/hide_button.gd")
signal closed
signal load_requested(path: String)
var world
var page := Saves.AUTO
var layout: Control
var message: Label
var dialog: Control
var previous: Control
var demo: Array = []
var directory := Saves.DIR

func open(owner_world, staged := []) -> void:
	world = owner_world
	demo = staged
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.065, 0.045, 0.023, 0.78)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var first := Saves.FIRST if world != null else Saves.AUTO
	if world == null and demo.is_empty() and Saves.listed(directory).is_empty():
		for candidate in range(Saves.QUICK, Saves.FIRST + Saves.MANUAL_PAGES):
			if Saves.page_entries(candidate, directory).any(func(item): return item.occupied):
				first = candidate
				break
	display(first)

func _button(parent: Control, title: String, action: Callable, rect: Rect2, enabled := true) -> Button:
	var b := HideButton.button(parent, title, action, rect.size.y, rect.size.x)
	b.position = rect.position
	b.size = rect.size
	b.disabled = not enabled
	b.add_theme_font_size_override("font_size", 19)
	return b

func _text(parent: Control, value: String, rect: Rect2, font: Font, pixels: int, color: Color) -> Label:
	var label := Look.label(parent, font, pixels, color)
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Look.put(label, rect.position.x, rect.position.y, rect.size.x, rect.size.y)
	return label

func _canvas() -> Control:
	var base := Control.new()
	add_child(base)
	base.set_anchors_preset(PRESET_CENTER)
	base.position = (size - Vector2(1280, 720)) * 0.5
	base.size = Vector2(1280, 720)
	return base

func display(which: int, note := "") -> void:
	page = which
	if layout:
		layout.hide()
		layout.queue_free()
	layout = _canvas()
	_button(layout, "Back", closed.emit, Rect2(64, 32, 138, 46))
	_text(layout, "Save & Load" if world else "Load Game", Rect2(340, 15, 600, 62), Look.serif(), 44, Look.CREAM)
	var writable: bool = world != null and world.can_save_slot()
	if world:
		_button(layout, "Quick save   F5", _quick, Rect2(1002, 32, 211, 46), writable)
	var tabs := ["Manual", "Auto", "Quick"]
	var pages := [Saves.FIRST, Saves.AUTO, Saves.QUICK]
	var focus: Button
	for i in tabs.size():
		var selected: bool = page == pages[i] or (i == 0 and page >= Saves.FIRST)
		var b := _button(layout, tabs[i], display.bind(pages[i]), Rect2(338 + i * 204, 84, 196, 46))
		if selected:
			b.set_meta("active_tab", true)
			focus = b
	var entries := demo if page == Saves.AUTO and not demo.is_empty() else Saves.page_entries(page, directory)
	for i in Saves.SLOTS_PER_PAGE:
		var item: Dictionary = entries[i] if i < entries.size() else {}
		var first := _card(item, i, writable)
		if first != null and focus != null and focus.text in tabs:
			focus = first
	if page >= Saves.FIRST:
		for i in Saves.MANUAL_PAGES:
			var b := _button(layout, str(i + 1), display.bind(i + Saves.FIRST), Rect2(357 + i * 63, 607, 60, 44))
			if i + Saves.FIRST == page:
				b.set_meta("active_tab", true)
	message = _text(layout, note, Rect2(30, 660, 1220, 36), Look.sans(true), 21, Look.CREAM)
	if note == "":
		if world and not writable:
			message.text = "Save while exploring on foot, outside a conversation."
		elif page == Saves.AUTO:
			message.text = "The latest autosave and your last five race checkpoints."
		elif page == Saves.QUICK:
			message.text = "F5 saves to an empty slot or replaces the oldest unlocked quicksave."
		else:
			message.text = "Page %d of %d    ·    Lock a file to protect it from changes." % [page - 1, Saves.MANUAL_PAGES]
	focus.grab_focus()

func _card(item: Dictionary, i: int, writable: bool) -> Button:
	var card := Look.picture(layout, "panel_menu")
	Look.put(card, 48 + 396 * (i % 3), 143 + 230 * (i / 3), 392, 227)
	var valid: bool = item.get("valid", item.has("land"))
	var locked: bool = item.get("locked", false)
	var used: bool = item.get("occupied", valid)
	var title: String = item.get("name", "Autosave")
	if page == Saves.QUICK:
		title += " %d" % (i + 1)
	_text(card, title, Rect2(22, 16, 201, 36), Look.serif(), 25, Look.INK)
	var preview := TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(preview)
	Look.put(preview, 36, 56, 176, 99)
	var encoded = item.get("image", "")
	if encoded is String and not encoded.is_empty() and encoded.length() < 250000:
		var image := Image.new()
		if image.load_jpg_from_buffer(Marshalls.base64_to_raw(encoded)) == OK:
			preview.texture = ImageTexture.create_from_image(image)
	if preview.texture == null:
		var leaf := Look.picture(card, "crest_leafcutter", 72)
		leaf.position = Vector2(87, 68)
		leaf.modulate.a = 0.9 if valid else 0.28
	var status := "Unreadable" if used else "Empty slot"
	if valid:
		var races: int = item.get("races", 0)
		status = "%d %s   ·   %d %s" % [item.land, "territory" if item.land == 1 else "territories", races, "race" if races == 1 else "races"]
	_text(card, status, Rect2(20, 157, 208, 25), Look.sans(true), 18, Look.INK)
	if item.get("stamp", 0) > 0:
		var local := int(item.stamp) + int(Time.get_time_zone_from_system().bias) * 60
		_text(card, Time.get_datetime_string_from_unix_time(local, true).left(16), Rect2(20, 181, 208, 22), Look.sans(), 16, Look.INK_DIM)
	var first: Button
	var y := 31 if page >= Saves.FIRST and world != null else (91 if page == Saves.AUTO else 52)
	if page >= Saves.FIRST and world:
		var save := _button(card, "Save", _request.bind("Save", item), Rect2(227, y, 138, 40), writable and not locked)
		if not save.disabled:
			first = save
		y += 42
	var read := _button(card, "Load", _request.bind("Load", item), Rect2(227, y, 138, 40), valid)
	if valid and first == null:
		first = read
	if page != Saves.AUTO:
		_button(card, "Delete", _request.bind("Delete", item), Rect2(227, y + 42, 138, 40), used and not locked)
		_button(card, "Unlock" if locked else "Lock", _request.bind("Lock", item), Rect2(227, y + 84, 138, 40), used)
	return first

func _quick() -> void:
	var ok: bool = world.quick_save()
	display(Saves.QUICK, "Quick saved." if ok else "Could not save. Check free space and locked slots.")

func _request(action: String, item: Dictionary) -> void:
	if action == "Lock" or (action == "Save" and not item.occupied) or (action == "Load" and world == null):
		_apply(action, item)
		return
	previous = get_viewport().gui_get_focus_owner()
	layout.hide()
	dialog = _canvas()
	var sheet := Look.picture(dialog, "panel_menu")
	Look.put(sheet, 325, 220, 630, 280)
	var question := "Replace this save?" if action == "Save" else "Delete this save?"
	if action == "Load":
		question = "Leave this game and load?"
	_text(sheet, question, Rect2(35, 46, 560, 52), Look.serif(), 32, Look.INK)
	_text(sheet, item.name + "   ·   " + ("Unsaved progress will be lost." if action == "Load" else "This cannot be undone."), Rect2(30, 101, 570, 38), Look.sans(), 21, Look.INK)
	_button(sheet, action, _apply.bind(action, item), Rect2(330, 167, 213, 56))
	_button(sheet, "Cancel", _cancel, Rect2(87, 167, 213, 56)).grab_focus()

func _cancel() -> void:
	if dialog:
		dialog.queue_free()
		dialog = null
		layout.show()
		previous.grab_focus()
	else:
		closed.emit()

func _apply(action: String, item: Dictionary) -> void:
	if dialog:
		_cancel()
	var path: String = item.path
	var ok := false
	match action:
		"Load":
			if Saves.inspect_slot(path, "").valid:
				load_requested.emit(path)
				return
		"Save": ok = world.save_slot(path)
		"Delete": ok = Saves.erase_slot(path)
		"Lock": ok = Saves.lock_slot(path, not item.locked)
	display(page, ("Saved." if action == "Save" else "") if ok else "Could not complete that action.")

func _input(event: InputEvent) -> void:
	if is_queued_for_deletion() or not is_visible_in_tree():
		return
	var accept := event.is_action_pressed("ui_accept")
	if event is InputEventJoypadButton and event.pressed:
		accept = event.button_index == JOY_BUTTON_A
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		accept = true
	if accept:
		var focus := get_viewport().gui_get_focus_owner()
		if focus is Button and is_ancestor_of(focus) and not focus.disabled:
			get_viewport().set_input_as_handled()
			focus.pressed.emit()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5 and world and not dialog and world.can_save_slot():
		get_viewport().set_input_as_handled()
		_quick()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		_cancel()
