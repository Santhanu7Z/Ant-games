extends RefCounted
## How creatures notice things: sight blocked by cover and walls, sound from movement.

const Layout = preload("res://src/environment/layout.gd")

static var _yard: Node
static var _looked := -100

## Tall-grass cover at a point, 0 (open) to 1 (hidden). Sources, best first:
## any node in group "cover" with cover_at(Vector3) -> float, or a plain node in
## that group with a "cover_radius" meta value; otherwise the yard's planting.
static func cover_at(tree: SceneTree, point: Vector3) -> float:
	var best := 0.0
	for node in tree.get_nodes_in_group(&"cover"):
		if node.has_method("cover_at"):
			best = maxf(best, float(node.cover_at(point)))
		elif node is Node3D:
			var radius := float(node.get_meta("cover_radius", 1.5))
			var gap := Vector2(point.x - node.global_position.x, point.z - node.global_position.z).length()
			best = maxf(best, clampf((radius - gap) / 0.6, 0.0, 1.0) * 0.85)
	if best <= 0.0:
		# Off the trails and clearings the garden is waist-deep in grass.
		if not is_instance_valid(_yard) and Engine.get_physics_frames() > _looked + 60:
			_looked = Engine.get_physics_frames()
			_yard = tree.root.find_child("Yard", true, false)
		if is_instance_valid(_yard):
			best = smoothstep(0.3, 1.6, Layout.clearance(Vector2(point.x, point.z))) * 0.8
	return clampf(best, 0.0, 1.0)

static func line_clear(world: World3D, from: Vector3, to: Vector3, skip: Array[RID]) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, skip)
	return world.direct_space_state.intersect_ray(query).is_empty()

## Awareness gained per second from sight. angle in degrees off the creature's nose.
static func sight(distance: float, angle: float, data: Dictionary, stance: Dictionary) -> float:
	var reach: float = data.sight
	if stance.get("sneaking", false):
		reach *= 0.55
	reach *= 1.0 - 0.75 * float(stance.get("cover", 0.0)) * (1.0 if stance.get("sneaking", false) else 0.55)
	if distance > reach or angle > float(data.fov) * 0.5:
		return 0.0
	var close := 1.0 - distance / reach
	var centred := 1.0 - 0.6 * angle / (float(data.fov) * 0.5)
	var motion := 0.55 + 0.45 * clampf(float(stance.get("speed", 0.0)) / 3.6, 0.0, 1.3)
	return (0.35 + 2.6 * close) * centred * motion

## Awareness gained per second from sound; heard all round, dulled by distance.
static func hearing(distance: float, data: Dictionary, stance: Dictionary) -> float:
	var reach := float(stance.get("noise", 0.0)) * float(data.hearing)
	return 0.0 if distance >= reach or reach <= 0.0 else 1.4 * (1.0 - distance / reach)
