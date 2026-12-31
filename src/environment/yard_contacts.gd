extends RefCounted
## Register only accepted scatter placements, before the renderer streams their chunks.
## Rolling and walking use separate masks so a flexible stem never traps Pip.
const ROCK := 16
const STEM := 32
const CELL := 5.0
const GRASS := 1
const PEBBLE := 2
const FUNGUS := 3
var cells := {}
var _bodies := {}

static func kind(file: StringName, label: String) -> int:
	if file == &"rocks" and (label.begins_with("stone_") or label.begins_with("grit_")):
		return PEBBLE
	if file == &"foliage" and ("mushroom" in label or "shrooms" in label):
		return FUNGUS
	if label in ["grass_a", "grass_b", "grass_far", "turf_a", "turf_b", "tall_a", "tall_b", "tall_c"]:
		return GRASS
	return 0

func register(parent: Node3D, mesh: Mesh, poses: Array) -> void:
	var type := int(mesh.get_meta(&"yard_contact", 0))
	if type == 0:
		return
	var box := mesh.get_aabb()
	for pose: Transform3D in poses:
		var at := pose.origin
		var height := box.end.y * pose.basis.y.length()
		var radius := minf(box.size.x, box.size.z) * 0.5 * pose.basis.x.length()
		if type == PEBBLE and height >= 0.48:
			_solid(parent, at, radius, height, ROCK)
			continue
		if type == FUNGUS and height >= 1.35:
			_solid(parent, at, radius * 0.38, height, STEM)
		var key := Vector2i((Vector2(at.x, at.z) / CELL).floor())
		if not cells.has(key):
			cells[key] = []
		cells[key].append(Vector4(at.x, at.y, at.z, type))

func _solid(parent: Node3D, at: Vector3, radius: float, height: float, layer: int) -> void:
	# Share one static body per mask and chunk, without a node per shape.
	var key := Vector3i(floori(at.x / 24), layer, floori(at.z / 24))
	if not _bodies.has(key):
		var body := StaticBody3D.new()
		body.collision_layer = layer
		body.collision_mask = 0
		body.add_to_group(&"yard_obstacles")
		parent.add_child(body)
		_bodies[key] = body
	var solid: StaticBody3D = _bodies[key]
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var slot := solid.create_shape_owner(solid)
	solid.shape_owner_set_transform(slot, Transform3D(Basis.IDENTITY, at + Vector3.UP * shape.height * 0.5))
	solid.shape_owner_add_shape(slot, shape)

## Resistance and wheel lift. Use the strongest contact, never multiply drag
## by the graphics-quality-dependent number of tufts or gravel pieces.
func sample(at: Vector3, forward: Vector3) -> Vector2:
	var answer := Vector2.ZERO
	var key := Vector2i((Vector2(at.x, at.z) / CELL).floor())
	for x in range(key.x - 1, key.x + 2):
		for z in range(key.y - 1, key.y + 2):
			var cell := Vector2i(x, z)
			if not cells.has(cell):
				continue
			for point: Vector4 in cells[cell]:
				if absf(point.y - at.y) > 0.95:
					continue
				var dx := point.x - at.x
				var dz := point.z - at.z
				var across := absf(dx * forward.z - dz * forward.x)
				var along := absf(dx * forward.x + dz * forward.z)
				if across >= 1.55 or along >= 2.1:
					continue
				var touch := (1.0 - smoothstep(1.0, 1.55, across)) * (1.0 - smoothstep(1.4, 2.1, along))
				if point.w == PEBBLE:
					var wheel := touch * (1.0 - smoothstep(0.12, 0.48, absf(across - 0.96)))
					answer.y = maxf(answer.y, wheel * (1.0 - smoothstep(0.1, 0.55, absf(along - 0.99))))
					answer.x = maxf(answer.x, wheel * 0.18)
				else:
					answer.x = maxf(answer.x, touch * (1.5 if point.w == FUNGUS else 1.15))
	return answer
