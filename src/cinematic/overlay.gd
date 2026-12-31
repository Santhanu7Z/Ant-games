extends CanvasLayer
## Letterbox, dissolves, fades and small subtitles. Nothing else is ever drawn.
const RATIO := 2.35

var _top := ColorRect.new()
var _bottom := ColorRect.new()
var _veil := ColorRect.new()
var _held := TextureRect.new()
var _caption := Label.new()
var _held_time := 0.0

func _init() -> void:
	layer = 8
	visible = false
	for rect in [_held, _veil, _top, _bottom, _caption]:
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rect)
	_held.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_held.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top.color = Color.BLACK
	_bottom.color = Color.BLACK
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_left = 120
	_caption.offset_right = -120
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 22)
	_caption.add_theme_color_override("font_color", Color("#e9e1cd"))
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_caption.add_theme_constant_override("outline_size", 4)

func start() -> void:
	clear_picture()
	say("")
	visible = true

func finish() -> void:
	visible = false
	clear_picture()
	say("")

func clear_picture() -> void:
	_held_time = 0.0
	_held.visible = false
	_held.texture = null

func say(text: String, opacity: float = 0.0) -> void:
	if _caption.text != text:
		_caption.text = text
	_caption.modulate.a = opacity

## Freeze the outgoing picture and let the next shot rise through it.
func hold_picture(view: Viewport, seconds: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var image := view.get_texture().get_image()
	if image == null or image.is_empty():
		return
	_held.texture = ImageTexture.create_from_image(image)
	_held.visible = true
	_held_time = seconds

func frame(t: float, length: float, shot: Dictionary) -> void:
	# Dissolves start on the cut. A slow frame must not prolong the old image.
	if _held.visible:
		if t >= _held_time:
			clear_picture()
		else:
			_held.modulate.a = 1.0 - smoothstep(0.0, _held_time, t)
	# fade_in / fade_out: [seconds, colour]
	var veil := Color(0, 0, 0, 0)
	if shot.has("fade_in"):
		veil = shot.fade_in[1]
		veil.a = 1.0 - smoothstep(0.0, shot.fade_in[0], t)
	if shot.has("fade_out") and t > length - shot.fade_out[0]:
		veil = shot.fade_out[1]
		veil.a = smoothstep(length - shot.fade_out[0], length - 0.05, t)
	if shot.has("flash") and t >= shot.flash[0]:
		veil = Color(1.0, 0.96, 0.88, 0.68 * shot.flash[1] * exp(-(t - shot.flash[0]) / 0.12))
	_veil.color = veil
	var size := _held.get_viewport_rect().size
	var bar := maxf(0.0, (size.y - size.x / RATIO) * 0.5)
	if shot.get("handover", false):
		bar *= 1.0 - smoothstep(length - 2.4, length - 0.4, t)
	_top.offset_bottom = bar
	_bottom.offset_top = -bar
	_caption.offset_top = -maxf(72.0, (size.y - size.x / RATIO) * 0.5)
	_caption.offset_bottom = -6
