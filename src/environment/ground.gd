extends Node3D
## The walkable terrain and its blended surface. Heights come from the kit, routes from layout.gd.
const Layout = preload("res://src/environment/layout.gd")
var kit

func _ready() -> void:
	name = "Ground"
	var body := StaticBody3D.new()
	body.name = "YardGround"
	add_child(body)
	# Keep the flat lawn outside the heightfield. A full-yard box would
	# cover the pond bed with an invisible floor at y = 0.
	for area in _lawn(Layout.YARD_HALF):
		var hit := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(area.size.x, 1.0, area.size.y)
		hit.shape = box
		var center := area.get_center()
		hit.position = Vector3(center.x, -0.5, center.y)
		body.add_child(hit)
	body.add_child(_relief_collision())

	var mat := _material()
	var node := MeshInstance3D.new()
	node.name = "Relief"
	node.mesh = _relief_mesh()
	node.material_override = mat
	add_child(node)
	# The visible lawn continues beyond the playable boundary to the fence.
	for area in _lawn(1100.0):
		var plane := PlaneMesh.new()
		plane.size = area.size
		plane.material = mat
		var c: Vector2 = area.get_center()
		kit.place(self, plane, Transform3D(Basis.IDENTITY, Vector3(c.x, 0, c.y)), 0.0, false)

func _lawn(h: float) -> Array[Rect2]:
	var hero := Layout.HERO
	return [
		Rect2(-h, -h, 2.0 * h, hero.position.y + h),
		Rect2(-h, hero.end.y, 2.0 * h, h - hero.end.y),
		Rect2(-h, hero.position.y, hero.position.x + h, hero.size.y),
		Rect2(hero.end.x, hero.position.y, h - hero.end.x, hero.size.y),
	]

func _relief_collision() -> CollisionShape3D:
	var shape := HeightMapShape3D.new()
	shape.map_width = kit.grid.x
	shape.map_depth = kit.grid.y
	var data := PackedFloat32Array()
	data.resize(kit.heights.size())
	for i in data.size():
		data[i] = kit.heights[i] / kit.STEP
	shape.map_data = data
	var node := CollisionShape3D.new()
	node.name = "Relief"
	node.shape = shape
	node.scale = Vector3.ONE * kit.STEP  # scale-ok: grid cells to centimetres
	var c := Layout.HERO.get_center()
	node.position = Vector3(c.x, 0, c.y)
	return node

func _relief_mesh() -> ArrayMesh:
	var w: int = kit.grid.x
	var d: int = kit.grid.y
	var step: float = kit.STEP
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var index := PackedInt32Array()
	for j in d:
		for i in w:
			var h: float = kit.heights[j * w + i]
			verts.append(Vector3(Layout.HERO.position.x + i * step, h, Layout.HERO.position.y + j * step))
			var dx: float = kit.heights[j * w + mini(i + 1, w - 1)] - kit.heights[j * w + maxi(i - 1, 0)]
			var dz: float = kit.heights[mini(j + 1, d - 1) * w + i] - kit.heights[maxi(j - 1, 0) * w + i]
			var n := Vector3(-dx, step * 2.0, -dz).normalized()
			normals.append(n)
			var t := Vector3(n.y, -n.x, 0).normalized()
			tangents.append_array([t.x, t.y, t.z, 1.0])
			if i < w - 1 and j < d - 1:
				var k := j * w + i
				index.append_array([k, k + 1, k + w, k + 1, k + w + 1, k + w])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _material() -> ShaderMaterial:
	var m: ShaderMaterial = kit.shader("ground", {"noise_tex": kit.texture("noise")})
	for t in ["dirt", "dirt_n", "moss", "moss_n", "litter", "litter_n", "pellets", "pellets_n"]:
		m.set_shader_parameter(t, kit.texture(t))
	var trails := PackedVector4Array()
	var widths := PackedFloat32Array()
	for t in Layout.TRAILS:
		trails.append(Vector4(t[0].x, t[0].y, t[1].x, t[1].y))
		widths.append(t[2])
	var clear := PackedVector3Array()
	for c in Layout.CLEARINGS:
		clear.append(c)
	for pos: Vector2 in Layout.LOADS:
		clear.append(Vector3(pos.x, pos.y, Layout.LOAD_RADIUS))
	var soils := PackedVector4Array()
	for s in Layout.SOILS:
		soils.append(s)
	var counts := [trails.size(), clear.size(), soils.size()]
	trails.resize(16); widths.resize(16); clear.resize(48); soils.resize(16)
	m.set_shader_parameter("trails", trails)
	m.set_shader_parameter("widths", widths)
	m.set_shader_parameter("trail_count", counts[0])
	m.set_shader_parameter("neutral_from", Layout.NEUTRAL_FROM)
	m.set_shader_parameter("clearings", clear)
	m.set_shader_parameter("clearing_count", counts[1])
	m.set_shader_parameter("soils", soils)
	m.set_shader_parameter("soil_count", counts[2])
	var pools := PackedVector4Array(Layout.PUDDLES)
	var pool_count := pools.size()
	pools.resize(16)
	m.set_shader_parameter("puddles", pools)
	m.set_shader_parameter("puddle_count", pool_count)
	m.set_shader_parameter("pond_center", Layout.POND_CENTER)
	m.set_shader_parameter("pond_radii", Layout.POND_RADII)
	return m

## Physical footprints, independent of view-dependent texture blending.
static func surface_at(x: float, z: float) -> StringName:
	var p := Vector2(x, z)
	if Layout.pond_distance(p) <= 0.42 or Layout.in_puddle(p, 0.035):
		return &"water"
	if Layout.trail_distance(p) <= 0.0 or Layout.in_soil(p):
		return &"dirt"
	return &"moss"
