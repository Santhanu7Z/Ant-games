extends MultiMeshInstance3D
## Ants follow scent, so Pip does too: a drift of warm motes along the trails
## toward the next thing to do. It breathes out for a few seconds, then fades.
const Places = preload("res://src/mission/places.gd")
const MOTES: int = 60
const REACH: float = 15.0
const HOLD: float = 7.0

var clock: float = 99.0
var _route: PackedVector3Array = []
var _graph := AStar2D.new()

func _ready() -> void:
	for i in range(Places.NODES.size()):
		_graph.add_point(i, Places.NODES[i])
	for link in Places.LINKS:
		_graph.connect_points(link[0], link[1])
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.3, Color(1, 1, 1, 0.35))
	var glow := GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	glow.width = 32
	glow.height = 32
	glow.gradient = ramp
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = glow
	var quad := QuadMesh.new()
	quad.size = Vector2(0.17, 0.17)
	quad.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = MOTES
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start := Vector2(from.x, from.z)
	var finish := Vector2(to.x, to.z)
	var points: Array = [start]
	if start.distance_to(finish) > 6.0 or _walled(start, finish):
		var walk := Array(_graph.get_point_path(_enters(start, _joins(finish)), _joins(finish)))
		# Do not walk back to a junction already passed, or beyond the goal.
		while walk.size() > 1 and start.distance_to(walk[1]) < walk[0].distance_to(walk[1]) + 1.0 and not _walled(start, walk[1]):
			walk.pop_front()
		while walk.size() > 1 and finish.distance_to(walk[-2]) < walk[-1].distance_to(walk[-2]) and not _walled(finish, walk[-2]):
			walk.pop_back()
		if walk.size() == 1 and start.distance_to(walk[0]) + finish.distance_to(walk[0]) > start.distance_to(finish) * 1.35 and not _walled(start, finish):
			walk.clear()
		points.append_array(walk)
	points.append(finish)
	var result: PackedVector3Array = []
	for p in points:
		result.append(Vector3(p.x, 0.0, p.y))
	return result

static func _walled(a: Vector2, b: Vector2) -> bool:
	return [Places.WALL, Places.CORNER, Places.BENCH_BACK].any(func(wall): return Geometry2D.segment_intersects_segment(a, b, wall[0], wall[1]) != null)

## The nearest junction that is not behind the workshop's walls.
func _joins(at: Vector2) -> int:
	var best := 0
	for i in range(Places.NODES.size()):
		if at.distance_to(Places.NODES[i]) < at.distance_to(Places.NODES[best]) and not _walled(at, Places.NODES[i]) or _walled(at, Places.NODES[best]):
			best = i
	return best

## Of the junctions nearby, the one that makes the shortest walk to the goal.
## The nearest alone would send Pip back and forth between two of them.
func _enters(at: Vector2, goal: int) -> int:
	var near := range(Places.NODES.size()).filter(func(i): return not _walled(at, Places.NODES[i]))
	near.sort_custom(func(a, b): return at.distance_to(Places.NODES[a]) < at.distance_to(Places.NODES[b]))
	var best := _joins(at)
	var best_walk := INF
	for i in near.slice(0, 4):
		var path := _graph.get_point_path(i, goal)
		var walk: float = at.distance_to(Places.NODES[i]) * 1.15
		for k in range(1, path.size()):
			walk += path[k - 1].distance_to(path[k])
		if not path.is_empty() and walk < best_walk:
			best_walk = walk
			best = i
	return best

func breathe(from: Vector3, to: Vector3) -> void:
	_route = route(from, to)
	clock = 0.0
	visible = true
	_process(0.0)

## The spot Pip should head for first, for the HUD arrow.
func heading(from: Vector3, to: Vector3) -> Vector3:
	for p in route(from, to):
		if from.distance_to(p) > 2.5:
			return p
	return to

func _process(delta: float) -> void:
	if not visible:
		return
	clock += delta
	if clock > HOLD + 1.6:
		visible = false
		return
	var fade := clampf(1.0 - (clock - HOLD) / 1.6, 0.0, 1.0)
	var length := 0.0
	for i in range(1, _route.size()):
		length += _route[i - 1].distance_to(_route[i])
	for i in range(MOTES):
		var along := 1.2 + REACH * fposmod(float(i) / MOTES + clock * 0.06, 1.0)
		var grown := clampf(clock * 9.0 - along + 2.0, 0.0, 1.0)
		var wander := Vector3(sin(i * 7.1 + clock * 0.9), 0, cos(i * 4.3 + clock * 0.7)) * 0.3
		var height := 0.22 + 0.16 * sin(i * 2.7 + clock * 1.6) + 0.14 * fmod(i * 0.37, 1.0)
		var size := 0.45 + 0.9 * fmod(i * 0.618, 1.0)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), _along(along) + wander + Vector3.UP * height))
		var ends := smoothstep(1.2, 2.6, along) * (1.0 - smoothstep(REACH * 0.7, REACH, along))
		var strength := fade * grown * ends * (0.0 if along > length else 0.9)
		multimesh.set_instance_color(i, Color(1.0, 0.72, 0.26, strength))

func _along(distance: float) -> Vector3:
	for i in range(1, _route.size()):
		var span := _route[i - 1].distance_to(_route[i])
		if distance <= span and span > 0.0:
			return _route[i - 1].lerp(_route[i], distance / span)
		distance -= span
	return _route[-1] if not _route.is_empty() else Vector3.ZERO
