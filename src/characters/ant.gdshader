shader_type spatial;
// Every handmade material a character wears, in one pass, so a character is one draw call.
// The mesh carries its rest pose: UV + UV2.x position, CUSTOM0.zw octahedral normal. Detail maps are
// projected from there, so they need no unwrapping, have no seams and stick to the skin as it bends.
// CUSTOM0.xy are surface coordinates (cloth, yarn, leaf). UV2.y is kind + wear. COLOR.a is baked occlusion.
// Detail maps: RG normal, B height, A roughness offset.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D skin_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_map : filter_linear_mipmap_anisotropic, repeat_enable;
// Small fleece tufts can have constant UVs. Anisotropic taps at zero gradients produce black patches on llvmpipe.
uniform sampler2D yarn_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool matte_wool = false;
uniform float skin_scale = 2.0;
uniform float skin_rough = 0.50;
uniform float skin_bump = 1.0;
uniform float skin_metal = 0.0;
uniform float skin_cavity = 0.22;
uniform float skin_coat = 0.0;
uniform vec4 skin_dust : source_color = vec4(0.42, 0.33, 0.24, 0.0); // settles in creases and hollows
uniform vec4 skin_through : source_color = vec4(0.0); // cast resin: light carried through the body, and how much
uniform bool juniper = false;
uniform bool lacquer = false;
uniform bool ember = false;
uniform bool scout = false;
uniform bool commander = false;
uniform bool thistle = false;
uniform bool weaver = false;
uniform bool felt = false;
instance uniform float crest = 0.0;
uniform bool gem = false; // resin is a clear stone centred on its rest origin, not burning coal
uniform float resin_glow = 1.0; // coal burns, amber only smoulders
uniform vec4 skin_sheen : source_color = vec4(0.36, 0.38, 0.62, 0.35); // edge colour and strength
// The Commander's own bounce light. The film lights him itself and turns this down.
instance uniform float self_fill = 1.0;
instance uniform vec4 shell_tint : source_color = vec4(1.0);
instance uniform vec4 part_tint : source_color = vec4(1.0);
instance uniform vec4 flash : source_color = vec4(1.0, 0.2, 0.1, 0.0);

varying vec3 rest;
varying vec3 rest_n;
varying vec2 surf;
varying float kind_wear;

// shell, cloth, wood, metal, leaf, gloss, yarn, resin, husk, fuzz
const float ROUGH[10] = float[](0.50, 0.88, 0.78, 0.36, 0.46, 0.25, 0.92, 0.10, 0.52, 0.95);
const float BUMP[10] = float[](1.0, 1.0, 1.2, 0.35, 0.25, 0.25, 1.0, 0.15, 0.45, 0.0);
const float RIMS[10] = float[](0.35, 0.40, 0.12, 0.10, 0.15, 0.30, 0.55, 0.0, 0.15, 0.6);
const float SPEC[10] = float[](0.50, 0.20, 0.28, 0.60, 0.45, 0.60, 0.16, 0.90, 0.50, 0.1);
const float SCALE[10] = float[](2.0, 7.0, 2.6, 4.0, 3.0, 3.0, 1.0, 2.0, 3.0, 1.0);
const float CAVITY[10] = float[](0.22, 0.55, 0.80, 0.30, 0.12, 0.15, 0.75, 0.0, 0.25, 0.0);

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

vec2 view_dir_flat(vec3 v) {
	return v.xy / max(v.z, 0.3);
}

// Explicit isotropic mip choice for the fine carved joints and rolled cords.
// Some software drivers return non-finite anisotropic samples at collapsed UVs.
float detail_lod(vec2 uv, ivec2 size) {
	vec2 footprint = fwidth(uv) * vec2(size);
	return log2(max(1.0, length(footprint)));
}

// A short torn fibre per cell, in the shell's rest coordinates. Vary the
// orientation and centre so the cheek never reads as continuous wood grain.
float pulp_fibre(vec2 uv) {
	vec2 cell = floor(uv);
	vec3 h = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	vec3 seed = fract((h.xxy + h.yzz) * h.zyx);
	float angle = seed.x * 3.141593;
	vec2 axis = vec2(cos(angle), sin(angle));
	vec2 p = fract(uv) - 0.5 - (seed.yz - 0.5) * 0.38;
	float along = dot(p, axis);
	float across = dot(p, vec2(-axis.y, axis.x)) + 0.035 * sin(along * 12.0);
	float dist = length(vec2(max(abs(along) - 0.21, 0.0), across));
	return (1.0 - smoothstep(0.017, 0.105, dist)) * (seed.y - 0.38);
}

vec4 pick(int kind, vec2 uv) {
	if (juniper || lacquer || ember || weaver || thistle || commander || (scout && kind != 0)) {
		if (kind == 2) {
			return textureLod(bark_map, uv, detail_lod(uv, textureSize(bark_map, 0)));
		}
		return textureLod(skin_map, uv, detail_lod(uv, textureSize(skin_map, 0)));
	}
	// A felted surface has tangled fibres, unlike the plied cord on a scarf.
	// Cross the plies at different densities in the bind pose to break up the twist.
	if (felt && kind == 0) {
		mat2 turn = mat2(vec2(0.6, 0.8), vec2(-0.8, 0.6));
		vec4 a = texture(yarn_map, uv);
		vec4 b = texture(yarn_map, turn * uv * 1.57 + vec2(0.32, 0.77));
		b.xy = transpose(turn) * (b.xy - 0.5) + 0.5;
		return mix(a, b, 0.5);
	}
	return kind == 2 ? texture(bark_map, uv) : texture(skin_map, uv);
}

void fragment() {
	int kind = clamp(int(kind_wear), 0, 9);
	bool wool = matte_wool && (kind == 6 || kind == 9);
	float wear = clamp((fract(kind_wear) - 0.05) / 0.9, 0.0, 1.0);
	float s = kind == 0 ? skin_scale : SCALE[kind];
	vec4 d = vec4(0.5);
	vec3 bend = vec3(0.0);
	float near = 1.0;
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec3 ca = cross(py, NORMAL), cb = cross(NORMAL, px);
	if (kind == 1 || kind == 6) {
		vec2 uv = surf * s;
		// Sculpted knots have no sheet UVs. Zero anisotropic gradients can produce NaNs.
		if ((juniper || lacquer || ember || weaver || thistle || commander || scout) && kind == 1) {
			d = all(equal(uv, vec2(0.0))) ? vec4(0.5) : textureLod(weave_map, uv, detail_lod(uv, textureSize(weave_map, 0)));
		} else {
			d = kind == 1 ? texture(weave_map, uv) : texture(yarn_map, uv, wool ? 0.9 : 0.0);
			if (commander) {
				d = textureLod(yarn_map, uv, detail_lod(uv, textureSize(yarn_map, 0)));
			}
		}
		// Cotangent frame from derivatives: no tangents needed.
		vec2 ux = dFdx(uv), uy = dFdy(uv);
		vec3 T = ca * ux.x + cb * uy.x, B = ca * ux.y + cb * uy.y;
		float m = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-14));
		vec2 n = d.xy * 2.0 - 1.0;
		bend = (T * n.x - B * n.y) * m;
		near = clamp(1.5 - length(fwidth(uv)) * 2.0, 0.0, 1.0);
		if (wool) {
			// Let the modelled plies carry the relief past the pixel limit.
			float resolved = 1.0 - smoothstep(0.10, 0.45, length(fwidth(uv)));
			bend *= 0.35 * resolved;
			d.b = mix(0.5, d.b, resolved);
		}
	} else if (kind != 9 && !((juniper || thistle) && kind == 8)) {
		// Triplanar in the rest pose; the slope is carried into view space by the surface's own motion.
		vec3 n = normalize(rest_n);
		vec3 w = pow(abs(n), vec3(5.0));
		w /= w.x + w.y + w.z;
		vec4 tx = pick(kind, rest.zy * s), ty = pick(kind, rest.xz * s), tz = pick(kind, rest.xy * s);
		d = tx * w.x + ty * w.y + tz * w.z;
		vec2 nx = tx.xy * 2.0 - 1.0, ny = ty.xy * 2.0 - 1.0, nz = tz.xy * 2.0 - 1.0;
		vec3 g = vec3(0.0, -nx.y, nx.x) * w.x + vec3(ny.x, 0.0, -ny.y) * w.y + vec3(nz.x, -nz.y, 0.0) * w.z;
		vec3 dpx = dFdx(rest), dpy = dFdy(rest);
		float det = dot(px, ca);
		bend = (ca * dot(g, dpx) + cb * dot(g, dpy)) * (sign(det) / max(abs(det), 1e-12));
		bend = clamp(bend, vec3(-1.5), vec3(1.5));
		near = clamp(1.6 - length(fwidth(rest)) * s * 60.0, 0.0, 1.0);
	}
	NORMAL = normalize(NORMAL + bend * (kind == 0 ? skin_bump : BUMP[kind]) * near);

	float ao = COLOR.a;
	float vein = 0.0;
	if (kind == 4) {
		// Leaf veins drawn from (across, along): midrib, side ribs that curve to the tip, fine net between.
		float across = abs(surf.x), along = surf.y;
		float pitch = (along - across * 0.16 - across * across * 0.05) * 8.0;
		float side = abs(fract(pitch) - 0.5);
		float w = 0.045 * (1.15 - across) + fwidth(pitch) * 0.6;
		float rib = smoothstep(w, w * 0.35, side) * smoothstep(1.02, 0.8, across);
		float mid_w = 0.055 * (1.12 - along) + fwidth(across) * 0.6;
		float mid = smoothstep(mid_w, mid_w * 0.4, across);
		vec2 cell = vec2(across * 11.0 + along * 3.0, pitch * 5.0 + across * 6.0);
		vec2 q = abs(fract(cell + 0.12 * sin(cell.yx * 2.3)) - 0.5);
		float net = smoothstep(0.42, 0.5, max(q.x, q.y)) * clamp(1.2 - length(fwidth(cell)) * 1.6, 0.0, 1.0);
		vein = clamp(max(mid, rib * 0.85) + net * 0.28, 0.0, 1.0);
		NORMAL = normalize(NORMAL + (ca * dFdx(vein) + cb * dFdy(vein)) * inversesqrt(max(dot(ca, ca), 1e-14)) * 0.5 * float(FRONT_FACING ? 1 : -1));
	}
	float cavity = kind == 0 ? skin_cavity : CAVITY[kind];
	vec3 col = COLOR.rgb * mix(1.0, 0.45 + d.b * 1.05, cavity * mix(0.4, 1.0, near));
	if (kind == 1) {
		col = mix(col, col * 1.25 + 0.03, wear * d.b);
	}
	// Occlusion deepens and warms rather than greys.
	col = mix(col * vec3(0.50, 0.38, 0.40), col, smoothstep(0.1, 1.0, ao));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 3.0);
	ROUGHNESS = clamp((kind == 0 ? skin_rough : ROUGH[kind]) + (d.a - 0.5) * 1.1 + wear * 0.1, 0.06, 1.0);
	METALLIC = kind == 3 ? 0.85 : (kind == 0 ? skin_metal : 0.0);
	SPECULAR = SPEC[kind] * mix(0.35, 1.0, ao);
	RIM = RIMS[kind] * ao;
	RIM_TINT = 0.6;
	EMISSION = flash.rgb * flash.a * 0.6;
	if (crest > 0.5) {
		// The crest shares the husk channel with straps. Let light through its
		// fine amber tips, while keeping the buried roots matte and dark.
		float tip = smoothstep(0.025, 0.24, COLOR.r);
		ROUGHNESS = mix(0.66, 0.39, tip);
		SPECULAR = mix(0.17, 0.42, tip);
		RIM = mix(0.1, 0.55, tip) * ao;
		BACKLIGHT = COLOR.rgb * vec3(1.30, 1.04, 0.65) * tip;
	} else if (kind == 0) {
		float settle = smoothstep(0.75, 0.25, ao) * 0.8 + smoothstep(0.42, 0.12, d.b) * near * 0.7;
		col = mix(col, skin_dust.rgb, clamp(settle, 0.0, 1.0) * skin_dust.a);
		// Satin edge: separates a dark body from dark ground even with no direct light.
		col = mix(col, skin_sheen.rgb, pow(1.0 - facing, 2.2) * skin_sheen.a * smoothstep(0.2, 0.9, ao));
		if (felt) {
			// Diffuse grazing light in the short pile, especially on the cheeks.
			col += vec3(0.13, 0.052, 0.018) * edge * ao;
			SPECULAR = 0.12 * ao;
			RIM = 0.52 * ao;
			ROUGHNESS = max(ROUGHNESS, 0.82);
		}
		if (skin_through.a > 0.0) {
			// Thin parts and edges pass light; the core stays deeper. Fibres hang inside at another depth.
			float thin = pow(1.0 - facing, 1.4);
			float fibre = texture(skin_map, rest.xy * 3.0 + rest.z * 1.7 + view_dir_flat(VIEW) * 0.05).b;
			col = mix(col * vec3(0.80, 0.66, 0.50), col * vec3(1.25, 1.10, 0.80), thin) * mix(0.78, 1.18, fibre);
			BACKLIGHT = skin_through.rgb * 0.45;
			EMISSION += skin_through.rgb * (0.05 + 0.22 * thin) * skin_through.a * ao;
		}
		CLEARCOAT = skin_coat;
		CLEARCOAT_ROUGHNESS = 0.25;
	} else if (kind == 4) {
		col = mix(col, col * vec3(2.1, 1.7, 1.5) + vec3(0.03, 0.035, 0.0), vein * 0.75);
		BACKLIGHT = COLOR.rgb * vec3(1.5, 1.35, 0.7) * mix(1.0, 0.55, vein);
	} else if (wool) {
		// Keep the warm troughs in vertex AO without lighting each fibre like a rim.
		ROUGHNESS = 0.97;
		SPECULAR = 0.035;
		RIM = 0.018 * ao;
		BACKLIGHT = COLOR.rgb * ao * 0.028;
	} else if (kind == 1 || kind == 6 || kind == 9) {
		BACKLIGHT = COLOR.rgb * (kind == 9 ? 0.8 : 0.25);
		if (felt && kind == 9) {
			// Soft yellow-green scatter on the edges of the living hood.
			col += COLOR.rgb * vec3(0.65, 0.42, 0.16) * edge * ao;
			BACKLIGHT *= vec3(1.28, 1.14, 0.7);
		}
	} else if (kind == 7) {
		// Resin: light gathers at the far side and the edges glow.
		float depth = pow(facing, 1.5);
		float cloud = texture(skin_map, rest.xy * 5.0 + rest.z * 3.0).b;
		// What hangs inside is seen through the surface, so it slides as the view turns.
		float dr = dot(px, ca);
		vec3 slide = (dFdx(rest) * dot(ca, VIEW) + dFdy(rest) * dot(cb, VIEW)) / (sign(dr) * max(abs(dr), 1e-9));
		vec3 inside = rest - normalize(rest_n) * 0.030 + slide * 0.030;
		float fleck = texture(skin_map, inside.xy * 3.1 + inside.z * 1.7).b;
		float specks = smoothstep(0.30, 0.16, fleck);
		col = mix(COLOR.rgb * 0.55, COLOR.rgb * vec3(0.22, 0.12, 0.05), depth * (0.65 + 0.35 * cloud));
		col *= 1.0 - 0.75 * specks;
		// Sky mirrored over orange turns it pink, so keep only the tight sun glint.
		SPECULAR = 0.22;
		CLEARCOAT = 0.25;
		CLEARCOAT_ROUGHNESS = 0.04;
		// Light pools at the edges and the foot of the stone and leaves a deep honey heart.
		vec3 honey = mix(COLOR.rgb * vec3(1.0, 1.15, 0.6), COLOR.rgb * vec3(0.75, 0.42, 0.2), depth);
		EMISSION += honey * mix(0.70, 0.22, depth) * (0.6 + 0.8 * cloud) * (1.0 - 0.8 * specks) * resin_glow;
		BACKLIGHT = COLOR.rgb * 0.45;
		if (gem) {
			// Follow the refracted ray through the stone: thin edges glow, the thick heart is dark honey.
			vec3 n = normalize(rest_n);
			vec3 along = slide - n * dot(slide, n);
			vec3 ray = normalize(-along * 0.66 - n * sqrt(max(1.0 - dot(along, along) * 0.43, 0.05)));
			vec3 size = vec3(0.076, 0.112, 0.062);
			vec3 o = rest / size, r = normalize(ray / size);
			float chord = clamp(-dot(o, r), 0.0, 1.0);
			vec3 glow = mix(vec3(1.0, 0.60, 0.10), vec3(0.62, 0.20, 0.012), smoothstep(0.05, 0.60, chord));
			glow = mix(glow, vec3(0.16, 0.035, 0.004), smoothstep(0.55, 0.98, chord));
			// Lit from the far side: the light pools low in the stone.
			glow *= mix(1.25, 0.75, smoothstep(-0.08, 0.08, rest.y));
			// One seed caught inside, and a bubble beside it.
			// Lies aslant and off centre: upright and central it reads as the pupil of an eye.
			mat3 tilt = mat3(vec3(0.50, 0.866, 0.0), vec3(-0.866, 0.50, 0.0), vec3(0.0, 0.0, 1.0));
			vec3 so = tilt * (rest - vec3(0.020, -0.030, 0.006)), sr = tilt * ray;
			so.x *= 0.38;
			sr = normalize(vec3(sr.x * 0.38, sr.yz));
			float seed = length(so - sr * dot(so, sr));
			glow = mix(glow, vec3(0.030, 0.010, 0.004), smoothstep(0.0098, 0.0080, seed));
			vec3 bo = rest - vec3(-0.026, 0.030, 0.006);
			float bubble = length(bo - ray * dot(bo, ray));
			if (bubble < 0.0105) {
				// A pocket of air: dark where it turns away, lit low on the far side, one glint above.
				vec3 face = (bo - ray * dot(bo, ray)) / 0.0105;
				float round_ = sqrt(max(1.0 - dot(face, face), 0.0));
				float lit = clamp(0.5 - face.y * 0.6 + face.x * 0.25, 0.0, 1.0);
				vec3 air = glow * mix(0.35, 1.5, lit * round_) + vec3(0.55, 0.30, 0.08) * pow(1.0 - round_, 3.0) * lit;
				air += vec3(1.0, 0.85, 0.6) * smoothstep(0.30, 0.12, length(face.xy - vec2(-0.35, 0.40)));
				glow = mix(glow, air, smoothstep(0.0105, 0.0092, bubble));
			}
			col = glow * 0.35;
			EMISSION = flash.rgb * flash.a * 0.6 + glow * 0.62;
			BACKLIGHT = vec3(0.30, 0.13, 0.01);
			ROUGHNESS = 0.05;
			SPECULAR = 0.35;
		}
	}
	if (juniper) {
		// Satin wood and scuffed fittings, including the back of the belt.
		ROUGHNESS = max(ROUGHNESS, kind == 3 ? 0.48 : 0.52);
		SPECULAR *= 0.65;
		if (kind == 8) {
			// Filter fine longitudinal fibres as the camera pulls back.
			float strand = 6.28318 * (surf.x * 158.0 + sin(surf.x * 76.0 + surf.y * 2.0));
			float fibre = sin(strand) * (1.0 - smoothstep(0.7, 3.0, fwidth(strand)));
			col *= (0.74 + 0.16 * fibre);
			RIM = 0.025;
			ROUGHNESS = 0.81;
			EMISSION += COLOR.rgb * vec3(0.46, 0.58, 0.65) * (1.0 + 0.12 * fibre);
		} else if (kind == 5 && COLOR.b > COLOR.r) {
			// The cool glass bevel and its narrow sky reflection.
			ROUGHNESS = 0.21;
			EMISSION += COLOR.rgb * smoothstep(0.32, 0.72, COLOR.g) * 0.65;
		}
		if (kind == 0) {
			// A cool sky bounce keeps the shaded side of the carved joints legible.
			col *= vec3(0.77, 0.91, 1.0);
			EMISSION += col * vec3(0.41, 0.50, 0.61) * ao;
			SPECULAR *= 0.42;
			ROUGHNESS = max(ROUGHNESS, 0.62 + d.b * 0.14);
		}
	}
	if (scout) {
		// Broad, soft reflections on russet felt and dry bark. Only dew
		// and the little lichen caps get a concentrated highlight.
		float sky = smoothstep(-0.65, 0.85, dot(NORMAL, vec3(-0.44, 0.74, 0.49)));
		if (kind != 5) {
			ROUGHNESS = max(ROUGHNESS, kind == 0 ? 0.58 : 0.72);
			SPECULAR *= 0.36;
			RIM *= 0.22;
		}
		if (kind == 9) {
			vec2 tuft_uv = rest.xy * 13.0 + rest.z * vec2(8.0, 6.0);
			float pile = pick(0, tuft_uv).b;
			float fold = 1.0 - 0.42 * smoothstep(0.98, 1.09, rest.y) * (1.0 - smoothstep(1.09, 1.18, rest.y));
			col *= fold * (0.65 + 0.86 * pile + 0.48 * pulp_fibre(tuft_uv * 4.0));
			BACKLIGHT = COLOR.rgb * vec3(0.65, 0.86, 0.29);
			EMISSION += vec3(0.045, 0.081, 0.085) * edge * sky * ao;
			EMISSION += COLOR.rgb * vec3(0.79, 0.99, 0.61) * (0.44 + sky) * fold * ao;
		} else if (kind == 0) {
			vec2 fibre_uv = (rest.xy + rest.z * vec2(0.46, 0.84)) * 84.0;
			float nap = pulp_fibre(fibre_uv) + pulp_fibre(fibre_uv.yx * 1.36);
			col *= vec3(0.68, 0.84, 0.96) * (0.84 + nap * clamp(1.0 - length(fwidth(fibre_uv)), 0.0, 0.72));
			EMISSION += (col * (0.32 + sky * 0.56) + mix(vec3(0.024, 0.029, 0.047), vec3(0.115, 0.080, 0.063), sky)) * ao;
		} else {
			if (kind == 8 && rest.z > 0.30) {
				vec2 grain_uv = rest.xy * vec2(6.4, 1.8) + rest.z * 3.0;
				float scuff = pulp_fibre(grain_uv * 9.0);
				col *= 0.30 + 0.49 * pick(2, grain_uv).b + 0.39 * scuff;
				SPECULAR = 0.08;
				ROUGHNESS = 0.84;
			}
			EMISSION += col * (0.42 + 0.47 * sky) * ao;
		}
	}
	if (commander) {
		// Very narrow cord triangles can have degenerate texture gradients.
		if (any(isnan(NORMAL)) || any(isinf(NORMAL))) {
			NORMAL = VIEW;
		}
		if (any(isnan(col)) || any(isinf(col))) {
			col = COLOR.rgb;
		}
		// Cool skylight on the clay, warm reflected soil under the chin.
		float sky = smoothstep(-0.72, 0.88, dot(NORMAL, vec3(-0.45, 0.73, 0.44)));
		CLEARCOAT = 0.0;
		SPECULAR *= 0.36;
		ROUGHNESS = kind == 0 ? 0.59 : 0.72;
		BACKLIGHT = vec3(0.0);
		RIM = 0.0;
		col = clamp(col, vec3(0.0), vec3(0.93));
		if (kind == 0) {
			// Mottled, thumb-worked clay with lighter rubbed edges.
			vec2 clay_uv = (rest.xy + rest.z * vec2(0.63, 0.41)) * 4.5;
			float tooth = pick(0, clay_uv).b - 0.5;
			float clay = clamp(1.0 + 0.29 * tooth + 0.24 * pulp_fibre(clay_uv * 6.0), 0.66, 1.28);
			col *= vec3(0.50, 0.53, 0.56) * clay;
			vec3 fill = mix(vec3(0.012, 0.013, 0.016), vec3(0.025, 0.026, 0.033), sky);
			float warm_key = smoothstep(0.1, 0.95, dot(NORMAL, vec3(-0.69, 0.27, 0.66)));
			float grazing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
			fill += vec3(0.122, 0.083, 0.055) * warm_key * smoothstep(0.48, 0.95, rest.y);
			fill += vec3(0.138, 0.087, 0.058) * grazing * grazing * sky;
			EMISSION += (fill * clay + col * (0.26 + 0.40 * sky) + vec3(0.041, 0.032, 0.066) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0)) * ao;
		} else if (kind == 6 || kind == 9) {
			// The intact scarf catches diffuse light between the plies.
			col *= vec3(0.74, 0.98, 0.82);
			EMISSION += COLOR.rgb * vec3(0.55, 0.76, 0.46) * ao * (0.57 + 0.48 * sky);
			SPECULAR = 0.045;
			ROUGHNESS = 0.86;
			RIM = 0.0;
			BACKLIGHT = vec3(0.0);
		} else {
			if (kind == 8 && crest < 0.5) {
				vec2 grain_uv = rest.xy * vec2(2.5, 0.88) + rest.z * 1.6;
				vec4 grain = pick(2, grain_uv);
				float pores = clamp(grain.b - 0.5, -0.4, 0.4);
				col *= 0.55 + pores * 0.85 + 0.39 * pulp_fibre(grain_uv * 19.0);
			}
			EMISSION += col * vec3(0.63, 0.53, 0.43) * (0.55 + sky) * ao;
		}
		EMISSION = clamp(EMISSION, vec3(0.0), vec3(0.94)) * self_fill;
	}
	if (thistle) {
		// Matte dried petals and down. Fine strands have no stable texture
		// gradients at distance, so rely on their painted root-to-tip colour.
		if (any(isnan(NORMAL)) || any(isinf(NORMAL))) {
			NORMAL = VIEW;
		}
		if (any(isnan(col)) || any(isinf(col))) {
			col = COLOR.rgb;
		}
		CLEARCOAT = 0.0;
		ROUGHNESS = kind == 0 ? 0.61 : 0.80;
		SPECULAR = kind == 0 ? 0.22 : 0.08;
		RIM = 0.035;
		float sky = smoothstep(-0.72, 0.88, dot(NORMAL, vec3(-0.45, 0.80, 0.39)));
		BACKLIGHT = kind == 4 ? COLOR.rgb * 0.24 : vec3(0.0);
		col = clamp(col, vec3(0.0), vec3(0.94));
		EMISSION = flash.rgb * flash.a + col * vec3(0.69, 0.63, 0.60) * (0.26 + sky) * ao;
		if (kind == 0) {
			// Crossed pulp fibres follow the shell through the skinning pass.
			vec2 pulp_uv = rest.xy + vec2(0.42, -0.31) * rest.z;
			float detail = 1.0 - smoothstep(0.003, 0.012, length(fwidth(pulp_uv)));
			vec2 warp = sin(pulp_uv.yx * 57.0 + sin(pulp_uv * 89.0));
			vec2 pulp = pulp_uv + warp * 0.004;
			vec4 grain = pick(0, mat2(vec2(0.34, 2.9), vec2(-1.2, 0.8)) * pulp);
			vec2 loose = mat2(vec2(1.34, 1.75), vec2(-1.75, 1.34)) * pulp;
			vec4 down = textureLod(yarn_map, loose, detail_lod(loose, textureSize(yarn_map, 0)));
			float fibre = smoothstep(0.49, 0.78, down.b);
			float fleck = detail * fibre * smoothstep(0.0, 0.85, warp.x);
			float gold = smoothstep(0.19, 0.40, COLOR.g - COLOR.b) * smoothstep(0.34, 0.64, COLOR.r);
			float lint = pulp_fibre(pulp_uv * 41.0) + 0.68 * pulp_fibre(pulp_uv * 66.0 + vec2(3.7, 1.2));
			col *= 1.0 + detail * lint * 0.78;
			EMISSION += col * max(lint, 0.0) * detail * 0.72;
			float tooth = clamp(grain.b - 0.53, -0.35, 0.35);
			col *= 1.0 + detail * tooth * 1.12 + fleck * 0.35;
			gold *= 1.0 - fleck * 0.48;
			col *= mix(vec3(0.64, 0.59, 0.53), vec3(1.12, 1.0, 0.88), sky);
			EMISSION += (vec3(0.15, 0.10, 0.055) * sky * sky + vec3(0.40, 0.29, 0.17) * edge
					+ vec3(0.66, 0.34, 0.07) * gold) * ao;
			ROUGHNESS -= 0.24 * gold;
		} else if (kind == 4) {
			BACKLIGHT *= 0.42;
			col *= mix(0.56, 0.93, sky);
		}
	}
	if (weaver) {
		// The amber core scatters warm light through thin edges. Filaments
		// sit just below the shell and shift with the viewing angle.
		float side_light = smoothstep(-0.85, 0.85, dot(NORMAL, vec3(-0.62, 0.7, 0.32)));
		if (kind == 0) {
			vec2 at = rest.xy + 0.007 * view_dir_flat(VIEW) + rest.z * 0.36;
			float strand = sin(at.x * 171.0 + 3.2 * sin(at.y * 24.0) + at.y * 82.0);
			float inclusion = smoothstep(0.968, 1.0, strand) * (1.0 - smoothstep(0.001, 0.007, length(fwidth(at))));
			float thin = pow(1.0 - facing, 1.7);
			vec3 honey = mix(vec3(0.60, 0.168, 0.011), vec3(1.0, 0.53, 0.085), side_light);
			float body = smoothstep(0.018, 0.29, COLOR.r);
			float depth = smoothstep(0.05, 0.75, COLOR.g);
			float limb = smoothstep(0.04, 0.20, wear);
			float path_length = 2.6 * wear * facing;
			vec3 transmission = exp(-vec3(0.48, 1.02, 1.84) * path_length);
			honey *= mix(vec3(0.86, 0.59, 0.32), vec3(1.14, 1.25, 1.22), depth);
			// More light escapes at grazing angles. Keep the centre dark
			// enough that the narrow arms still describe a round shell.
			float taper = 1.0 - smoothstep(0.40, 0.92, facing);
			honey *= mix(0.78, 1.17, taper) * mix(vec3(1.0), transmission, 0.73 * limb);
			col *= mix(vec3(1.0), transmission, 0.54 * limb);
			col *= mix(vec3(0.68, 0.47, 0.36), vec3(1.0), taper);
			col = mix(col, honey * (0.52 + 0.5 * COLOR.g), 0.32 * body);
			col += vec3(0.20, 0.115, 0.032) * inclusion * body;
			EMISSION += honey * body * ao * (0.105 + 0.18 * side_light + thin * 0.44 * side_light);
			// Project a suspended seed below the rear crown. The deeper soft
			// shadow travels farther than the seed when the camera moves.
			vec2 shift = clamp(view_dir_flat(VIEW) - NORMAL.xy, vec2(-0.8), vec2(0.8));
			vec2 rear = rest.xy - vec2(0.0, 1.477);
			float mask = smoothstep(0.07, 0.12, rest.z);
			vec2 pip_at = rear + shift * 0.014;
			pip_at.x -= pip_at.y * 0.25;
			float seed = 1.0 - smoothstep(0.68, 1.05, length(pip_at / vec2(0.010, 0.021)));
			float shadow = 1.0 - smoothstep(0.1, 1.0, length((rear + shift * 0.026) / vec2(0.022, 0.034)));
			float absorb = mask * (0.35 * seed + 0.24 * shadow);
			col = mix(col, vec3(0.12, 0.041, 0.008), absorb);
			EMISSION *= 1.0 - absorb;
			EMISSION += vec3(0.135, 0.068, 0.013) * seed * mask * side_light;
			BACKLIGHT = honey * 0.26 * (1.0 - absorb);
			CLEARCOAT_ROUGHNESS = 0.34;
			ROUGHNESS = clamp(ROUGHNESS + 0.16 * wear, 0.30, 0.57);
			RIM *= 0.32;
		} else if (kind == 1) {
			// Pearl sheen across the warp, cooler than the resin.
			vec3 pearl = mix(vec3(0.42, 0.63, 0.75), vec3(1.0, 0.78, 0.66), side_light);
			float weft = sin(surf.x * 620.0) * sin(surf.y * 515.0);
			col *= vec3(0.78, 0.91, 1.06) * (0.88 + 0.12 * weft * (1.0 - smoothstep(0.002, 0.006, length(fwidth(surf)))));
			EMISSION += col * pearl * ao * (0.54 + 0.48 * edge);
			vec3 warp = ca * dFdx(surf.x) + cb * dFdy(surf.x);
			warp *= inversesqrt(max(dot(warp, warp), 1e-12));
			vec3 half_dir = normalize(VIEW + vec3(-0.62, 0.68, 0.20));
			float sheen = 1.0 - abs(dot(warp, half_dir));
			float fibre_light = pow(max(0.0, sheen), 4.0) * smoothstep(0.12, 0.95, facing);
			EMISSION += vec3(0.32, 0.39, 0.52) * fibre_light * ao * COLOR.r;
			ROUGHNESS = 0.47;
			SPECULAR = 0.17;
			RIM *= 0.26;
			BACKLIGHT *= 0.13;
		} else if (kind == 4) {
			EMISSION += COLOR.rgb * vec3(0.34, 0.78, 0.69) * (0.62 + 0.68 * vein) * ao;
			BACKLIGHT *= 0.38;
		}
	}
	if (ember) {
		// Oxidised copper and soot scatter highlights across the beaten plates.
		CLEARCOAT = 0.0;
		CLEARCOAT_ROUGHNESS = 0.68;
		ROUGHNESS = max(ROUGHNESS, kind == 0 ? 0.49 : 0.56);
		SPECULAR *= 0.29;
		// Keep glancing reflections on the limbs below the bloom threshold.
		RIM *= 0.18;
		if (kind == 0) {
			col *= vec3(0.85, 0.93, 0.98);
		}
		if (kind == 7) {
			CLEARCOAT = 0.0;
			col *= 0.23;
			BACKLIGHT = vec3(0.0);
			EMISSION = COLOR.rgb * vec3(1.18, 1.86, 1.15) + flash.rgb * flash.a;
		} else {
			// Ember reserves shell wear for the hand-beaten cuirass.
			bool copper = kind == 0 && wear > 0.5;
			bool metal = copper || kind == 3;
			if (metal) {
				// Sculpted dents carry the highlight. Keep the grain in the roughness.
				ROUGHNESS = (copper ? 0.39 : 0.58) + 0.12 * (d.b - 0.5);
				METALLIC = copper ? 0.78 : 0.48;
				col *= vec3(0.78, 0.71, 0.62);
				if (copper || wear > 0.7) {
					// The raised lip wears bright beside the soot-filled groove.
					float lip = copper ? 0.013 : 0.008;
					float cut = surf.x - lip;
					float aa = clamp(fwidth(cut), 0.0008, 0.003);
					float scuff = textureLod(skin_map, surf.yx * 14.0, detail_lod(surf.yx * 14.0, textureSize(skin_map, 0))).b;
					float rim = 1.0 - smoothstep(0.001, 0.003 + aa, abs(cut + (scuff - 0.5) * 0.006));
					float groove = 1.0 - smoothstep(0.001, 0.006 + aa, abs(cut - 0.005));
					// Rubbed grooves follow the curved edge, with soot held in low spots.
					vec2 grain_uv = surf.yx * vec2(3.2, 26.0);
					float grain = textureLod(bark_map, grain_uv, detail_lod(grain_uv, textureSize(bark_map, 0))).b;
					float nick = smoothstep(0.34, 0.65, scuff + 0.26 * (grain - 0.5));
					col *= 0.45 + grain * 0.87;
					ROUGHNESS += 0.21 * (0.5 - grain);
					col *= 1.0 - groove * 0.42;
					col = mix(col, copper ? vec3(0.64, 0.235, 0.063) : vec3(0.38, 0.22, 0.09), rim * (0.08 + 0.32 * nick));
					ROUGHNESS -= rim * 0.13;
					EMISSION += col * 0.16 * rim;
				}
			} else if (kind == 0) {
				METALLIC = 0.06;
				ROUGHNESS = 0.64;
				if (wear > 0.08 && wear < 0.46) {
					float limb = (wear - 0.12) / 0.30 + 0.085 * (d.b - 0.5);
					float gap = min(abs(limb - 0.27), abs(limb - 0.83));
					float width = max(fwidth(limb), 0.003);
					float heat = (1.0 - smoothstep(0.0, 0.016 + width, gap)) * min(1.0, 0.022 / width);
					col *= 0.68 + 0.32 * smoothstep(0.012, 0.038, gap);
					EMISSION += vec3(0.61, 0.12, 0.006) * heat * ao * smoothstep(0.31, 0.66, d.b);
				} else {
					EMISSION += vec3(0.19, 0.123, 0.105) * facing * smoothstep(-0.65, 0.9, dot(NORMAL, vec3(-0.62, 0.60, 0.50))) * ao;
				}
			} else if (kind == 1 || kind == 6) {
				BACKLIGHT *= 0.03;
				RIM *= 0.22;
				col *= 0.44 + 0.74 * d.b;
				if (kind == 1) {
					vec2 thread = surf * vec2(490.0, 440.0);
					float fade = 1.0 - smoothstep(1.2, 3.5, length(fwidth(thread)));
					col *= 1.0 + 0.36 * cos(thread.x) * sin(thread.y) * fade;
				}
				if (kind == 6) {
					float ply = dot(surf, vec2(330.0, 146.0));
					col *= 1.0 + 0.24 * sin(ply) * (1.0 - smoothstep(1.0, 3.0, fwidth(ply)));
				}
			}
			// Only the charred match carries a heat mask in the husk channel.
			if (kind == 8) {
				EMISSION += mix(vec3(0.40, 0.038, 0.003), vec3(1.52, 0.39, 0.025), wear) * wear;
			}
			// Broad sky and ground reflections keep the shaded plates and jaw readable.
			vec3 world_n = mat3(INV_VIEW_MATRIX) * NORMAL;
			vec3 bounce = mix(vec3(0.49, 0.35, 0.32), vec3(0.95, 1.18, 1.42), world_n.y * 0.5 + 0.5);
			float wrap = smoothstep(-0.7, 0.95, dot(world_n, normalize(vec3(-0.6, 0.65, -0.35))));
			EMISSION += (col * bounce * (0.72 + wrap) + vec3(0.023, 0.015, 0.013)) * ao;
			if (metal) {
				vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
				float sky = smoothstep(0.10, 0.42, ray.y) * (1.0 - smoothstep(0.46, 0.78, ray.y));
				float strip = smoothstep(0.76, 0.98, dot(ray, normalize(vec3(-0.6, 0.5, -0.6))));
				vec3 tint = copper ? vec3(1.0, 0.56, 0.28) : vec3(0.18, 0.15, 0.13);
				EMISSION += tint * (sky * 0.12 + strip * 0.24) * ao;
			}
		}
		col = clamp(col, vec3(0.0), vec3(1.0));
		EMISSION = clamp(EMISSION, vec3(0.0), vec3(1.8));
		BACKLIGHT = clamp(BACKLIGHT, vec3(0.0), vec3(0.4));
		// Discard invalid samples from degenerate texture gradients on thin edges.
		if (any(isnan(NORMAL)) || any(isinf(NORMAL))) {
			NORMAL = VIEW;
		}
		if (any(isnan(col)) || any(isinf(col))) {
			col = COLOR.rgb;
			ROUGHNESS = 0.72;
		}
		if (any(isnan(EMISSION)) || any(isinf(EMISSION))) {
			EMISSION = vec3(0.0);
		}
	}
	if (lacquer) {
		// Broad reflections on the oiled shell and pitted steel of the nail.
		ROUGHNESS = max(ROUGHNESS, kind == 0 ? 0.52 : 0.61);
		SPECULAR *= 0.29;
		// Keep glancing reflections on the limbs below the bloom threshold.
		RIM *= 0.18;
		if (kind == 0) {
			col *= vec3(0.85, 0.93, 0.98);
		}
		if (kind == 0) {
			CLEARCOAT_ROUGHNESS = 0.66;
			EMISSION += COLOR.rgb * vec3(0.65, 0.73, 0.83) * mix(0.5, 1.0, ao);
		} else if (kind == 8 || kind == 2) {
			EMISSION += COLOR.rgb * vec3(0.52, 0.48, 0.44) * mix(0.4, 1.0, ao);
		} else if (kind == 3) {
			METALLIC = 0.48;
		}
	}
	col *= part_tint.rgb * (kind == 0 ? shell_tint.rgb : vec3(1.0));
	ALBEDO = mix(col, flash.rgb, flash.a);
	AO = ao;
	AO_LIGHT_AFFECT = 0.45;
}
