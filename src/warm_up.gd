extends SubViewport
## Draws things once in a tiny hidden picture, so the graphics driver prepares their shaders
## while the game loads and not in the middle of a fight or a race.
const FRAMES := 4
## Prepared shaders last as long as something uses them.
static var _kept: Array[Material] = []
var _left := FRAMES

## `make` is given a Node3D to fill; it is thrown away with the picture.
static func show(host: Node, make: Callable) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var warm := new()
	warm.process_mode = Node.PROCESS_MODE_ALWAYS
	warm.size = Vector2i(64, 64)
	warm.own_world_3d = true
	warm.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var main := host.get_viewport()
	warm.msaa_3d = main.msaa_3d
	warm.screen_space_aa = main.screen_space_aa
	host.add_child(warm)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 3, 16)
	cam.far = 200.0
	# The same air and effects as outside, or the driver would prepare other variants.
	for world in host.get_tree().root.find_children("*", "WorldEnvironment", true, false):
		cam.environment = world.environment
	warm.add_child(cam)
	cam.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	sun.shadow_enabled = true
	warm.add_child(sun)
	var stage := Node3D.new()
	warm.add_child(stage)
	make.call(stage)

func _process(_delta: float) -> void:
	_left -= 1
	if _left > 0:
		return
	for node in find_children("*", "GeometryInstance3D", true, false):
		_keep(node.material_override)
		var mesh: Mesh = node.mesh if "mesh" in node else null
		for i in mesh.get_surface_count() if mesh else 0:
			_keep(mesh.surface_get_material(i))
	queue_free()

func _keep(material: Material) -> void:
	if material is BaseMaterial3D and material not in _kept and _kept.size() < 24:
		_kept.append(material)
