extends RefCounted
## The fire ants' chamber under the lawn: earth walls, roots through the roof, lanterns, and the
## shaft the storm comes down. A closed set; origin on the floor in the middle.
const Props = preload("res://src/cinematic/props.gd")
const Fx = preload("res://src/cinematic/fx.gd")
const HALL := Vector3(9.0, 6.4, 8.0)          # half width, height, half depth
const SHAFT := Vector3(-3.4, 0, -4.6)         # where the water comes in
const FALL := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1)), f.x), f.y);
}
void vertex() {
	float lump = noise(vec2(UV.x * 9.0, UV.y * 3.0 - TIME * 5.0)) - 0.5;
	VERTEX.xz *= 1.0 + 0.55 * lump + 0.45 * UV.y;
}
void fragment() {
	vec2 q = vec2(UV.x * 34.0, UV.y * 2.6 - TIME * 4.2);
	float s = noise(q) * 0.65 + noise(q * vec2(2.3, 1.7)) * 0.35;
	ALBEDO = mix(vec3(0.10, 0.11, 0.10), vec3(0.72, 0.72, 0.66), smoothstep(0.35, 0.80, s));
	ROUGHNESS = 0.8;
	SPECULAR = 0.1;
	// Thin and torn at the sides, where the sheet turns away.
	float body = smoothstep(0.05, 0.75, abs(dot(normalize(NORMAL), normalize(VIEW))));
	ALPHA = clamp((smoothstep(0.25, 0.70, s) * 0.9 + 0.12) * body, 0.0, 0.92);
}
"""
static var _fall: Shader

static func _wall(a: float, up: float) -> Vector3:
	# A dug-out dome, lumpy as a hand would leave it.
	var r := sqrt(maxf(0.0, 1.0 - pow(up, 2.4)))
	var lump := 1.0 + 0.055 * sin(a * 5.0 + up * 7.0) + 0.045 * sin(a * 11.0 - up * 9.0) + 0.03 * sin(a * 23.0 + up * 17.0)
	return Vector3(cos(a) * r * HALL.x * lump, up * HALL.y * (1.0 + 0.03 * sin(a * 7.0)), sin(a) * r * HALL.z * lump)

static func build() -> Node3D:
	var room := Node3D.new()
	var s := Props.Sculpt.new(&"soil")
	var rings: Array = []
	var middle: Array = []
	var tones: Array = []
	for r in 19:
		var up := -0.02 + 1.02 * sin(r / 18.0 * PI * 0.5)
		var ring: Array = []
		for i in 64:
			ring.append(_wall(TAU * i / 64.0, clampf(up, 0.0, 1.0)) + Vector3(0, minf(up, 0.0) * 4.0, 0))
		rings.append(ring)
		middle.append(Vector3(0, up * HALL.y * 0.6, 0))
		tones.append(Color("#6b4129").lerp(Color("#8e6240"), 0.5 + 0.5 * sin(r * 1.7)))
	s.skin(rings, middle, tones, [], -1.0)
	# The trodden floor.
	var floor_rings: Array = []
	var below: Array = []
	var trodden: Array = []
	for r in 10:
		var u := r / 9.0
		var ring: Array = []
		for i in 64:
			var p := _wall(TAU * i / 64.0, 0.0) * (0.02 + 1.03 * u)
			p.y = 0.05 * sin(p.x * 1.7) * cos(p.z * 1.3) - 0.05
			ring.append(p)
		floor_rings.append(ring)
		below.append(Vector3(0, -3.0, 0))
		trodden.append(Color("#7a5236").darkened(0.06 * sin(r * 2.1)))
	s.skin(floor_rings, below, trodden)
	# Pebbles in the walls, and clods along their foot.
	for i in 70:
		var up := fposmod(i * 0.377, 0.86)
		var a := i * 2.399
		var p := _wall(a, up) * 1.0
		s.ball(p, Vector3.ONE * (0.16 + 0.22 * absf(sin(i * 5.1))), Color("#94765a").darkened(0.12 * absf(sin(i * 1.3))), 9, 6, Basis.IDENTITY, 0.1)
	s.use(&"bark")
	# Roots of the grass above, reaching through the roof.
	for i in 11:
		var a := i * 2.05 + 0.4
		var top := _wall(a, 0.90 - 0.05 * (i % 3)) * 1.02
		var hang := 1.1 + 1.0 * absf(sin(i * 3.3))
		s.tube([top + Vector3(0, 0.3, 0), top * Vector3(0.95, 1, 0.95) + Vector3(0, -hang * 0.4, 0), top * Vector3(0.90, 1, 0.92) + Vector3(0.2 * sin(i), -hang, 0.1)], [0.14, 0.09, 0.02], Color("#a07a52"), 7)
	room.add_child(s.done())
	# Doorways to the rest of the nest, framed in twig.
	for spot in [[0.15, 1.7], [2.55, 1.5], [-2.2, 1.6]]:
		_door(room, spot[0], spot[1])
	return room

static func _door(room: Node3D, a: float, wide: float) -> void:
	var at := _wall(a, 0.0) * 0.965
	var door := Node3D.new()
	room.add_child(door)
	door.position = at
	door.rotation.y = atan2(-at.x, -at.z)
	var s := Props.Sculpt.new()
	var arch: Array = []
	for k in 9:
		var b := PI * k / 8.0
		arch.append(Vector3(cos(b) * wide * 0.62, sin(b) * wide * 1.6 + 0.02, 0))
	for k in 8:
		Props.add_twig(s, arch[k], arch[k + 1], 0.10)
	door.add_child(s.done())
	var dark := MeshInstance3D.new()
	var hole := QuadMesh.new()
	hole.size = Vector2(wide * 1.16, wide * 1.55)
	dark.mesh = hole
	dark.position = Vector3(0, wide * 0.77, -0.06)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#170d08")
	m.roughness = 1.0
	dark.material_override = m
	door.add_child(dark)

## A clay lantern on a twig, with its own light.
static func lantern(tall: float = 2.0) -> Node3D:
	var node := Node3D.new()
	var s := Props.Sculpt.new()
	Props.add_twig(s, Vector3.ZERO, Vector3(0.05, tall, 0), 0.06)
	Props.add_twig(s, Vector3(0.05, tall, 0), Vector3(0.45, tall + 0.05, 0), 0.04)
	node.add_child(s.done())
	var bulb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.17
	ball.height = 0.42
	bulb.mesh = ball
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("#ffb45d")
	glow.emission_enabled = true
	glow.emission = Color("#ff9a3c")
	glow.emission_energy_multiplier = 3.0
	bulb.material_override = glow
	bulb.position = Vector3(0.45, tall - 0.28, 0)
	bulb.name = "Bulb"
	node.add_child(bulb)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = Color("#ff9d4c")
	light.light_energy = 5.0
	light.omni_range = 9.0
	light.omni_attenuation = 1.1
	light.position = bulb.position + Vector3(0, 0, 0.3)
	node.add_child(light)
	return node

## The storm, falling in from the lawn.
static func fall(wide: float) -> MeshInstance3D:
	if _fall == null:
		_fall = Shader.new()
		_fall.code = FALL
	var node := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = wide
	tube.bottom_radius = wide * 1.15
	tube.height = HALL.y + 0.8
	tube.radial_segments = 28
	tube.rings = 24
	tube.cap_top = false
	tube.cap_bottom = false
	node.mesh = tube
	var m := ShaderMaterial.new()
	m.shader = _fall
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = SHAFT + Vector3(0, HALL.y * 0.5, 0)
	return node
