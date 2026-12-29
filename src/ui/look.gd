extends RefCounted
## The look of the interface: type, colour and artwork. Everything on screen
## is one of two materials. Stitched hide sits over the world and carries cream
## text; birch paper is what Pip and Juniper write on, and carries ink.
## Artwork is drawn in tools/assets/ui/art.html at twice its display size.
const CREAM := Color("#fbf0d6")
const INK := Color("#3a2918")
const INK_DIM := Color("#735836")
const GOLD := Color("#f2ba3c")
const GOOD := Color("#4d7a1f")
const BAD := Color("#b0391f")

static var _cache: Dictionary = {}

static func art(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load("res://assets/ui/%s.webp" % name)
	return _cache[name]

static func serif(weight: int = 700) -> Font:
	var id := "serif%d" % weight
	if not _cache.has(id):
		var font := FontVariation.new()
		font.base_font = load("res://assets/fonts/Alegreya.ttf")
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_cache[id] = font
	return _cache[id]

static func sans(bold: bool = false) -> Font:
	return load("res://assets/fonts/AlegreyaSans-Bold.ttf" if bold else "res://assets/fonts/AlegreyaSans-Medium.ttf")

## Text. Over the world it takes a soft shadow; on paper it takes none.
static func label(parent: Node, font: Font, size: int, color: Color, shadow: bool = false) -> Label:
	var result := Label.new()
	result.add_theme_font_override("font", font)
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	if shadow:
		result.add_theme_color_override("font_shadow_color", Color(0.06, 0.03, 0.01, 0.6))
		result.add_theme_constant_override("shadow_offset_x", 0)
		result.add_theme_constant_override("shadow_offset_y", 2)
		result.add_theme_constant_override("shadow_outline_size", 7)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result

static func put(control: Control, x: float, y: float, w: float = 0.0, h: float = 0.0) -> Control:
	control.position = Vector2(x, y)
	if w > 0.0:
		control.custom_minimum_size = Vector2(w, h)
		control.size = Vector2(w, h)
	return control

## A picture at half its pixel size, or at a given width.
static func picture(parent: Node, name: String, width: float = 0.0) -> TextureRect:
	var result := TextureRect.new()
	result.texture = art(name)
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_SCALE
	result.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var full := result.texture.get_size() * 0.5
	result.custom_minimum_size = full if width <= 0.0 else full * (width / full.x)
	result.size = result.custom_minimum_size
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result

## A scrap of stitched hide that can be cut to any size with `cut`.
static func scrap(parent: Node, piece: String = "scrap") -> NinePatchRect:
	var result := NinePatchRect.new()
	result.texture = art(piece)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		result.set_patch_margin(side, 88)
	result.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.scale = Vector2.ONE * 0.5  # scale-ok: artwork is drawn at twice its size
	parent.add_child(result)
	return result

## A narrow stitched band to set a row of keys on, so that it is not adrift.
static func band(parent: Node) -> NinePatchRect:
	var result := scrap(parent, "hintbar")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		result.set_patch_margin(side, 40)
	return result

## Repeats the middle of a scrap at its own size, so the grain is never drawn out into streaks.
static func tile(piece: NinePatchRect) -> void:
	piece.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	piece.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT

static func cut(piece: NinePatchRect, at: Rect2) -> void:
	piece.position = at.position
	piece.size = at.size * 2.0

## A bone button with a key's name on it. `place` says whose rules it follows
## when a controller is in use: "explore", "bench" or "menu" (see gamepad.gd).
static func key(parent: Node, text: String, height: float = 34.0, place: String = "menu") -> Control:
	var face := picture(parent, "key", height)
	var letter := label(face, sans(true), 10, INK)
	letter.name = "Letter"
	letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	letter.offset_bottom = -height * 0.08
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.set_meta("key", text)
	face.set_meta("place", place)
	face.set_meta("height", height)
	face.add_to_group("keys")
	set_key(face, text)
	return face

static func set_key(face: Control, text: String) -> void:
	var height: float = face.get_meta("height")
	var wide := text.length() > 2
	var was := face.size
	face.set_meta("shown", text)
	face.visible = text != ""
	face.texture = art("key_wide" if wide else "key")
	face.custom_minimum_size = Vector2(height * (104.0 / 56.0 if wide else 1.0), height)
	face.size = face.custom_minimum_size
	if not face.get_parent() is Container:
		face.position.x += (was.x - face.size.x) * 0.5
	var letter: Label = face.get_node("Letter")
	letter.text = text
	letter.add_theme_font_size_override("font_size", int(height * (0.54 if text.length() < 2 else 0.4)))

## A row of keys and what they do: [["Enter", "Build it"], ["A", ""], ...].
static func key_row(parent: Node, pairs: Array, x: float, y: float, color: Color = INK, place: String = "menu") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	row.position = Vector2(x, y)
	for pair in pairs:
		key(row, pair[0], 30, place)
		if pair[1] != "":
			var line := label(row, sans(true), 18, color)
			line.text = pair[1] + "   "
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return row

## Quick settle for anything that appears; nothing on screen just pops.
static func enter(control: Control, from: Vector2 = Vector2(0, 14), seconds: float = 0.24) -> void:
	var home: Vector2 = control.get_meta("home", control.position)
	control.set_meta("home", home)
	control.show()
	control.modulate.a = 0.0
	control.position = home + from
	var tween := control.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(control, "modulate:a", 1.0, seconds * 0.7)
	tween.tween_property(control, "position", home, seconds)

static func ordinal(place: int) -> String:
	return ["", "first", "second", "third", "fourth", "fifth"][clampi(place, 0, 5)]

static func clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]
