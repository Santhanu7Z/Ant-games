shader_type spatial;
// Painted carapace: vertex colour, fine grain in the surface, a warm rim and a hit flash.
uniform float roughness_base = 0.48;
uniform float grain = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rim_colour : source_color = vec3(1.0, 0.72, 0.42);
uniform float rim_strength = 0.35;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(36.0, 34.0);
	float n = noise(p) * 0.6 + noise(p * 2.7) * 0.4;
	ALBEDO = mix(COLOR.rgb * mix(1.0, 0.80 + 0.40 * n, grain), vec3(1.0, 0.85, 0.7), flash * 0.75);
	ROUGHNESS = clamp(roughness_base + (n - 0.5) * 0.35 * grain, 0.04, 1.0);
	SPECULAR = 0.45;
	RIM = rim_strength;
	RIM_TINT = 0.6;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	EMISSION = rim_colour * edge * rim_strength * 0.10 + vec3(1.0, 0.6, 0.35) * flash * 0.6;
}
