extends RefCounted
## Finds what is under the pointer at the bench, and marks the chosen part.
const Build = preload("res://src/build_design.gd")
const Assembly = Build.Assembly
const Icons = preload("res://src/ui/find_icons.gd")

static func _space(cart: Node3D) -> Node3D:
	return cart.build_space()

## Free places for a find, on the screen: [{id, at}].
static func spots(cart: Node3D, camera: Camera3D, design: Dictionary, id: String) -> Array:
	var free := Assembly.places_for(design, id)
	var out: Array = []
	var space := _space(cart).global_transform
	for mount in Assembly.mounts(design):
		if mount.id in free:
			var at: Vector3 = space * mount.transform.origin
			if not camera.is_position_behind(at):
				var foot: Vector3 = mount.transform.origin * Vector3(0.4, 0.0, 1.0) + Vector3(0, 0.45, 0)
				out.append({"id": mount.id, "at": camera.unproject_position(at), "foot": camera.unproject_position(space * foot)})
	return out

## Key of the part at a point on the screen, or "". Of several in line, the
## smallest wins: a feather in front of a sail can still be picked.
static func part_at(cart: Node3D, camera: Camera3D, at: Vector2) -> String:
	var from := camera.project_ray_origin(at)
	var way := camera.project_ray_normal(at)
	var best := ""
	var least := INF
	for part in Assembly.layout(cart.design):
		var node: Node3D = cart.visual().part_node(part.key)
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		var box := Icons.bounds(node)
		if box.size == Vector3.ZERO:
			box = AABB(Vector3.ONE * -0.2, Vector3.ONE * 0.4)
		var back := node.global_transform.affine_inverse()
		if box.grow(0.03).intersects_ray(back * from, back.basis * way) == null:
			continue
		var volume := maxf(box.size.x, 0.1) * maxf(box.size.y, 0.1) * maxf(box.size.z, 0.1)
		if volume < least:
			least = volume
			best = part.key
	return best

static func highlight(cart: Node3D, key: String) -> void:
	for part in Assembly.layout(cart.design):
		var node: Node3D = cart.visual().part_node(part.key)
		if not is_instance_valid(node):
			continue
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = _gold() if part.key == key else null

static var _overlay: ShaderMaterial

static func _gold() -> ShaderMaterial:
	if _overlay == null:
		var shader := Shader.new()
		shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, shadows_disabled;\nvoid fragment() {\n\tfloat rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);\n\tALBEDO = vec3(1.0, 0.66, 0.18) * (0.14 + rim * (0.75 + 0.25 * sin(TIME * 4.0)));\n}\n"
		_overlay = ShaderMaterial.new()
		_overlay.shader = shader
	return _overlay
