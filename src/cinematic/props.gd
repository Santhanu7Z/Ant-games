extends RefCounted
## Set pieces for the cinematics. Each returns a node with its origin on the ground.
const Sculpt = preload("res://src/cinematic/sculpt.gd")
const BARK := Color("#7a5236")
const THREAD := Color("#e0a92f")
const COLOURS := {"fire": Color("#a8321c"), "carpenter": Color("#e2d8ba"), "leafcutter": Color("#e2aa30"), "weaver": Color("#7b68a8"), "trapjaw": Color("#3fa585")}
const CLOTH := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
uniform vec3 mark : source_color;
uniform float wind = 1.0;
void vertex() {
	float x = UV.x;
	float phase = TIME * 5.0 * wind - x * 5.5 + float(INSTANCE_ID) + MODEL_MATRIX[3].x;
	VERTEX.z += sin(phase) * x * 0.20 * wind;
	VERTEX.y += cos(phase * 0.7) * x * 0.07 - x * x * 0.22 / max(wind, 0.4);
}
void fragment() {
	vec2 p = UV - vec2(0.44, 0.5);
	float edge = 0.5 - 0.10 * sin(UV.x * 19.0) * UV.x - UV.x * 0.10;
	if (abs(p.y) > edge) discard;
	float leaf = smoothstep(0.02, 0.0, length(vec2(p.x * 1.0, p.y * (1.5 + p.x * 2.0))) - 0.24);
	leaf *= smoothstep(0.0, 0.02, abs(p.y) - 0.018);
	float weave = 0.92 + 0.08 * sin(UV.x * 190.0) * sin(UV.y * 150.0);
	ALBEDO = mix(tint, mark, leaf * 0.9) * weave * (0.75 + 0.25 * smoothstep(0.0, 0.2, UV.x));
	ROUGHNESS = 0.9;
	BACKLIGHT = tint * 0.35;
}
"""

static func twig(from: Vector3, to: Vector3, radius: float, colour: Color = BARK, bend: float = 0.05, surface: StringName = &"bark") -> MeshInstance3D:
	var s := Sculpt.new(surface)
	add_twig(s, from, to, radius, colour, bend)
	return s.done()

static func add_twig(s, from: Vector3, to: Vector3, radius: float, colour: Color = BARK, bend: float = 0.05) -> void:
	var points: Array = []
	var radii: Array = []
	var side := (to - from).cross(Vector3(0.3, 1, 0.2)).normalized() * from.distance_to(to) * bend
	for i in range(7):
		var u := i / 6.0
		points.append(from.lerp(to, u) + side * sin(u * PI) + side * 0.3 * sin(u * 11.0))
		radii.append(radius * (1.0 - 0.22 * u) * (1.18 if i in [0, 3] else 1.0))
	s.tube(points, radii, colour, 8, [], 0.10)

## Five sunk turns of plied thread around a joint, with a knot and two loose ends.
static func add_lash(s, at: Vector3, axis: Vector3, radius: float, colour: Color = THREAD) -> void:
	var before: StringName = s.current
	s.use(&"thread")
	axis = axis.normalized()
	var side := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(axis)
	var points: Array = []
	for i in range(61):
		var a := TAU * i / 12.0
		points.append(at + axis * ((i / 60.0 - 0.5) * 0.24 + 0.012 * sin(i * 1.9)) + (side * cos(a) + up * sin(a)) * radius)
	s.rope(points, 0.027, colour, 34.0)
	var knot := at + side * (radius + 0.02)
	s.ball(knot, Vector3(0.055, 0.045, 0.05), colour, 8, 6)
	for end in [-1.0, 1.0]:
		s.rope([knot, knot + side * 0.08 + axis * 0.08 * end, knot + side * 0.09 + axis * 0.17 * end + Vector3.DOWN * 0.07], 0.018, colour, 4.0)
	s.use(before)

static func banner(colony: String, height: float = 3.4, wind: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.add_child(twig(Vector3.ZERO, Vector3(0, height, 0), 0.045, BARK, 0.012))
	var cloth := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(1.5, 0.95)
	plane.subdivide_width = 14
	plane.subdivide_depth = 5
	plane.center_offset = Vector3(0.78, 0, 0)
	cloth.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = _shader("cloth", CLOTH)
	var tint: Color = COLOURS[colony]
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("mark", tint.darkened(0.72) if tint.get_luminance() > 0.35 else Color("#efd9a8"))
	mat.set_shader_parameter("wind", wind)
	cloth.material_override = mat
	root.add_child(cloth)
	cloth.position.y = height - 0.58
	return root

static var _shaders: Dictionary = {}
static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		_shaders[key] = Shader.new()
		_shaders[key].code = code
	return _shaders[key]

static func leaf_load(size: float = 1.0, colour: Color = Color("#7fa83a")) -> MeshInstance3D:
	var s := Sculpt.new(&"plant")
	s.leaf(1.5 * size, 0.55 * size, 0.18, colour, Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, -0.1, 0)))
	s.tube([Vector3(0, -0.45 * size, 0.05), Vector3(0, -0.05, 0)], [0.03, 0.022], colour.darkened(0.2), 5)
	return s.done()

## `size` 1 is 0.8 across.
static func sack(colour: Color = Color("#a68a5c"), size: float = 1.0) -> MeshInstance3D:
	var s := Sculpt.new(&"silk")
	var side: Array = []
	for p in [Vector2(0.02, 0), Vector2(0.30, 0.03), Vector2(0.39, 0.22), Vector2(0.33, 0.48), Vector2(0.12, 0.60), Vector2(0.17, 0.72), Vector2(0.02, 0.70)]:
		side.append(p * size)
	s.lathe(side, colour, 14, 0.07)
	add_lash(s, Vector3(0, 0.61 * size, 0), Vector3.UP, 0.14 * size, Color("#5b3b22"))
	return s.done()

## A four-hole shirt button, 1.1 across, standing on its rim and facing Z.
static func button(colour: Color = Color("#d9573c")) -> MeshInstance3D:
	var s := Sculpt.new(&"paint")
	var side: Array = [Vector2(0.01, 0.03), Vector2(0.34, 0.03), Vector2(0.40, 0.09), Vector2(0.50, 0.10), Vector2(0.55, 0.04), Vector2(0.55, -0.04), Vector2(0.46, -0.08), Vector2(0.01, -0.08)]
	s.lathe(side, colour, 40)
	for i in range(4):
		var a := PI * 0.25 + PI * 0.5 * i
		s.ball(Vector3(cos(a) * 0.14, 0.030, sin(a) * 0.14), Vector3(0.055, 0.008, 0.055), Color("#2a120e"), 12, 4)
	var disc := s.done()
	var root := MeshInstance3D.new()
	disc.rotation.x = PI * 0.5
	disc.position.y = 0.55
	root.add_child(disc)
	return root

static func berry(radius: float, colour: Color) -> MeshInstance3D:
	var s := Sculpt.new(&"paint")
	s.ball(Vector3(0, radius * 0.92, 0), Vector3(radius, radius * 0.94, radius), colour, 18, 12)
	s.use(&"plant")
	for i in range(5):
		s.leaf(radius * 0.8, radius * 0.22, 0.1, Color("#7f9f3c"), Transform3D(Basis(Vector3.UP, TAU * i / 5.0) * Basis(Vector3.RIGHT, 1.35), Vector3(0, radius * 1.84, 0)))
	return s.done()

static func scoop() -> Node3D:
	var root := Node3D.new()
	var s := Sculpt.new(&"cream")
	var pink := Color("#ec9db3")
	s.ball(Vector3(0, 2.7, 0), Vector3(3.1, 2.9, 3.0), pink, 40, 26, Basis.IDENTITY, 0.028)
	for i in range(17):
		var a := TAU * i / 17.0
		var r := 2.75 + 0.35 * sin(i * 2.4)
		s.ball(Vector3(cos(a) * r, 0.42 + 0.12 * sin(i * 1.7), sin(a) * r), Vector3(0.85, 0.52, 0.75), pink.lightened(0.05), 14, 8, Basis(Vector3.UP, -a), 0.03)
	var bits := [Color("#e8ae2c"), Color("#69a9b4"), Color("#f7eed8"), Color("#c24a3c")]
	s.use(&"paint")
	for i in range(46):
		var a := i * 2.399
		var h := 0.25 + 0.72 * float(i) / 46.0
		var n := Vector3(cos(a) * sqrt(1.0 - h * h), h, sin(a) * sqrt(1.0 - h * h))
		var c := Vector3(0, 2.7, 0) + n * Vector3(3.13, 2.93, 3.03)
		var along := n.cross(Vector3(sin(i), cos(i * 3.0), 0.4)).normalized() * 0.17
		s.tube([c - along, c, c + along], [0.055, 0.06, 0.055], bits[i % 4], 6)
	root.add_child(s.done())
	return root

static func puddle(radius: float, colour: Color) -> MeshInstance3D:
	var s := Sculpt.new(&"cream")
	s.lathe([Vector2(radius, 0.0), Vector2(radius * 0.96, 0.09), Vector2(radius * 0.85, 0.12), Vector2(0.02, 0.13)], colour, 40, 0.09)
	return s.done()

static func mound(radius: float, height: float) -> MeshInstance3D:
	var s := Sculpt.new(&"soil")
	var profile: Array = []
	var shades: Array = []
	for i in range(13):
		var u := i / 12.0
		profile.append(Vector2(maxf(0.02, radius * (1.0 - u) + 0.9 * (1.0 - u * u) * 0.3), height * pow(u, 1.25) + 0.12 * sin(i * 2.7) * (1.0 - u)))
		shades.append(Color("#7d4a2c").lerp(Color("#a3794c"), 0.5 + 0.5 * sin(i * 1.9)))
	s.lathe(profile, Color.WHITE, 40, 0.05, 1.0, shades)
	for i in range(90):
		var a := i * 2.399
		var u := sqrt(float(i) / 90.0)
		var r := radius * (0.12 + u * 0.95)
		var y := height * pow(clampf(1.0 - r / (radius * 1.05), 0.0, 1.0), 1.25)
		s.ball(Vector3(cos(a) * r, y, sin(a) * r), Vector3.ONE * (0.12 + 0.13 * absf(sin(i * 5.1))), Color("#8b5a37").lightened(0.1 * sin(i)), 6, 4, Basis.IDENTITY, 0.08)
	return s.done()

static func rock(size: Vector3, colour: Color = Color("#8f8472")) -> MeshInstance3D:
	var s := Sculpt.new(&"stone")
	s.ball(Vector3(0, size.y * 0.75, 0), size, colour, 18, 12, Basis.IDENTITY, 0.07)
	return s.done()

static func petal(size: float = 1.0) -> MeshInstance3D:
	var s := Sculpt.new(&"plant")
	s.leaf(size, size * 0.34, 0.22, Color("#fff6e2"), Transform3D(Basis.IDENTITY, Vector3(0, -size * 0.5, 0)), 1.25)
	return s.done()

## A dandelion parachute.
static func seed() -> MeshInstance3D:
	const K := 2.0
	var s := Sculpt.new(&"silk")
	s.tube([Vector3(0, -0.42, 0) * K, Vector3(0, -0.30, 0) * K], [0.012 * K, 0.022 * K], Color("#8a6a3c"), 6)
	s.tube([Vector3(0, -0.30, 0) * K, Vector3.ZERO], [0.009, 0.009], Color("#efe6c8"), 4)
	for i in range(26):
		var a := TAU * i / 26.0
		var out := Vector3(cos(a), 0.55 + 0.2 * (i % 2), sin(a)).normalized() * 0.2 * K
		s.tube([Vector3.ZERO, out * 0.6, out + Vector3(0, 0.03, 0)], [0.006, 0.005, 0.002], Color("#fffaf0"), 3)
	return s.done()

static func rope(from: Vector3, to: Vector3, sag: float = 0.25, colour: Color = Color("#c9ab74")) -> MeshInstance3D:
	var s := Sculpt.new(&"thread")
	var points: Array = []
	for i in range(9):
		var u := i / 8.0
		points.append(from.lerp(to, u) + Vector3.DOWN * sag * sin(u * PI))
	s.rope(points, 0.03, colour)
	return s.done()

static func stretcher() -> MeshInstance3D:
	var s := Sculpt.new()
	for x in [-0.32, 0.32]:
		add_twig(s, Vector3(x, 0, -1.25), Vector3(x, 0, 1.25), 0.04)
	s.use(&"plant")
	s.leaf(1.9, 0.42, 0.0, Color("#75863a"), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.03, 0.95)))
	return s.done()
