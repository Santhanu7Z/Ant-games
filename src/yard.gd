extends Node3D
## The backyard: ground, sky, light, plants, buildings and static collision.
## Each part lives in src/environment/. Positions and routes are in layout.gd.
const Kit = preload("res://src/environment/kit.gd")
const Layout = preload("res://src/environment/layout.gd")
const Settings = preload("res://src/ui/settings.gd")
const Report = preload("res://src/report.gd")
const Breath = preload("res://src/breath.gd")
const PARTS = ["atmosphere", "ground", "planting", "settlement", "pond", "landmarks", "boundary", "great_tree", "colonies", "signs", "districts"]
## 0 low, 1 medium, 2 high. Set before adding to the tree; -1 chooses from the graphics card.
@export_range(-1, 2) var quality: int = -1
## True because the settlement supplies the workbench at (8, -5), top surface y 0.68.
var workshop: bool = true
var kit
var parts: Dictionary = {}
var surface_fx := preload("res://src/environment/surface_fx.gd").new()

func _ready() -> void:
	Breath.begin()
	name = "Yard"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--yard-quality="):
			quality = clampi(int(arg.get_slice("=", 1)), 0, 2)
	if quality < 0:
		quality = Settings.resolved(quality)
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
		Report.note("garden, " + part)
		await Breath.add(self, node)
		Breath.reach(0.12 + 0.36 * parts.size() / PARTS.size())
		if Breath.due():
			await Breath.next(self)
	# The film hides whole scenery layers. The dust batch manages its own
	# visibility as particles expire, so it belongs inside the ground layer.
	surface_fx.yard = self
	parts.ground.add_child(surface_fx)
	Breath.end()

func ground_height(x: float, z: float) -> float:
	## Visible and walkable height of the terrain. Settlement trails and clearings are at 0.
	return kit.height(x, z)
