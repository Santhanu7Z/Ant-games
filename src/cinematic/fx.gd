extends RefCounted
## Weather and dust. Emitters are ordinary particle nodes, ready to add.
static var _soft: Texture2D

static func soft() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.45))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		_soft = t
	return _soft

static func _emitter(amount: int, life: float, colour: Color, size: Vector2, lit: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.visibility_aabb = AABB(Vector3(-40, -12, -40), Vector3(80, 40, 80))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if lit else BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = colour
	m.albedo_texture = soft()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	p.draw_pass_1 = q
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.18, Color.WHITE)
	fade.add_point(0.6, Color(1, 1, 1, 0.7))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	var move := ParticleProcessMaterial.new()
	move.color_ramp = ramp
	p.process_material = move
	return p

static func _box(p: GPUParticles3D, extents: Vector3) -> ParticleProcessMaterial:
	var move: ParticleProcessMaterial = p.process_material
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = extents
	return move

static func rain(area: Vector3 = Vector3(11, 0.5, 11), amount: int = 1100) -> GPUParticles3D:
	var p := _emitter(maxi(60, amount / 4), 0.5, Color(0.80, 0.88, 0.95, 0.20), Vector2(0.20, 3.0), false)
	var move := _box(p, area)
	move.direction = Vector3(0.10, -1, 0.05)
	move.spread = 1.5
	move.initial_velocity_min = 26.0
	move.initial_velocity_max = 30.0
	move.scale_min = 0.8
	move.scale_max = 1.4
	move.gravity = Vector3.ZERO
	move.color_ramp = null
	var m: StandardMaterial3D = p.draw_pass_1.material
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 4.0
	m.distance_fade_max_distance = 11.0
	p.preprocess = 1.0
	p.position.y = 10.0
	return p

## Low spray where the rain lands.
static func spatter(area: Vector3 = Vector3(9, 0.02, 9)) -> GPUParticles3D:
	var p := _emitter(260, 0.32, Color(0.82, 0.88, 0.92, 0.42), Vector2(0.24, 0.24), false)
	var move := _box(p, area)
	move.direction = Vector3.UP
	move.spread = 40.0
	move.initial_velocity_min = 1.5
	move.initial_velocity_max = 3.5
	p.preprocess = 0.5
	return p

static func dust(area: Vector3, amount: int = 60, colour: Color = Color(0.72, 0.56, 0.38, 0.22), size: float = 2.4) -> GPUParticles3D:
	var p := _emitter(amount, 3.0, colour, Vector2(size, size), true)
	var move := _box(p, area)
	move.direction = Vector3(0.6, 0.5, 0)
	move.spread = 60.0
	move.initial_velocity_min = 0.2
	move.initial_velocity_max = 0.9
	move.gravity = Vector3(0.1, 0.12, 0)
	move.scale_min = 0.5
	move.scale_max = 1.4
	p.preprocess = 3.0
	return p

## Drifting pollen or embers.
static func motes(area: Vector3, colour: Color, amount: int = 90, size: float = 0.06, rise: float = 0.1) -> GPUParticles3D:
	var p := _emitter(amount, 6.0, colour, Vector2(size, size), false)
	var move := _box(p, area)
	move.direction = Vector3(1, 0.3, 0.2)
	move.spread = 70.0
	move.initial_velocity_min = 0.1
	move.initial_velocity_max = 0.45
	move.gravity = Vector3(0, rise, 0)
	move.scale_min = 0.4
	move.scale_max = 1.3
	p.preprocess = 6.0
	return p

## One-shot eruption; call restart() to fire it.
static func burst(colour: Color, amount: int, speed: float, size: float, life: float = 1.4, solid: bool = false) -> GPUParticles3D:
	var p := _emitter(amount, life, colour, Vector2(size, size), true)
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	var move: ParticleProcessMaterial = p.process_material
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	move.emission_ring_axis = Vector3.UP
	move.emission_ring_radius = 1.5
	move.emission_ring_inner_radius = 0.2
	move.emission_ring_height = 0.2
	move.direction = Vector3.UP
	move.spread = 65.0
	move.initial_velocity_min = speed * 0.4
	move.initial_velocity_max = speed
	move.gravity = Vector3(0, -9.0 if solid else -0.6, 0)
	move.damping_min = 0.0 if solid else speed * 0.5
	move.damping_max = 0.0 if solid else speed * 0.9
	move.scale_min = 0.4
	move.scale_max = 1.5
	if solid:
		var chunk := SphereMesh.new()
		chunk.radius = size
		chunk.height = size * 1.5
		chunk.radial_segments = 7
		chunk.rings = 4
		var m := StandardMaterial3D.new()
		m.albedo_color = colour
		m.roughness = 0.9
		chunk.material = m
		p.draw_pass_1 = chunk
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return p

const WATER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 deep : source_color = vec3(0.16, 0.25, 0.24);
uniform vec3 foam : source_color = vec3(0.80, 0.86, 0.82);
uniform float swell = 0.12;
uniform float rush = 1.0;
// Whoever stands or swims in it: x, z and how much of the ring to draw.
uniform vec4 waders[12];
uniform int wading = 0;
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1)), f.x), f.y);
}
float height(vec2 p, float t) {
	vec2 q = p - vec2(0.0, t * 2.2);
	return noise(q * 0.7) + 0.5 * noise(q * 1.7 + t) + 0.22 * noise(p * 4.0 - t * 1.6);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (height(at.xz, TIME * rush) - 0.8) * swell * 2.0;
}
void fragment() {
	float t = TIME * rush;
	float e = 0.08;
	float h = height(at.xz, t);
	vec3 n = normalize(vec3((h - height(at.xz + vec2(e, 0), t)) * swell * 9.0, 1.0, (h - height(at.xz + vec2(0, e), t)) * swell * 9.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float crest = smoothstep(1.02, 1.32, h + 0.14 * noise(at.xz * 7.0 - vec2(0.0, t * 3.0)));
	ALBEDO = mix(deep, foam, crest * clamp(rush * 0.8, 0.0, 0.85));
	ROUGHNESS = mix(0.10, 0.7, crest);
	SPECULAR = 0.6;
	float broken = 0.0;
	for (int i = 0; i < wading; i++) {
		float d = distance(at.xz, waders[i].xy) + 0.10 * noise(at.xz * 6.0 + t);
		float collar = smoothstep(0.62, 0.34, d);
		float ring = smoothstep(0.10, 0.0, abs(d - 0.5 - 0.75 * fract(TIME * 0.9 + float(i) * 0.37))) * smoothstep(1.35, 0.6, d);
		broken = max(broken, waders[i].z * max(collar * 0.8, ring * 0.65));
	}
	ALBEDO = mix(ALBEDO, foam, broken);
	ROUGHNESS = mix(ROUGHNESS, 0.7, broken);
	float rim = length(UV - 0.5) * 2.0;
	ALPHA = (1.0 - smoothstep(0.86, 1.0, rim)) * 0.95;
}
"""
static var _water: Shader

static func water(size: Vector2, swell: float, rush: float) -> MeshInstance3D:
	if _water == null:
		_water = Shader.new()
		_water.code = WATER
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 60
	plane.subdivide_depth = 60
	node.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = _water
	m.set_shader_parameter("swell", swell)
	m.set_shader_parameter("rush", rush)
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## The water breaks around everybody who is in it, so they are seen to be in it and not on it.
static func wade(sheet: MeshInstance3D, actors: Array) -> void:
	var at := PackedVector4Array()
	var level := sheet.global_position.y
	for one in actors:
		var p: Vector3 = one.global_position
		var deep := level - p.y
		if at.size() < 12:
			at.append(Vector4(p.x, p.z, smoothstep(0.0, 0.25, deep) * (1.0 - smoothstep(one.height, one.height + 0.3, deep)), 0))
	var count := at.size()
	at.resize(12)
	sheet.material_override.set_shader_parameter("waders", at)
	sheet.material_override.set_shader_parameter("wading", count)
