shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, shadows_disabled;
// Still pond: ripples, a depth-tinted bed and a soft damp edge. Reflections come from the pond's probe.
uniform sampler2D ripple_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float bed(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	return -v.z / v.w;
}
void fragment() {
	vec2 p = world.xz;
	vec3 n = texture(ripple_n, p * 0.10 + TIME * vec2(0.010, 0.006)).rgb * 0.5 + texture(ripple_n, p.yx * 0.23 - TIME * vec2(0.013, 0.008)).rgb * 0.5;
	vec2 slope = n.rg - 0.5;
	float here = -VERTEX.z;
	float depth = max(bed(SCREEN_UV, INV_PROJECTION_MATRIX) - here, 0.0);
	vec2 uv = SCREEN_UV + slope * 0.03 * clamp(depth, 0.0, 1.0);
	float bent = bed(uv, INV_PROJECTION_MATRIX) - here;
	if (bent < 0.0) { uv = SCREEN_UV; bent = depth; }
	vec3 below = texture(screen, uv).rgb;
	vec3 tint = exp(-bent * vec3(1.35, 0.62, 0.80));
	vec3 deep = vec3(0.018, 0.055, 0.045);
	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	EMISSION = (below * tint + deep * (1.0 - tint.g)) * (1.0 - fres);
	ALBEDO = vec3(0.0);
	NORMAL_MAP = vec3(n.rg, 1.0);
	NORMAL_MAP_DEPTH = 0.055;
	ROUGHNESS = 0.03;
	SPECULAR = 0.5;
	ALPHA = smoothstep(0.0, 0.05, depth);
}
