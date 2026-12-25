extends Node3D
## Small built things the mission needs: the workbench, the carpenters' border
## pennants and the bridge peg. Everything is round, bent and tied by hand.
const Places = preload("res://src/mission/places.gd")
const BONE := Color("#e6d6b0")
var peg: Node3D
var _bark: StandardMaterial3D
var _thread: StandardMaterial3D

func setup(ground: Callable, with_bench: bool) -> void:
	_bark = _material(Color("#80593a"), 0.86)
	var grain := FastNoiseLite.new()
	grain.frequency = 0.02
	var bumps := NoiseTexture2D.new()
	bumps.noise = grain
	bumps.as_normal_map = true
	bumps.bump_strength = 6.0
	bumps.seamless = true
	_bark.normal_enabled = true
	_bark.normal_texture = bumps
	_bark.uv1_scale = Vector3(3, 0.6, 1)
	_thread = _material(Color("#e2a62c"), 0.7)
	if with_bench:
		_bench()
	for spot in [Vector3(-10.6, 0, -16.2), Vector3(-17.6, 0, -15.8), Vector3(-9.8, 0, -23.6), Vector3(33.2, 0, -12.0), Vector3(33.2, 0, -18.2)]:
		_pennant(spot + Vector3.UP * ground.call(spot))
	peg = Node3D.new()
	add_child(peg)
	peg.position = Places.PEG + Vector3.UP * (ground.call(Places.PEG) + 0.07)
	var pale := _material(Color("#c9a878"), 0.75)
	peg.add_child(_pole(Vector3(-0.42, 0.02, 0), Vector3(0.36, 0.1, 0.06), 0.075, pale, 0.045))
	peg.add_child(_pole(Vector3(0.34, 0.1, 0.06), Vector3(0.47, 0.115, 0.07), 0.12, pale, 0.11))
	for i in range(4):
		peg.add_child(_ring(Vector3(-0.1 + i * 0.045, 0.054 + i * 0.004, 0.022), Vector3(0.98, 0.1, 0.07), 0.068))

static func _material(tint: Color, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = rough
	return mat

func _pole(a: Vector3, b: Vector3, radius: float, mat: Material, tip: float = -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius * 0.86 if tip < 0.0 else tip
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 18
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = (a + b) * 0.5
	var up := (b - a).normalized()
	node.basis = Basis(Quaternion(Vector3.UP, up)) if absf(up.y) < 0.999 else Basis.IDENTITY
	return node

func _ring(at: Vector3, axis: Vector3, radius: float) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius
	mesh.outer_radius = radius + 0.034
	mesh.rings = 20
	mesh.ring_segments = 8
	mesh.material = _thread
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
	return node

## A raft of split logs on lashed trestles. The cart stands on it to be built.
func _bench() -> void:
	var bench := Node3D.new()
	add_child(bench)
	bench.position = Places.BENCH
	for i in range(9):
		var z := -0.88 + i * 0.22
		var lean := 0.05 * sin(i * 2.3)
		bench.add_child(_pole(Vector3(-1.55 + lean, 0.55, z), Vector3(1.52 + lean * 1.7, 0.555, z + 0.03 * sin(i * 1.9)), 0.118, _bark, 0.105))
	for x in [-1.12, 1.12]:
		bench.add_child(_pole(Vector3(x, 0.38, -1.02), Vector3(x + 0.03, 0.38, 1.02), 0.085, _bark))
		for z in [-0.72, 0.72]:
			bench.add_child(_pole(Vector3(x - 0.24, 0.0, z * 1.12), Vector3(x + 0.12, 0.5, z), 0.085, _bark))
			bench.add_child(_pole(Vector3(x + 0.24, 0.0, z * 1.12), Vector3(x - 0.12, 0.5, z), 0.085, _bark))
			for k in range(3):
				bench.add_child(_ring(Vector3(x, 0.32 + k * 0.035, z * 1.01), Vector3(0.1 * k, 1, 0.15), 0.115))

## Bone-coloured cloth on a bent pole: the carpenters say this ground is theirs.
func _pennant(at: Vector3) -> void:
	var post := Node3D.new()
	add_child(post)
	post.position = at
	post.rotation.y = at.x * 1.3
	post.add_child(_pole(Vector3.ZERO, Vector3(0.06, 1.0, 0.02), 0.05, _bark))
	post.add_child(_pole(Vector3(0.06, 0.97, 0.02), Vector3(0.0, 1.95, 0.0), 0.045, _bark, 0.03))
	for i in range(3):
		post.add_child(_ring(Vector3(0.01, 1.72 + i * 0.04, 0), Vector3(-0.06, 1, 0), 0.036))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := 14
	var down := 6
	for i in range(across + 1):
		for j in range(down + 1):
			var u := i / float(across)
			var v := j / float(down)
			var width := lerpf(0.5, 0.16, u)
			var notch := 0.14 * (1.0 - absf(v - 0.5) * 2.0) * smoothstep(0.75, 1.0, u)
			var sag := -0.16 * u * u
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(0.03 + u * 0.82 - notch, 1.86 - 0.02 * u + sag - v * width - (0.5 - width) * 0.35, 0.07 * sin(u * 7.0) * u + 0.02 * sin(v * 5.0)))
	for i in range(across):
		for j in range(down):
			var a := i * (down + 1) + j
			for k in [a, a + 1, a + down + 1, a + 1, a + down + 2, a + down + 1]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	var cloth := _material(BONE, 0.95)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.backlight_enabled = true
	cloth.backlight = Color(0.35, 0.28, 0.16)
	var flag := MeshInstance3D.new()
	flag.mesh = st.commit()
	flag.material_override = cloth
	post.add_child(flag)
