extends Control
## One quality of the cart as a brushed rule, with a notch at the last cart's value.
var share: float = 0.0
var target: float = 0.0
var old: float = 0.0
var tint := Color.BLACK

func aim(to: float, before: float, color: Color) -> void:
	target = to
	old = before
	tint = color

func _process(delta: float) -> void:
	if is_visible_in_tree():
		share = lerpf(share, target, minf(1.0, delta * 10.0))
		queue_redraw()

func _pill(color: Color, width: float) -> void:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(6)
	style.bg_color = color
	draw_style_box(style, Rect2(0, 0, width, size.y))

func _draw() -> void:
	var reach := lerpf(0.08, 1.0, clampf(share, 0.0, 1.0)) * size.x
	var mark := lerpf(0.08, 1.0, clampf(old, 0.0, 1.0)) * size.x
	_pill(Color(0.23, 0.16, 0.09, 0.22), size.x)
	if absf(reach - mark) > 1.0:
		_pill(Color(tint, 0.9 if reach > mark else 0.38), maxf(reach, mark))
	var solid := minf(reach, mark)
	_pill(Color("#c2841d"), solid)
	draw_line(Vector2(5, 3.5), Vector2(maxf(6.0, solid - 5), 3.5), Color(1, 0.92, 0.66, 0.6), 2.0, true)
	draw_line(Vector2(mark, -3), Vector2(mark, size.y + 3), Color("#3a2918"), 2.0, true)
