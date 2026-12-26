extends RefCounted
## Height of the ground under the set. Uses the yard's ground_height(x, z) when it
## has one; otherwise the ground is flat.
const AREA := Rect2(-38, -44, 76, 74)
const Sculpt = preload("res://src/cinematic/sculpt.gd")
const STEP := 0.5
var _yard: Node
var texture: ImageTexture

func _init(world: Node) -> void:
	if world != null:
		for child in world.get_children():
			if child.has_method("ground_height"):
				_yard = child
	Sculpt.kit = _yard.get("kit") if _yard != null else null
	var w := int(AREA.size.x / STEP) + 1
	var d := int(AREA.size.y / STEP) + 1
	var image := Image.create(w, d, false, Image.FORMAT_RF)
	if _yard != null:
		for z in range(d):
			for x in range(w):
				image.set_pixel(x, z, Color(_yard.ground_height(AREA.position.x + x * STEP, AREA.position.y + z * STEP), 0, 0))
	texture = ImageTexture.create_from_image(image)

func height(x: float, z: float) -> float:
	return _yard.ground_height(x, z) if is_instance_valid(_yard) else 0.0
