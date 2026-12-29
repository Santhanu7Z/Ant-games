class_name Yarn
extends Control
## Yarn wound along a twig, laid on one turn at a time so that its edge is
## scalloped and its ends are round. The control's width is how far it is wound.

const PITCH := 6.2

const Look = preload("res://src/ui/look.gd")

var kind: String = "stamina"
## The height of a turn's picture: the yarn itself is about two thirds of it.
var tall: float = 28.0
var tint: Color = Color.WHITE

static func make(parent: Node, which: String, height: float) -> Yarn:
	var result := Yarn.new()
	result.kind = which
	result.tall = height
	result.mouse_filter = MOUSE_FILTER_IGNORE
	result.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(result)
	result.size = Vector2(0, height)
	return result

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	wind(self, kind, 0.0, size.x, size.y * 0.5, tall, tint)

## Winds from `from` to `to` on `item`, centred on the line `y`.
static func wind(item: CanvasItem, which: String, from: float, to: float, y: float, height: float, color: Color) -> void:
	var wide := height * 36.0 / 52.0
	var x := from
	var index := int(from / PITCH)
	while x + PITCH * 0.5 < to:
		var picture := Look.art("turn_%s_%d" % [which, (index * 2 + index / 3) % 3])
		item.draw_texture_rect(picture, Rect2(x - wide * 0.36, y - height * 0.5, wide, height), false, color)
		x += PITCH
		index += 1
