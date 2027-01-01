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
uniform bool worktop = false;
uniform bool peeled = false;
uniform bool end_grain = false;
uniform bool aggregate = false;
uniform bool terracotta = false;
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
// Only loose gravel and meadow fungi opt into the yard's contact buffer.
uniform int brush_kind = 0;
uniform float model_height = 1.0;
uniform vec4 brushes[8];
uniform float brush_y[8];
uniform vec4 brush_bounds;
uniform int brush_count = 0;

vec3 displace_prop(vec3 root, float height, float scale_y) {
	vec2 bend = vec2(0.0);
	for (int i = 0; i < brush_count; i++) {
		vec4 hit = brushes[i];
		vec2 delta = root.xz - hit.xy;
		float d2 = dot(delta, delta);
		float reach = 1.0 - smoothstep(0.35, 1.15, abs(root.y - brush_y[i]));
		float weight = reach * hit.w * (1.0 - smoothstep(0.0, hit.z * hit.z, d2));
		bend += weight * delta * inversesqrt(d2 + 0.012);
	}
	bend *= inversesqrt(0.45 + dot(bend, bend));
	if (brush_kind == 2) {
		// Translate gravel as a unit. Stones big enough to block a wheel stay put.
		float travel = min(0.23, scale_y * 1.4) * (1.0 - smoothstep(0.32, 0.48, scale_y));
		return vec3(bend.x, 0.35 * dot(bend, bend), bend.y) * travel;
	}
	// Bend from the foot of the stalk, keeping the cap together.
	float arm = clamp(height, 0.0, scale_y * 0.68);
	return vec3(bend.x, -0.32 * dot(bend, bend), bend.y) * (arm * 0.74);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
	if (brush_kind != 0 && brush_count > 0) {
		vec3 root = MODEL_MATRIX[3].xyz;
		if (all(greaterThanEqual(root.xz, brush_bounds.xy)) && all(lessThanEqual(root.xz, brush_bounds.zw))) {
			world += displace_prop(root, world.y - root.y, model_height * length(MODEL_MATRIX[1].xyz));
			VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
		}
	}
	// Broken import normals would turn into white blooms after glow.
	if (!(dot(NORMAL, NORMAL) > 0.1)) NORMAL = vec3(0.0, 1.0, 0.0);
	ln = NORMAL;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 gr;
	float knot_tone = 1.0;
	float wear = 0.0;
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
		vec2 grain_uv = UV * uv_scale;
		if (worktop) {
			// Follow the board across its face and down the front bevel.
			vec2 timber = vec2(local.x, local.z + 0.68 - local.y);
			vec2 waviness = textureLod(noise_tex, timber * vec2(0.21,0.53), 3.5).rg - 0.5;
			grain_uv.x += 0.043 * waviness.x + 0.016 * waviness.y;
			grain_uv.y += 0.02 * waviness.y;
			// Match the three shallow pockets sculpted in settlement.py.
			vec2 knots[3] = {vec2(-0.69,0.858), vec2(0.76,0.794), vec2(0.15,-0.27)};
			for (int i=0; i<3; i++) {
				vec2 d = (timber - knots[i]) * vec2(5.3, 12.8);
				float radius = length(d) + waviness.y * 0.18;
				float band = cos(radius * 29.0) * (1.0 - smoothstep(0.12, 0.45, fwidth(radius)*29.0));
				grain_uv.x += d.y * 0.063 * exp(-radius * radius);
				knot_tone *= 1.0 - (0.48 + band * 0.20) * exp(-2.0 * radius * radius);
			}
		}
		gr = texture(grain, grain_uv).rgb;
		NORMAL_MAP = texture(grain_n, grain_uv).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
	float g = gr.r;
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * clamp(1.0 + (g - 0.5) * 2.0 * contrast, 0.12, 2.2);
	if (worktop) {
		float pores = texture(noise_tex, local.xz * vec2(1.5, 6.2)).r;
		float plane = texture(noise_tex, local.xz * vec2(0.13, 1.9)).b;
		base *= knot_tone * (0.75 + 0.34 * plane + 0.16 * pores);
		wear = 0.16 * (pores - 0.5);
	}
	if (sculpt > 0.0) {
		base *= mix(1.0, 0.16 + 0.98 * gr.g, sculpt);
		base = mix(base, base * 1.55 + vec3(0.055, 0.042, 0.028), gr.b * sculpt);
		// Grey-green lichen in scattered patches.
		float li = smoothstep(0.69, 0.80, texture(noise_tex, UV * 0.21 + world.xz * 0.08).g * 0.62 + texture(noise_tex, UV * 1.7).r * 0.22 + gr.r * 0.22) * float(!triplanar);
		base = mix(base, vec3(0.27, 0.29, 0.15) * (0.4 + 0.8 * gr.r) * gr.g, li * 0.6);
	}
	if (peeled) {
		float exposed = smoothstep(0.48,0.67,texture(noise_tex, UV * vec2(0.92,0.21)).g);
		base = mix(base, vec3(0.62,0.36,0.135) * (0.84 + 0.3 * g), exposed * 0.68);
	}
	if (end_grain && abs(ln.x) > 0.95) {
		// Saw cuts have no longitudinal UV span. Expose curved growth rings.
		vec2 cut = local.zy;
		float fibres = texture(noise_tex, cut * 0.83).r;
		float ring = length(cut + vec2(0.24, 0.4)) * 156.0 + fibres * 2.4;
		float grain_line = smoothstep(0.15, 0.92, cos(ring));
		base *= 0.82 + fibres * 0.52 - grain_line * 0.29;
	}
	if (aggregate) {
		// Weathered paving: sand and small stones in cement, rain stains, thin lichen.
		// Seen by an ant, so nothing is a magnified blot: large shapes fade softly, and
		// every edge is broken up by a finer grain.
		vec3 side = abs(normalize(ln));
		vec2 q = side.y > 0.6 ? local.xz : (side.z > side.x ? local.xy : local.zy);
		float sand = texture(grain, q * 1.9).r - 0.5;
		vec3 bits = texture(noise_tex, q * 0.47).rgb;
		vec3 wide = texture(noise_tex, q * 0.031 + 0.4).rgb;
		base = mix(base, vec3(dot(base, vec3(0.30, 0.59, 0.11))), 0.42);
		base *= (0.84 + 0.36 * smoothstep(0.2, 0.8, wide.r)) * (1.0 + 0.55 * sand);
		float pebble = smoothstep(0.60, 0.72, bits.g + sand * 0.16);
		base = mix(base, base * mix(vec3(0.66, 0.68, 0.74), vec3(1.36, 1.28, 1.14), bits.r), pebble * 0.62);
		base *= 1.0 - 0.5 * smoothstep(0.66, 0.80, bits.b + sand * 0.2);		// pits
		// Rain runs down from the lip.
		float run = texture(noise_tex, vec2(q.x * 0.16, q.y * 0.013)).g * 0.6 + texture(noise_tex, vec2(q.x * 0.6, q.y * 0.03)).r * 0.4;
		base *= 1.0 - 0.30 * smoothstep(0.45, 0.75, run) * (1.0 - side.y);
		float crust = texture(noise_tex, q * 0.09).g * 0.5 + texture(noise_tex, q * 0.55 + 0.3).g * 0.26 + sand * 0.42 + 0.10;
		vec3 lichen = mix(vec3(0.33, 0.35, 0.25), vec3(0.42, 0.33, 0.12), smoothstep(0.45, 0.7, wide.b));
		base = mix(base, lichen * (0.8 + 0.8 * gr.r), smoothstep(0.50, 0.68, crust) * 0.55);
	}
	float mark = 0.0;
	if (scratched > 0.0) {
		vec2 q = vec2(atan(local.z, local.x) * 0.5 + local.x * 0.2, local.y + local.z * 0.3);
		// Crossing hairline scuffs on the polished lips.
		float score = texture(noise_tex, vec2(q.x + q.y * 0.7, q.y * 0.05), 0.65).b;
		float s1 = texture(noise_tex, vec2(q.x * 0.5 + q.y * 0.35, q.y * 5.0)).g;
		float s2 = texture(noise_tex, vec2(q.x * 4.0 - q.y * 3.0, q.y * 0.4 + q.x * 0.5) + 0.37).r;
		mark = (0.52 * smoothstep(0.70, 0.78, score) + smoothstep(0.62, 0.72, s1) * 0.7 + smoothstep(0.64, 0.74, s2)) * scratched;
		// A cut catches the key on one lip and breaks up the reflection on the other.
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 across = cross(dpdy, NORMAL);
		vec3 along = cross(NORMAL, dpdx);
		float area = dot(dpdx, across);
		vec3 slope = across * dFdx(mark) + along * dFdy(mark);
		NORMAL = normalize(NORMAL + clamp(slope * sign(area) * .0012 / max(abs(area), 1e-8), vec3(-.2), vec3(.2)));
		base *= 1.0 + 0.22 * mark - 0.18 * smoothstep(0.45, 0.70, texture(noise_tex, q * 0.6).b) * scratched;
	}
	float cover = 0.0;
	if (moss_amount > 0.0) {
		vec3 nz = texture(noise_tex, world.xz * 0.21 + world.y * 0.13).rgb;
		cover = smoothstep(0.62, 0.78, normalize(wn).y * 0.45 + nz.g * 0.42 + moss_amount * 0.45 - g * 0.12);
		vec4 m = texture(moss_tex, world.xz * 0.45 + world.y * 0.2);
		base = mix(base, m.rgb * (0.5 + 0.7 * m.a) * mix(0.5, 1.0, COLOR.g), cover);
	}
	if (terracotta) {
		// Kiln-darkened clay and pale salt deposits below the lip.
		float deposit = texture(noise_tex, local.xz * 0.51 + local.y * 0.08).r;
		base *= vec3(0.53, 0.60, 0.67);
		base += vec3(0.12, 0.085, 0.047) * smoothstep(0.57, 0.77, deposit) * smoothstep(10.0, 12.4, local.y);
	}
	ALBEDO = base;
	ROUGHNESS = mix(clamp(roughness + wear + (0.5 - g) * 0.2 + mark * 0.16, 0.05, 1.0), 0.95, cover);
	// Broaden the reflection over unresolved, chased dimples.
	vec3 dx = dFdx(NORMAL);
	vec3 dy = dFdy(NORMAL);
	float variance = min(0.095, 0.24 * (dot(dx, dx) + dot(dy, dy)));
	ROUGHNESS = sqrt(min(1.0, ROUGHNESS * ROUGHNESS + variance * metallic));
	METALLIC = metallic * (1.0 - cover);
	SPECULAR = 0.35;
	BACKLIGHT = base * subsurface;
}
