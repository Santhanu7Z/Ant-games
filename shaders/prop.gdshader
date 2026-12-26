shader_type spatial;
// Painted props: vertex colour (sRGB, with baked occlusion) times a grey grain, plus optional moss on top faces.
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool triplanar = false;
uniform float uv_scale = 1.0;
uniform float contrast = 1.0;
uniform float roughness = 0.85;
uniform float metallic = 0.0;
uniform float normal_strength = 0.6;
uniform float moss_amount = 0.0;
uniform float subsurface = 0.0;
varying vec3 world;
varying vec3 wn;
varying vec3 local;
varying vec3 ln;
uniform float scratched = 0.0; // fine handling marks on metal and plastic
uniform float sculpt = 0.0; // 1 when the grain also carries cavity (G) and worn edges (B)
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
	// Broken import normals would turn into white blooms after glow.
	if (!(dot(NORMAL, NORMAL) > 0.1)) NORMAL = vec3(0.0, 1.0, 0.0);
	ln = NORMAL;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 gr;
	if (triplanar) {
		vec3 w = pow(abs(normalize(ln)), vec3(4.0));
		w /= w.x + w.y + w.z;
		vec3 p = local * uv_scale;
		gr = texture(grain, p.zy).rgb * w.x + texture(grain, p.xz).rgb * w.y + texture(grain, p.xy).rgb * w.z;
		vec2 b = (texture(grain_n, p.zy).rg - 0.5) * w.x + (texture(grain_n, p.xz).rg - 0.5) * w.y + (texture(grain_n, p.xy).rg - 0.5) * w.z;
		vec3 bump = (b.x * vec3(0.6, 0.0, 0.8) + b.y * vec3(0.0, 1.0, 0.0)) * 2.0 * normal_strength;
		vec3 n = normalize(normalize(ln) - bump + normalize(ln) * dot(bump, normalize(ln)));
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	} else {
		gr = texture(grain, UV * uv_scale).rgb;
		NORMAL_MAP = texture(grain_n, UV * uv_scale).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
	float g = gr.r;
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * clamp(1.0 + (g - 0.5) * 2.0 * contrast, 0.12, 2.2);
	if (sculpt > 0.0) {
		base *= mix(1.0, 0.16 + 0.98 * gr.g, sculpt);
		base = mix(base, base * 1.55 + vec3(0.055, 0.042, 0.028), gr.b * sculpt);
		// Grey-green lichen in scattered patches.
		float li = smoothstep(0.69, 0.80, texture(noise_tex, UV * 0.21 + world.xz * 0.08).g * 0.62 + texture(noise_tex, UV * 1.7).r * 0.22 + gr.r * 0.22) * float(!triplanar);
		base = mix(base, vec3(0.27, 0.29, 0.15) * (0.4 + 0.8 * gr.r) * gr.g, li * 0.6);
	}
	float mark = 0.0;
	if (scratched > 0.0) {
		vec2 q = vec2(atan(local.z, local.x) * 0.5 + local.x * 0.2, local.y + local.z * 0.3);
		float s1 = texture(noise_tex, vec2(q.x * 0.5 + q.y * 0.35, q.y * 5.0)).g;
		float s2 = texture(noise_tex, vec2(q.x * 4.0 - q.y * 3.0, q.y * 0.4 + q.x * 0.5) + 0.37).r;
		mark = (smoothstep(0.62, 0.72, s1) * 0.7 + smoothstep(0.64, 0.74, s2)) * scratched;
		// A cut catches the key on one lip and breaks up the reflection on the other.
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 across = cross(dpdy, NORMAL);
		vec3 along = cross(NORMAL, dpdx);
		float area = dot(dpdx, across);
		vec3 slope = across * dFdx(mark) + along * dFdy(mark);
		NORMAL = normalize(NORMAL + clamp(slope * sign(area) * .003 / max(abs(area), 1e-8), vec3(-.2), vec3(.2)));
		base *= 1.0 + 0.22 * mark - 0.18 * smoothstep(0.45, 0.70, texture(noise_tex, q * 0.6).b) * scratched;
	}
	float cover = 0.0;
	if (moss_amount > 0.0) {
		vec3 nz = texture(noise_tex, world.xz * 0.21 + world.y * 0.13).rgb;
		cover = smoothstep(0.62, 0.78, normalize(wn).y * 0.45 + nz.g * 0.42 + moss_amount * 0.45 - g * 0.12);
		vec4 m = texture(moss_tex, world.xz * 0.45 + world.y * 0.2);
		base = mix(base, m.rgb * (0.5 + 0.7 * m.a) * mix(0.5, 1.0, COLOR.g), cover);
	}
	ALBEDO = base;
	ROUGHNESS = mix(clamp(roughness + (0.5 - g) * 0.2 + mark * 0.16, 0.05, 1.0), 0.95, cover);
	METALLIC = metallic * (1.0 - cover);
	SPECULAR = 0.35;
	BACKLIGHT = base * subsurface;
}
