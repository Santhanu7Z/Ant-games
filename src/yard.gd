extends Node3D
## The backyard: ground, sky, light, plants, buildings and static collision.
## Each part lives in src/environment/. Positions and routes are in layout.gd.
const Kit = preload("res://src/environment/kit.gd")
const Layout = preload("res://src/environment/layout.gd")
const PARTS = ["atmosphere", "ground", "planting", "settlement", "pond", "landmarks", "boundary", "great_tree", "colonies", "signs"]
## 0 low, 1 medium, 2 high. Set before adding to the tree; -1 chooses from the graphics card.
@export_range(-1, 2) var quality: int = -1
## True because the settlement supplies the workbench at (8, -5), top surface y 0.68.
var workshop: bool = true
var kit
var parts: Dictionary = {}
var surface_fx := preload("res://src/environment/surface_fx.gd").new()

func _ready() -> void:
	name = "Yard"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--yard-quality="):
			quality = clampi(int(arg.get_slice("=", 1)), 0, 2)
	if quality < 0:
		quality = 1 if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU else 2
	kit = Kit.new()
	kit.quality = quality
	kit.bake_terrain()
	for part in PARTS:
		var path := "res://src/environment/%s.gd" % part
		if not ResourceLoader.exists(path):
			continue
		var node = load(path).new()
		node.kit = kit
		parts[part] = node
		add_child(node)
	add_child(surface_fx)

func ground_height(x: float, z: float) -> float:
	## Visible and walkable height of the terrain. Settlement trails and clearings are at 0.
	return kit.height(x, z)
