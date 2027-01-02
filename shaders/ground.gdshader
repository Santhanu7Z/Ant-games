shader_type spatial;
render_mode diffuse_lambert;
#include "res://shaders/districts.gdshaderinc"
// Dirt, moss and litter blended by height, with routes and clearings taken from layout.gd.
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pellets : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pellets_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 trails[16];
uniform float widths[16];
uniform int trail_count = 0;
uniform int neutral_from = 6;
uniform vec3 clearings[48];
uniform int clearing_count = 0;
// Puddles: x, z, radius, phase. The water itself is a mesh with the same outline.
uniform vec4 puddles[16];
uniform int puddle_count = 0;
uniform vec2 pond_center;
uniform vec2 pond_radii;
// Colony soils: x, z, radius, kind (1 red fire earth, 2 sawdust, 3 dark litter, 4 pale worked earth).
uniform vec4 soils[16];
uniform int soil_count = 0;
varying vec3 world;

float seg(vec2 p, vec4 s) {
	vec2 ab = s.zw - s.xy;
	return length(p - s.xy - ab * clamp(dot(p - s.xy, ab) / dot(ab, ab), 0.0, 1.0));
}
vec3 open_ground(vec2 p) {
	float d = 1e6, n = 1e6, rut = 1e6;
	for (int i = 0; i < trail_count; i++) {
		float c = seg(p, trails[i]);
		rut = min(rut, abs(c - widths[i] * 0.42));
		float e = c - widths[i];
		d = min(d, e);
		if (i >= neutral_from) n = min(n, e);
	}
	for (int i = 0; i < clearing_count; i++) d = min(d, length(p - clearings[i].xy) - clearings[i].z);
	// The cutters carry leaves from the meadow to the bench under the oak.
	vec2 oak = p - vec2(-210.0, -204.0);
	if (abs(oak.x) < 12.0 && abs(oak.y) < 24.0) {
		float walk = abs(oak.x - 1.2 * sin(oak.y * 0.43));
		d = min(d, max(walk - 1.8, max(-8.0 - oak.y, oak.y - 18.0)));
		rut = min(rut, max(abs(walk - 0.91),max(5.8-oak.y,oak.y-17.2)));
		d = min(d, length(oak + vec2(0.0, 3.0)) - 4.2);
	}
	return vec3(d, n, rut);
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = world.xz;
	// Tighter gradients than the hardware picks: earth stays sharp when seen from ankle height.
	vec2 gx = dFdx(p) * 0.42, gy = dFdy(p) * 0.42;
	vec3 broad = texture(noise_tex, p * 0.031).rgb;
	vec3 near = texture(noise_tex, p * 0.17).rgb;
	vec3 od = open_ground(p + (near.rb - 0.5) * 0.7);
	float d = od.x + (near.g - 0.5) * 2.2 + (broad.r - 0.5) * 1.3;
	float dist = length(world - CAMERA_POSITION_WORLD);
	float away = smoothstep(18.0, 60.0, dist);

	vec4 a = texture(dirt, p * 0.143);
	vec4 b = texture(moss, p * 0.27);
	vec4 c = texture(litter, p * 0.13);
	// A second, larger copy hides the repeat from the air.
	a = mix(a, texture(dirt, p.yx * 0.049 + 0.3), away * 0.6);
	b = mix(b, texture(moss, p.yx * 0.071 + 0.4), away * 0.6);

	// Moss creeps over the dirt in islands and thickens toward the plants.
	float islands = smoothstep(0.53, 0.70, broad.g * 0.6 + near.r * 0.5) * smoothstep(-3.8, -0.9, od.x) * 0.95;
	float wb = max(smoothstep(-0.9, 0.7, d), islands);
	float wc = smoothstep(0.50, 0.66, near.r * 0.55 + broad.b * 0.15 + broad.g * 0.35) * smoothstep(0.4, 2.0, d) * (1.0 - away * 0.6);
	// Worn approach to the nest bridge, matching planting.gd.
	float verge = seg(p, vec4(-2.1, 0.9, -6.5, -3.65));
	wb *= smoothstep(0.34, 1.15, verge + (near.g - 0.5) * 0.36);
	float wa = 1.0 - wb;
	wb *= 1.0 - wc;
	wc *= 1.0 - wa;
	vec3 hgt = vec3(a.a + wa, b.a * 0.8 + wb, c.a + wc) - (1.0 - step(0.001, vec3(wa, wb, wc))) * 9.0;
	vec3 w = max(hgt - max(hgt.x, max(hgt.y, hgt.z)) + 0.48, 0.0);
	w /= w.x + w.y + w.z;

	vec3 dirt_col = mix(vec3(dot(a.rgb, vec3(0.3, 0.6, 0.1))), a.rgb, 0.48) * (0.50 + 0.40 * broad.r) * vec3(1.00, 0.99, 0.92);
	// Crumb-sized detail for the first few centimetres in front of the lens.
	float close = smoothstep(13.0, 3.0, dist);
	vec3 crumb = textureGrad(pellets, p * 0.58, gx * 0.58, gy * 0.58).rgb;
	float touch = smoothstep(3.6, 1.0, dist);
	vec3 grain = textureGrad(pellets, p.yx * 2.3 + 0.2, gx.yx * 2.3, gy.yx * 2.3).rgb;
	dirt_col *= mix(1.0, (0.30 + 0.88 * grain.g) * (0.75 + 0.5 * grain.r), touch * 0.8);
	dirt_col *= mix(1.0, (0.22 + 0.98 * crumb.g) * (0.72 + 0.56 * crumb.r) * (1.0 + 0.5 * crumb.b), close * 0.85);
	// Trodden centre is paler and warmer, edges are damp.
	dirt_col *= mix(0.72, 1.08, smoothstep(0.6, -1.8, od.x));
	// Compacted earth on the supply road has fewer loose grains.
	float apron = 1.0 - smoothstep(9.0, 18.0, length(p - vec2(0.0, 3.0)));
	float packed_earth = 1.0 - smoothstep(1.2, 3.9, abs(p.x) + near.r - 0.5);
	float worn = apron * max(0.9 * packed_earth, smoothstep(0.28, 0.68, near.b * 0.42 + broad.r * 0.58)) * w.x;
	dirt_col = mix(dirt_col, vec3(0.235, 0.126, 0.060) * (0.6 + 0.8 * broad.r), worn * 0.68);
	// Feet and wheels press two soft hollows along every trail.
	float rut = smoothstep(0.42, 0.05, od.z) * smoothstep(0.75, 0.35, broad.b);
	dirt_col *= (1.0 - 0.42 * rut) * mix(0.72, 1.18, smoothstep(0.30, 0.70, near.b));
	float neutral = smoothstep(0.6, -0.8, od.y);
	dirt_col = mix(dirt_col, dot(dirt_col, vec3(0.35, 0.5, 0.15)) * vec3(1.23, 1.19, 1.08), neutral * 0.7);
	vec3 moss_col = b.rgb * vec3(0.84, 0.93, 1.0) * mix(vec3(0.70, 0.82, 0.72), vec3(1.10, 1.0, 0.72), broad.r);
	moss_col = mix(moss_col, moss_col * 0.55, smoothstep(1.5, 5.0, d) * (1.0 - away));
	vec3 col = dirt_col * w.x + moss_col * w.y + c.rgb * w.z * 0.9;

	for (int i = 0; i < soil_count; i++) {
		float r = 1.0 - length(p - soils[i].xy) / soils[i].z;
		float k = smoothstep(0.0, 0.35, r + (near.g - 0.5) * 0.5);
		if (k > 0.0) {
			int kind = int(soils[i].w);
			vec3 t = vec3(0.415, 0.325, 0.225);
			if (kind == 1) t = vec3(0.33, 0.195, 0.115);
			if (kind == 2) t = vec3(0.59, 0.47, 0.31);
			if (kind == 3) t = vec3(0.10, 0.07, 0.045);
			vec3 s = (kind == 3) ? c.rgb * 0.8 : t * (0.35 + 1.5 * a.a);
			col = mix(col, s, k);
			w = mix(w, (kind == 3) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0), k);
		}
	}
	// Broad swathes of dry thatch between greener stands outside the settlement.
	float meadow = smoothstep(82.0, 128.0, length(p));
	vec3 field = texture(noise_tex, p * 0.0027).rgb;
	float straw = smoothstep(0.38, 0.71, field.r * 0.75 + broad.b * 0.25);
	col *= mix(vec3(1.0), mix(vec3(0.65, 0.82, 0.82), vec3(1.32, 1.16, 0.86), straw), meadow);
	float e = length((p - pond_center) / pond_radii) + (near.g - 0.5) * 0.12;
	float wet = smoothstep(1.16, 0.98, e);
	vec3 mud = a.rgb * mix(vec3(0.55, 0.50, 0.42), vec3(0.16, 0.20, 0.15), smoothstep(1.0, 0.7, e));
	col = mix(col, mud, wet);
	ALBEDO = col * (0.72 + 0.45 * dot(w, vec3(a.a, b.a, c.a)));
	vec3 bump = (mix(vec4(0.5, 0.5, 1.0, 1.0), texture(dirt_n, p * 0.143) * 0.6 + texture(dirt_n, p.yx * 0.037 + 0.2) * 0.4, 0.95) * w.x + texture(moss_n, p * 0.27) * w.y + texture(litter_n, p * 0.13) * w.z).rgb;
	bump = mix(bump, textureGrad(pellets_n, p * 0.58, gx * 0.58, gy * 0.58).rgb, close * 0.55 * w.x);
	bump = mix(bump, textureGrad(pellets_n, p.yx * 2.3 + 0.2, gx.yx * 2.3, gy.yx * 2.3).rgb, touch * 0.45 * w.x);
	// Damp earth is only darker; the lowest dips hold small clear puddles.
	float dip = a.a * 0.6 + broad.b * 0.5 - rut * 0.10;
	float damp = w.x * smoothstep(0.52, 0.30, dip) * (1.0 - neutral);
	float puddle = 0.0;
	float soaked = 0.0;
	for (int i = 0; i < puddle_count; i++) {
		vec2 v = p - puddles[i].xy;
		float a0 = atan(v.y, v.x), s = puddles[i].w;
		float e0 = length(v) - puddles[i].z * (1.0 + 0.20 * sin(a0 * 2.0 + s) + 0.10 * sin(a0 * 3.0 + s * 2.0) + 0.04 * sin(a0 * 5.0 + s));
		puddle = max(puddle, smoothstep(0.03, -0.03, e0));
		soaked = max(soaked, smoothstep(0.26, 0.05, e0 + (crumb.r - 0.5) * 0.10));
	}
	damp = max(damp, soaked);
	ALBEDO = mix(ALBEDO, a.rgb * vec3(0.30, 0.25, 0.21) * (0.6 + 0.6 * crumb.r), soaked * 0.85);
	NORMAL_MAP = mix(bump, vec3(0.5, 0.5, 1.0), puddle);
	NORMAL_MAP_DEPTH = (0.72 - away * 0.42) * (1.0 - 0.67 * worn - 0.62 * apron * w.y);
	ALBEDO *= (1.0 - damp * 0.34) * (1.0 - puddle * 0.45);
	ROUGHNESS = mix(mix(mix(0.93, 0.72, damp), 0.62, soaked), 0.35, wet * 0.8);
	ROUGHNESS = mix(ROUGHNESS, 0.96, apron * w.y);
	SPECULAR = mix(0.2 - 0.17 * apron, 0.5, max(wet, soaked * 0.3));
	// Blend out fine relief in the shadow of the oak beyond a few body lengths.
	float market = (1.0 - smoothstep(12.0, 22.0, length(p - vec2(-210.0,-201.0)))) * smoothstep(2.0, 8.0, dist);
	NORMAL_MAP_DEPTH *= 1.0 - market * 0.68;
	SPECULAR *= 1.0 - market * 0.55;
	ALBEDO = mix(ALBEDO, mix(vec3(0.155,0.094,0.054),vec3(0.072,0.092,0.032),w.y) * (0.62 + 0.8*broad.g), 0.38 * market);
	float extension = smoothstep(378.0, 388.0, max(abs(p.x),p.y));
	if (extension > 0.0) {
		vec3 field = outer_garden(p,vec3(0.19,0.26,0.075));
		ALBEDO = mix(ALBEDO,field*(0.44+0.43*crumb.r+0.32*a.a),extension);
	}
}
