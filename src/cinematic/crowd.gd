extends MultiMeshInstance3D
## Hundreds of rank-and-file ants in one draw call. The mesh is a light, sculpted
## version of each colony's soldier; the shader walks, sways and fights them.
## Move this node to march the whole block; it faces its own -Z.
const Sculpt = preload("res://src/cinematic/sculpt.gd")
## `tall` is the height of an ordinary soldier, docs/SCALE.md.
const COLONY := {
	"fire": {"shell": Color("#8e2f1b"), "limb": Color("#4d1a12"), "cloth": Color("#3b1512"), "wide": 1.0, "tall": 2.2, "spikes": true},
	"carpenter": {"shell": Color("#23211f"), "limb": Color("#15130f"), "cloth": Color("#d8cfb0"), "wide": 1.3, "tall": 2.3},
	"leafcutter": {"shell": Color("#6d402a"), "limb": Color("#3b2318"), "cloth": Color("#d9a22c"), "wide": 0.95, "tall": 2.0},
	"weaver": {"shell": Color("#b9782a"), "limb": Color("#6d431b"), "cloth": Color("#6c5a94"), "wide": 0.78, "tall": 2.3},
	"trapjaw": {"shell": Color("#35302a"), "limb": Color("#231f1b"), "cloth": Color("#3fa585"), "wide": 0.88, "tall": 2.0, "jaws": true},
}
const ROOM := 1.2
const SHADER := """
shader_type spatial;
uniform float clock = 0.0;
uniform float march = 0.0;
uniform float fight = 0.0;
uniform float cheer = 0.0;
uniform float bow = 0.0;
uniform sampler2D ground : filter_linear, repeat_disable;
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float base = 0.0;
varying vec3 tint;
void vertex() {
	float seed = INSTANCE_CUSTOM.x * 6.2831;
	float beat = clock * mix(1.6, 9.0, march) * (0.92 + 0.16 * INSTANCE_CUSTOM.y) + seed;
	// UV.x is which side swings; UV.y how far down the limb this point is.
	float leg = step(0.0, UV.y);
	float reach = abs(UV.y);
	float step_ = sin(beat) * UV.x;
	VERTEX.z -= leg * step_ * reach * 0.42 * march;
	VERTEX.y += leg * max(0.0, cos(beat) * UV.x) * reach * 0.16 * march;
	// Arms: carried low on the march, thrown up in a cheer, stabbing in a fight.
	float stab = max(0.0, sin(clock * (5.0 + 3.0 * INSTANCE_CUSTOM.y) + seed));
	VERTEX.y += (1.0 - leg) * reach * (cheer * (0.55 + 0.15 * sin(clock * 7.0 + seed)) + fight * 0.22);
	VERTEX.z -= (1.0 - leg) * reach * fight * stab * 0.75;
	float bob = abs(sin(beat)) * 0.05 * march + fight * stab * 0.06;
	VERTEX.y += bob;
	float lean = (0.10 * march + fight * (0.10 + 0.28 * stab) + bow * 0.35);
	VERTEX.z -= max(0.0, VERTEX.y - 0.5) * lean;
	VERTEX.y -= max(0.0, VERTEX.y - 0.9) * bow * 0.25;
	VERTEX.x += max(0.0, VERTEX.y - 0.4) * 0.05 * sin(beat * 0.5);
	float rise = texture(ground, (MODEL_MATRIX[3].xz - area.xy) / area.zw).r - base;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, rise, 0.0);
	tint = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.46;
	SPECULAR = 0.45;
	RIM = 0.35;
	RIM_TINT = 0.5;
}
"""
static var _meshes: Dictionary = {}
static var _shader: Shader
var _terrain

static func soldier(colony: String) -> ArrayMesh:
	if _meshes.has(colony):
		return _meshes[colony]
	var c: Dictionary = COLONY[colony]
	var s := Sculpt.new()
	var w: float = c.wide
	var shell: Color = c.shell
	var limb: Color = c.limb
	s.ball(Vector3(0, 0.50, 0.20), Vector3(0.22 * w, 0.21, 0.33), shell.darkened(0.12), 9, 6, Basis(Vector3.RIGHT, 0.35))
	s.ball(Vector3(0, 0.90, 0.0), Vector3(0.17 * w, 0.24, 0.15 * w), shell, 8, 6)
	s.ball(Vector3(0, 1.10, 0.0), Vector3(0.19 * w, 0.06, 0.17 * w), c.cloth, 8, 4)
	s.ball(Vector3(0, 1.29, -0.03), Vector3(0.24 * w, 0.21, 0.20), shell.lightened(0.06), 9, 7)
	for side in [-1.0, 1.0]:
		s.ball(Vector3(side * 0.12 * w, 1.32, -0.18), Vector3(0.062, 0.07, 0.04), Color("#d9c08a"), 6, 4)
		s.ball(Vector3(side * 0.12 * w, 1.315, -0.212), Vector3(0.034, 0.044, 0.02), Color("#0e0c0a"), 5, 4)
		s.tube([Vector3(side * 0.09, 1.45, -0.04), Vector3(side * 0.20, 1.66, -0.08), Vector3(side * 0.29, 1.68, -0.24)], [0.02, 0.018, 0.016], limb, 4)
		var jaw := 0.30 if c.has("jaws") else 0.10
		s.tube([Vector3(side * 0.07, 1.17, -0.17), Vector3(side * (0.10 + jaw * 0.4), 1.15, -0.20 - jaw * 0.6), Vector3(side * 0.03, 1.15, -0.22 - jaw)], [0.035, 0.028, 0.01], c.cloth if c.has("jaws") else limb, 4)
		# Legs, then two pairs of arms.
		s.tube([Vector3(side * 0.10, 0.60, 0.0), Vector3(side * 0.20 * w, 0.32, -0.05), Vector3(side * 0.19 * w, 0.04, 0.0), Vector3(side * 0.20 * w, 0.03, -0.13)], [0.045, 0.036, 0.032, 0.04], limb, 5, [Vector2(side, 0.0), Vector2(side, 0.5), Vector2(side, 1.0), Vector2(side, 1.0)])
		s.tube([Vector3(side * 0.13 * w, 0.88, 0.0), Vector3(side * 0.30 * w, 0.72, -0.05), Vector3(side * 0.24 * w, 0.72, -0.24)], [0.032, 0.026, 0.032], limb, 4, [Vector2(side, -0.01), Vector2(side, -0.3), Vector2(side, -0.5)])
		s.tube([Vector3(side * 0.14 * w, 1.02, 0.0), Vector3(side * 0.35 * w, 0.92, -0.02), Vector3(side * 0.33 * w, 0.98, -0.22)], [0.034, 0.028, 0.034], limb, 4, [Vector2(side, -0.01), Vector2(side, -0.5), Vector2(side, -1.0)])
		if c.has("spikes"):
			for k in range(2):
				s.tube([Vector3(side * 0.13, 1.05 - k * 0.1, 0.02), Vector3(side * 0.24, 1.17 - k * 0.12, 0.07)], [0.05, 0.006], Color("#2b1512"), 4)
	# A thorn spear on the right, held by the upper arm.
	var x := 0.33 * w
	var tall := Vector2(1.0, -1.0)
	s.tube([Vector3(x, 0.25, -0.24), Vector3(x, 1.95, -0.24)], [0.022, 0.02], Color("#8a6844"), 4, [tall, tall])
	s.tube([Vector3(x, 1.92, -0.24), Vector3(x, 2.02, -0.24), Vector3(x, 2.32, -0.24)], [0.02, 0.055, 0.003], Color("#d6c9a4") if colony != "fire" else Color("#2a1410"), 4, [tall, tall, tall])
	_meshes[colony] = s.plain()
	return _meshes[colony]

## A block of columns x ranks. `loose` scatters them; `lying` drops that fraction.
func form(colony: String, columns: int, ranks: int, spacing: float = 0.85, loose: float = 0.12, chaos: float = 0.06, seed_: int = 1, lying: float = 0.0) -> MultiMeshInstance3D:
	# Shoulder room. The block keeps its footprint; fewer ants fill it.
	if spacing < ROOM:
		columns = maxi(2, roundi(columns * spacing / ROOM))
		ranks = maxi(2, roundi(ranks * spacing / ROOM))
		spacing = ROOM
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	material_override = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = soldier(colony)
	mm.instance_count = columns * ranks
	var tall: float = COLONY[colony].tall
	for i in range(mm.instance_count):
		var place := Vector3((i % columns - (columns - 1) * 0.5) * spacing, 0, (i / columns) * spacing)
		place += Vector3(rng.randf_range(-loose, loose), 0, rng.randf_range(-loose, loose))
		var size := tall / 1.5 * rng.randf_range(0.93, 1.07)
		var turn := Basis(Vector3.UP, rng.randf_range(-chaos, chaos))
		if rng.randf() < lying:
			turn = Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, PI * 0.5 * (1.0 if rng.randf() < 0.5 else -1.0))
			place.y = 0.2
		mm.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * size), place)) # scale-ok: the mesh is modelled 1.5 tall
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 0))
	multimesh = mm
	custom_aabb = AABB(Vector3(-columns * spacing, -1, -3), Vector3(columns * spacing * 2.0, 5, ranks * spacing + 6))
	return self

## Stand every ant on the terrain, wherever the block goes.
func follow(terrain) -> void:
	position.y = 0.0
	var m: ShaderMaterial = material_override
	m.set_shader_parameter("ground", terrain.texture)
	var a: Rect2 = terrain.AREA
	m.set_shader_parameter("area", Vector4(a.position.x, a.position.y, a.size.x, a.size.y))
	_terrain = terrain

func drive(clock: float, march: float = 0.0, fight: float = 0.0, cheer: float = 0.0, bow: float = 0.0) -> void:
	var m: ShaderMaterial = material_override
	for child in get_children():
		if _terrain != null and child is Node3D and child.has_meta("grounded"):
			var p: Vector3 = child.global_position
			child.position.y = _terrain.height(p.x, p.z)
	m.set_shader_parameter("clock", clock)
	m.set_shader_parameter("march", march)
	m.set_shader_parameter("fight", fight)
	m.set_shader_parameter("cheer", cheer)
	m.set_shader_parameter("bow", bow)
