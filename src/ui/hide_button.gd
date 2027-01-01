extends RefCounted
const Look = preload("res://src/ui/look.gd")

static func button(parent: Node, text: String, action: Callable, height: float = 60.0, width: float = 360.0, piece: String = "menu_strip") -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(width, height)
	result.add_theme_font_override("font", Look.sans(true))
	result.add_theme_font_size_override("font_size", 25 if height >= 50.0 else 21)
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		result.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var hide := TextureRect.new()
	hide.name = "Hide"
	hide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hide.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide.texture = Look.art(piece)
	hide.show_behind_parent = true
	result.add_child(hide)
	hide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dress := func():
		var warn := result.has_meta("warn") and bool(result.get_meta("warn"))
		var chosen: bool = not warn and not result.disabled and (result.has_focus() or result.is_hovered() or result.get_meta("active_tab", false))
		hide.texture = Look.art(piece + "_red" if warn else (piece + "_gold" if chosen else piece))
		hide.modulate = Color(0.6, 0.6, 0.6, 0.65) if result.disabled else Color.WHITE
		var ink: Color = Look.INK if chosen else Look.CREAM
		for colour in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			result.add_theme_color_override(colour, ink)
		result.add_theme_color_override("font_disabled_color", Color(Look.CREAM, 0.45))
		var title := result.get_node_or_null("Name")
		if title != null:
			title.add_theme_color_override("font_color", ink)
	# draw fires on every change of focus, hover and disabled.
	result.draw.connect(func():
		var key := [result.disabled, result.has_focus(), result.is_hovered(), result.get_meta("warn", false)]
		if not result.has_meta("dressed") or result.get_meta("dressed") != key:
			result.set_meta("dressed", key)
			dress.call_deferred())
	dress.call_deferred()
	result.mouse_entered.connect(func():
		if not result.disabled and result.is_inside_tree():
			result.grab_focus())
	result.pressed.connect(action)
	parent.add_child(result)
	return result
