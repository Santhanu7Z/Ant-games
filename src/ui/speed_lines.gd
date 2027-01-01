extends Control
## Streaks rushing out past the edges when the cart is flat out or boosting.
## The middle of the picture, where the road is read, stays clean.
const COUNT := 46
var strength := 0.0
var _clock := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func feed(dt: float, wanted: float, waiting: bool) -> void:
	_clock += dt
	strength = 0.0 if waiting else move_toward(strength, clampf(wanted, 0.0, 1.0), dt * (6.0 if wanted > strength else 2.0))
	visible = strength > 0.02
	if visible and is_inside_tree():
		size = get_viewport_rect().size
		queue_redraw()

func _draw() -> void:
	var middle := Vector2(size.x * 0.5, size.y * 0.44)
	var far := size.length() * 0.55
	for i in range(COUNT):
		var turn := TAU * (i + 0.37 * sin(i * 12.9)) / COUNT
		var out := Vector2.from_angle(turn)
		var run := fposmod(_clock * (2.2 + 0.7 * sin(i * 4.1)) + i * 0.618, 1.0)
		var from := middle + out * far * lerpf(0.55, 1.05, run)
		var to := from + out * far * lerpf(0.08, 0.22, strength)
		draw_line(from, to, Color(1.0, 0.97, 0.9, 0.55 * strength * sin(run * PI)), 2.0 + 1.5 * strength, true)
