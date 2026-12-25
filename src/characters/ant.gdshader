shader_type spatial;
// Shell, cloth, wood, metal, leaf and gloss in one pass, so a character is one draw call.
// The mesh carries its rest pose: UV + UV2.x position, CUSTOM0.zw octahedral normal. Detail maps are
// projected from there, so they need no unwrapping, have no seams and stick to the skin as it bends.
// CUSTOM0.xy are surface coordinates along cloth. UV2.y is kind + wear. COLOR.a is baked occlusion.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D shell_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_map : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec4 flash : source_color = vec4(1.0, 0.2, 0.1, 0.0);
uniform float rim_strength = 1.0;

varying vec3 rest;
varying vec3 rest_n;
varying vec2 surf;
varying float kind_wear;

const float ROUGH[6] = float[](0.50, 0.86, 0.80, 0.34, 0.48, 0.27);
const float BUMP[6] = float[](0.30, 0.85, 1.15, 0.30, 0.25, 0.22);
const float RIMS[6] = float[](0.50, 0.55, 0.18, 0.15, 0.25, 0.60);
const float SPEC[6] = float[](0.55, 0.22, 0.30, 0.60, 0.50, 0.65);
const float SCALE[6] = float[](5.0, 9.0, 3.0, 6.0, 6.0, 5.0);
const float CAVITY[6] = float[](0.22, 0.55, 0.85, 0.30, 0.20, 0.16);

vec3 unpack_oct(vec2 e) {
	vec3 v = vec3(e, 1.0 - abs(e.x) - abs(e.y));
	if (v.z < 0.0) {
		v.xy = (1.0 - abs(v.yx)) * vec2(v.x >= 0.0 ? 1.0 : -1.0, v.y >= 0.0 ? 1.0 : -1.0);
	}
	return normalize(v);
}

void vertex() {
	rest = vec3(UV, UV2.x);
	kind_wear = UV2.y;
	surf = CUSTOM0.xy;
	rest_n = unpack_oct(CUSTOM0.zw);
}

vec4 pick(int kind, vec2 uv) {
	return kind == 2 ? texture(bark_map, uv) : texture(shell_map, uv);
}

void fragment() {
	int kind = clamp(int(kind_wear), 0, 5);
	float wear = clamp((fract(kind_wear) - 0.05) / 0.9, 0.0, 1.0);
	float s = SCALE[kind];
	vec3 dpx = dFdx(rest), dpy = dFdy(rest);
	vec4 d;
	vec3 bend;
	if (kind == 1) {
		vec2 uv = surf * s;
		d = texture(weave_map, uv);
		// Cotangent frame from derivatives: no tangents needed.
		vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
		vec2 ux = dFdx(uv), uy = dFdy(uv);
		vec3 a = cross(py, NORMAL), b = cross(NORMAL, px);
		vec3 T = a * ux.x + b * uy.x, B = a * ux.y + b * uy.y;
		float m = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
		vec2 n = d.xy * 2.0 - 1.0;
		bend = (T * n.x - B * n.y) * m;
	} else {
		// Triplanar in the rest pose; the slope is carried into view space by the surface's own motion.
		vec3 n = normalize(rest_n);
		vec3 w = pow(abs(n), vec3(5.0));
		w /= w.x + w.y + w.z;
		vec4 tx = pick(kind, rest.zy * s), ty = pick(kind, rest.xz * s), tz = pick(kind, rest.xy * s);
		d = tx * w.x + ty * w.y + tz * w.z;
		vec2 nx = tx.xy * 2.0 - 1.0, ny = ty.xy * 2.0 - 1.0, nz = tz.xy * 2.0 - 1.0;
		vec3 g = vec3(0.0, -nx.y, nx.x) * w.x + vec3(ny.x, 0.0, -ny.y) * w.y + vec3(nz.x, -nz.y, 0.0) * w.z;
		// Rest-space gradient to view space through screen derivatives.
		float gx = dot(g, dpx), gy = dot(g, dpy);
		vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
		vec3 a = cross(py, NORMAL), b = cross(NORMAL, px);
		float det = dot(px, a);
		bend = (a * gx + b * gy) * (sign(det) / max(abs(det), 1e-9));
		bend = clamp(bend, vec3(-1.0), vec3(1.0));
	}
	// Fade detail with distance so it never sparkles.
	float near = clamp(1.6 - length(fwidth(rest)) * s * 90.0, 0.0, 1.0);
	NORMAL = normalize(NORMAL + bend * BUMP[kind] * near);

	float ao = COLOR.a;
	vec3 col = COLOR.rgb * mix(1.0, 0.45 + d.b * 1.05, CAVITY[kind]);
	if (kind == 1) {
		col = mix(col, col * 1.25 + 0.03, wear * d.b);
	}
	// Occlusion deepens and warms rather than greys.
	col = mix(col * vec3(0.50, 0.40, 0.42), col, smoothstep(0.1, 1.0, ao));
	ALBEDO = mix(col, flash.rgb, flash.a);
	AO = ao;
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = clamp(ROUGH[kind] + (d.a - 0.5) * 1.1 + wear * 0.1, 0.08, 1.0);
	METALLIC = kind == 3 ? 0.8 : 0.0;
	SPECULAR = SPEC[kind] * mix(0.4, 1.0, ao);
	RIM = RIMS[kind] * rim_strength * ao;
	RIM_TINT = 0.45;
	if (kind == 4) {
		BACKLIGHT = COLOR.rgb * 0.9;
	} else if (kind == 1) {
		BACKLIGHT = COLOR.rgb * 0.22;
	}
	EMISSION = flash.rgb * flash.a * 0.6;
}
