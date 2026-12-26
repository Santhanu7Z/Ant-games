shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, shadows_disabled;
// Still pond: ripples, a depth-tinted bed and a soft damp edge. Reflections come from the pond's probe.
uniform sampler2D ripple_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D planar : source_color, filter_linear, repeat_disable;
uniform bool use_planar = false;
uniform float puddle = 0.0; // 1: a film of water on trodden earth, with its own outline
// xy is the footprint, z its age in seconds, w its strength.
uniform vec4 contacts[4];
varying vec3 world;

vec2 wake_slope(vec2 p) {
	vec2 result = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 hit = contacts[i];
		if (hit.w <= 0.0) continue;
		vec2 delta = p - hit.xy;
		float d = length(delta);
		float t = hit.z;
		float front = d - (0.055 + t * 2.7);
		float band = front / (0.085 + 0.12 * t);
		float envelope = exp(-band * band) * (1.0 - smoothstep(0.04, 0.76, t));
		result += delta / max(d, 0.03) * (sin(band * 4.4) * envelope * hit.w * 0.75);
	}
	return result;
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float bed(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	return -v.z / v.w;
}
vec4 mirror(vec3 from, vec3 dir, mat4 proj, mat4 inv) {
	// Marches the depth buffer so reeds, rocks and the ice cream stand in the water.
	float t = 0.15;
	for (int i = 0; i < 40; i++) {
		t *= 1.17;
		vec3 q = from + dir * t;
		vec4 c = proj * vec4(q, 1.0);
		if (c.w <= 0.0) break;
		vec2 uv = c.xy / c.w * 0.5 + 0.5;
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y > 1.0 || uv.y < 0.0) break;
		float gap = -q.z - bed(uv, inv);
		if (gap > 0.0 && gap < 0.25 + t * 0.22) {
			float a = t / 1.17, b = t;
			for (int k = 0; k < 5; k++) {
				float mid = (a + b) * 0.5;
				vec4 e = proj * vec4(from + dir * mid, 1.0);
				vec2 f = e.xy / e.w * 0.5 + 0.5;
				if (-(from + dir * mid).z > bed(f, inv)) { b = mid; uv = f; } else a = mid;
			}
			vec2 edge = smoothstep(vec2(0.0), vec2(0.08), uv) * smoothstep(vec2(1.0), vec2(0.92), uv);
			return vec4(textureLod(screen, uv, 0.0).rgb, edge.x * edge.y);
		}
	}
	return vec4(0.0);
}
void fragment() {
	vec2 p = world.xz;
	vec3 n = texture(ripple_n, p * 0.10 + TIME * vec2(0.010, 0.006)).rgb * 0.5 + texture(ripple_n, p.yx * 0.23 - TIME * vec2(0.013, 0.008)).rgb * 0.5;
	vec2 wake = wake_slope(p);
	vec2 slope = n.rg - 0.5 + wake;
	float here = -VERTEX.z;
	float depth = max(bed(SCREEN_UV, INV_PROJECTION_MATRIX) - here, 0.0);
	vec2 uv = SCREEN_UV + slope * 0.03 * clamp(depth, 0.0, 1.0);
	float bent = bed(uv, INV_PROJECTION_MATRIX) - here;
	if (bent < 0.0) { uv = SCREEN_UV; bent = depth; }
	vec3 below = texture(screen, uv).rgb;
	vec3 tint = exp(-bent * vec3(1.35, 0.62, 0.80));
	vec3 deep = vec3(0.018, 0.055, 0.045);
	if (puddle > 0.5) { slope = slope * 0.35 + wake * 0.65; tint = vec3(0.42, 0.38, 0.33); deep = vec3(0.020, 0.017, 0.012); below = texture(screen, SCREEN_UV).rgb; }
	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	EMISSION = (below * tint + deep * (1.0 - tint.g)) * (1.0 - fres);
	vec3 up = normalize((VIEW_MATRIX * vec4(slope.x * 0.10, 1.0, slope.y * 0.10, 0.0)).xyz);
	vec3 ray = reflect(-VIEW, up);
	vec4 seen;
	if (use_planar) {
		vec2 reflected = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + slope * 0.022;
		vec2 border = smoothstep(vec2(0.0), vec2(0.03), min(reflected, 1.0 - reflected));
		seen = vec4(texture(planar, reflected).rgb, border.x * border.y);
	} else {
		seen = mirror(VERTEX, ray, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
	}
	// Lift the mirror slightly above physics so the pond reads as water from Pip's height.
	fres = clamp(fres * 1.3 + 0.08, 0.0, 1.0);
	EMISSION = mix(EMISSION, seen.rgb * fres + EMISSION * (1.0 - fres), seen.a);
	ALBEDO = vec3(0.0);
	NORMAL_MAP = vec3(clamp(n.rg + wake, vec2(0.0), vec2(1.0)), 1.0);
	NORMAL_MAP_DEPTH = 0.055;
	ROUGHNESS = 0.03;
	SPECULAR = 0.5 * (1.0 - seen.a);
	ALPHA = puddle > 0.5 ? smoothstep(0.0, 0.10, UV.x) : smoothstep(0.0, 0.05, depth);
}
