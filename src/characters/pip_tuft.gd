extends RefCounted
## Four swept bunches of tapered setae, in centimetres in Pip's bind pose.
## The central gap between the two moving antenna sockets is only 0.13 cm.
const LOCKS := [
	[Vector3(0.002, 1.452, -0.008), Vector3(0.038, 1.584, 0.032), Vector3(0.105, 1.555, 0.185), 12],
	[Vector3(-0.012, 1.445, -0.082), Vector3(-0.035, 1.630, -0.090), Vector3(0.104, 1.621, 0.113), 17],
	[Vector3(-0.032, 1.453, 0.023), Vector3(-0.089, 1.565, 0.078), Vector3(-0.025, 1.56, 0.215), 11],
	[Vector3(0.034, 1.447, 0.029), Vector3(0.077, 1.545, 0.090), Vector3(0.154, 1.502, 0.192), 10]
]
const SIDES := 6
const STEPS := 10
static var _mesh: ArrayMesh

static func attach(rig: Skeleton3D) -> void:
	var head := rig.find_bone("head")
	if head < 0:
		return
	var mount := BoneAttachment3D.new()
	mount.name = "Crown"
	mount.bone_name = "head"
	rig.add_child(mount)
	if _mesh == null:
		_mesh = _comb()
	var tuft := MeshInstance3D.new()
	tuft.name = "Setae"
	tuft.mesh = _mesh
	tuft.layers = 2
	tuft.transform = rig.get_bone_global_rest(head).affine_inverse()
	mount.add_child(tuft)

static func _comb() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 417
	var base := 0
	for lock in LOCKS:
		for strand in range(lock[3]):
			var angle := strand * 2.39996
			var radial := sqrt(float(strand) / lock[3])
			var offset := Vector3(cos(angle), 0, sin(angle)) * radial
			var root: Vector3 = lock[0] + offset * 0.032
			var control: Vector3 = lock[1] + Vector3(offset.x, -radial * 0.44, offset.z) * 0.061
			var tip: Vector3 = lock[2] + Vector3(offset.x * 0.050, -0.074 * radial, offset.z * 0.047)
			tip.y += rng.randf_range(-0.014, 0.014)
			var amber := strand % 5 == 1 or strand == 0
			var colour := Color("db8327") if amber else Color("8b4a2b")
			_strand(surface, base, root, control, tip, colour, rng.randf_range(0.009, 0.013))
			base += (STEPS + 1) * SIDES
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.53
	mat.rim_enabled = true
	mat.rim = 0.12
	mat.rim_tint = 0.8
	surface.set_material(mat)
	return surface.commit()

static func _strand(surface: SurfaceTool, base: int, root: Vector3, control: Vector3, tip: Vector3, colour: Color, width: float) -> void:
	for ring in range(STEPS + 1):
		var t := float(ring) / STEPS
		var a := root.lerp(control, t)
		var b := control.lerp(tip, t)
		var centre := a.lerp(b, t)
		var axis := (b - a).normalized()
		var across := axis.cross(Vector3.RIGHT).normalized()
		var up := axis.cross(across)
		var radius := width * (1.0 - 0.97 * pow(t, 1.6))
		var pigment := Color("35232a").lerp(colour, smoothstep(0.36, 1.0, t))
		for j in range(SIDES):
			var theta := TAU * j / SIDES
			var normal := across * cos(theta) + up * sin(theta)
			surface.set_normal(normal)
			surface.set_color(pigment)
			surface.add_vertex(centre + normal * radius)
			if ring == 0:
				continue
			var i := base + ring * SIDES + j
			var k := base + ring * SIDES + (j + 1) % SIDES
			for index in [i - SIDES, i, k, i - SIDES, k, k - SIDES]:
				surface.add_index(index)
