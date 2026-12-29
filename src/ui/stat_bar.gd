extends Control
## One quality of the cart as a brushed rule, with a notch at the last cart's value.
const Look = preload("res://src/ui/look.gd")
var share: float = 0.0
var target: float = 0.0
var old: float = 0.0
var tint := Color.BLACK
## Which of three twigs this is, so that the same fork does not repeat down a column.
static var _made: int = 0
var _twig: String = "stat_rail"

func _init() -> void:
	_twig += ["", "_b", "_c"][_made % 3]
	_made += 1

func aim(to: float, before: float, color: Color) -> void:
	target = to
	old = before
	tint = color

func _process(delta: float) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if is_visible_in_tree():
		share = lerpf(share, target, minf(1.0, delta * 10.0))
		queue_redraw()

func _draw() -> void:
	var reach := lerpf(0.08, 1.0, clampf(share, 0.0, 1.0)) * size.x
	var mark := lerpf(0.08, 1.0, clampf(old, 0.0, 1.0)) * size.x
	var y := size.y * 0.5
	var tall := maxf(18.0, size.y * 1.7)
	var gold := Color("#e3a42c")
	draw_texture_rect(Look.art(_twig), Rect2(-3, -1, size.x + 6, size.y + 2), false)
	var solid := minf(reach, mark)
	Yarn.wind(self, "white", 4.0, solid, y, tall, gold)
	if absf(reach - mark) > 1.0:
		Yarn.wind(self, "white", solid, maxf(reach, mark), y, tall, Color(tint.lightened(0.25), 1.0 if reach > mark else 0.5))
	# The old value: a knot of dark thread round the twig.
	draw_line(Vector2(mark, -3), Vector2(mark, size.y + 3), Color("#2a1a0e"), 3.5, true)
	draw_line(Vector2(mark - 1, -2), Vector2(mark - 1, size.y + 1), Color("#d8b272"), 1.0, true)
