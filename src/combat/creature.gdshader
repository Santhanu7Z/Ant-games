shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Baked chitin: waxy clearcoat over painted plates, light bleeding through
// joints and limbs, close-up grain, and a flash when struck.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic; // AO, roughness, translucency
uniform float normal_depth = 1.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.35;
uniform vec3 glow_colour : source_color = vec3(1.0, 0.42, 0.12);
uniform float translucency = 0.9;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 paint = texture(albedo_map, UV).rgb;
	vec3 orm = texture(orm_map, UV).rgb;
	// Fine pores hold up when the camera is right on the shell; fade with distance.
	float near = smoothstep(7.0, 1.5, -VERTEX.z);
	float grain = noise(UV * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * 1300.0) * 0.6 + noise(UV * 2900.0) * 0.4 - 0.5;
	ALBEDO = mix(paint * (1.0 + grain * 0.22 * near), vec3(1.0, 0.86, 0.7), flash * 0.7);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = clamp(orm.g + grain * 0.18 * near, 0.08, 1.0);
	// Creases seen edge-on would mirror the sky as chalky lines, so shine fades there.
	float open_face = smoothstep(0.05, 0.45, dot(NORMAL, VIEW));
	SPECULAR = 0.5 * mix(0.25, 1.0, open_face) * mix(0.3, 1.0, orm.r);
	CLEARCOAT = gloss * (1.0 - orm.b * 0.5) * orm.r * mix(0.15, 1.0, open_face);
	CLEARCOAT_ROUGHNESS = 0.24;
	BACKLIGHT = paint * glow_colour * orm.b * translucency * 2.0;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = vec3(1.0, 0.55, 0.3) * flash * (0.25 + edge);
}
