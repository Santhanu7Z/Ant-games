extends Control
## How two colonies stand: a thread between them, frayed and red or slack and green.
const Look = preload("res://src/ui/look.gd")
const Colonies = preload("res://src/mission/colonies.gd")
var value: int = 0

func _draw() -> void:
	var anger := clampf(-value / 70.0, 0.0, 1.0)
	var ease_off := clampf(value / 45.0, 0.0, 1.0)
	var tone := Color("#86663a").lerp(Color("#a83a20"), anger).lerp(Color("#55801f"), ease_off)
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(9)
	box.bg_color = Color(tone, 0.10 + 0.24 * clampf(absf(value) / 80.0, 0.0, 1.0))
	draw_style_box(box, Rect2(3, 3, size.x - 6, size.y - 6))
	var points := PackedVector2Array()
	for i in range(21):
		var t := i / 20.0
		points.append(Vector2(13 + t * (size.x - 26), 18 + sin(t * PI) * ease_off * 8.0 + (3.4 if i % 2 == 0 else -3.4) * anger))
	draw_polyline(points, tone, 2.6, true)
	draw_circle(points[0], 3.4, tone, true, -1.0, true)
	draw_circle(points[-1], 3.4, tone, true, -1.0, true)
	var text := Colonies.mood(value)
	var font: Font = Look.sans(true)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, Vector2((size.x - width) * 0.5, size.y - 13), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tone.darkened(0.4))
