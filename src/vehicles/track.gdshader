shader_type spatial;
// The course underfoot. Vertex colour: r mud, g sand, b wheel rut, a verge.
// UV2: patio stone, bark planks. CUSTOM0: gravel, leaf litter, clover, roots.
// UV is (lane, distance) in tiles of 2.5 cm.
render_mode diffuse_burley;
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

varying vec4 more;

void vertex() {
	more = CUSTOM0;
	// Keep relief shallow and fade it out before the kerbs and hard surfaces.
	float earth_mask = (1.0 - max(UV2.x, UV2.y)) * (1.0 - smoothstep(3.0, 4.0, abs(UV.x)));
	float hummock = textureLod(noise, UV * 0.17, 0.0).g - 0.5;
	VERTEX.y += earth_mask * (0.13 * hummock - 0.038 * COLOR.b);
}

void fragment() {
	vec2 big = texture(noise, UV * vec2(0.23, 0.25)).rg;
	float fine = texture(noise, UV * 1.7).r;
	float mud = smoothstep(0.35, 0.65, COLOR.r + (big.r - 0.5) * 0.5 + (fine - 0.5) * 0.25);
	float dust = smoothstep(0.30, 0.75, COLOR.g + (big.g - 0.5) * 0.5 + (fine - 0.5) * 0.35);
	float rut = smoothstep(0.25, 0.8, COLOR.b + (fine - 0.5) * 0.4);
	float verge = smoothstep(0.35, 0.65, COLOR.a + (fine - 0.5) * 0.5 + (big.r - 0.5) * 0.3);
	vec3 trodden = mix(texture(dirt, UV).rgb, texture(dirt, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * UV * 0.43).rgb, 0.3);
	vec3 loose = texture(earth, UV * 1.35).rgb * 1.25;
	vec3 c = mix(trodden, loose, clamp(verge * 0.8 + (1.0 - rut) * 0.25 * big.g, 0.0, 1.0));
	c *= mix(vec3(1.0), vec3(1.16, 1.05, 0.92), rut * 0.7);
	c = mix(c, vec3(0.52, 0.36, 0.22) * (0.86 + fine * 0.28), dust * 0.55);
	c = mix(c, c * vec3(0.30, 0.24, 0.20), mud * 0.9);
	// Gravel: separate small stones, pale and dark, each its own shape and no
	// repeat (a tiled noise here read as woven sacking).
	float grit = texture(noise, UV * 5.3).g;
	float gravel = more.r * (1.0 - verge);
	vec2 at = UV * 6.5 + (texture(noise, UV * 1.13).rg - 0.5) * 1.1;
	vec3 near = vec3(8.0, 0.0, 0.0);   // distance, shade, height within the stone
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 g = floor(at) + vec2(float(i), float(j));
			vec2 h = fract(sin(vec2(dot(g, vec2(127.1, 311.7)), dot(g, vec2(269.5, 183.3)))) * 43758.5453);
			vec2 from = at - g - h;
			float far = length(from) / (0.45 + 0.35 * fract(h.x * 9.7));
			if (far < near.x) {
				near = vec3(far, fract(h.y * 7.3), from.y);
			}
		}
	}
	vec3 stones = mix(vec3(0.24, 0.22, 0.19), vec3(0.55, 0.52, 0.45), near.y) * (1.0 - near.z * 0.9);
	stones = mix(vec3(0.20, 0.13, 0.08), stones, smoothstep(0.82, 0.55, near.x));
	c = mix(c, vec3(0.34, 0.27, 0.19) * (0.85 + fine * 0.3), gravel * 0.6);
	c = mix(c, stones, gravel * 0.66 * smoothstep(0.95, 0.55, near.x));
	// Fallen leaves: broad patches of tan and rust.
	vec2 blotch = texture(noise, UV * 0.55).rg;
	vec3 leaf = mix(vec3(0.42, 0.20, 0.07), vec3(0.66, 0.46, 0.16), smoothstep(0.4, 0.62, blotch.g));
	c = mix(c, leaf * (0.7 + fine * 0.6), more.g * (1.0 - verge) * smoothstep(0.36, 0.52, blotch.r));
	// Clover and short grass pushing up through the earth.
	c = mix(c, mix(vec3(0.10, 0.22, 0.05), vec3(0.30, 0.45, 0.10), fine), more.b * smoothstep(0.34, 0.6, big.r + fine * 0.3) * 0.9);
	// Roots lying across the road.
	float root = smoothstep(0.55, 0.9, 0.5 + 0.5 * sin((UV.y * 2.5 + UV.x * 0.75) * 6.2832 / 7.0));
	c = mix(c, vec3(0.09, 0.05, 0.025) * (0.7 + grit), more.a * root * (1.0 - verge));
	// Patio flagstones with mossy joints, staggered row by row.
	vec2 slab = vec2(UV.x * 0.55, UV.y * 0.4);
	slab.x += 0.5 * mod(floor(slab.y), 2.0);
	vec2 edge = abs(fract(slab) - 0.5);
	float joint = smoothstep(0.455, 0.48, max(edge.x, edge.y));
	float stone = UV2.x * (1.0 - verge);
	vec3 flag = vec3(0.42, 0.40, 0.36) * (0.82 + texture(noise, floor(slab) * 0.137).r * 0.34 + (grit - 0.5) * 0.18);
	c = mix(c, mix(flag, vec3(0.17, 0.20, 0.09), joint), stone);
	// Bark planks laid across.
	float board = UV.y * 1.1;
	float gap = smoothstep(0.43, 0.49, abs(fract(board) - 0.5));
	float plank = UV2.y * (1.0 - verge);
	vec3 wood = vec3(0.45, 0.28, 0.14) * (0.75 + texture(noise, vec2(UV.x * 0.15, floor(board) * 0.31)).g * 0.6 + 0.12 * sin(UV.x * 23.0 + floor(board)));
	c = mix(c, mix(wood, vec3(0.06, 0.04, 0.02), gap), plank);
	// Broad damp and sun-bleached patches, so the tiling never reads as cloth.
	float broad = texture(noise, UV * 0.061 + 0.37).r;
	float loose_way = (1.0 - stone) * (1.0 - plank);
	c *= mix(vec3(1.0), mix(vec3(0.86, 0.82, 0.78), vec3(1.05, 1.03, 1.0), smoothstep(0.2, 0.8, broad)), loose_way);
	// Small stones bedded in the trodden earth, each with a shaded foot.
	// The lookup is warped so they lie anywhere and no two share a shape.
	vec2 strewn = UV * 1.3 + (texture(noise, UV * 0.9).rg - 0.5) * 1.6 + (texture(noise, UV * 3.7).gr - 0.5) * 0.35;
	vec2 cell = floor(strewn);
	vec2 lot = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
	vec2 off = fract(strewn) - 0.5 - (lot - 0.5) * 0.6;
	float size = 0.05 + lot.g * lot.g * 0.15;
	float set_in = step(0.68, fract(lot.r * 5.7)) * loose_way * (1.0 - mud);
	float pebble = smoothstep(size, size * 0.72, length(off)) * set_in;
	float foot = smoothstep(size * 1.6, size * 0.9, length(off - vec2(0.05, 0.07))) * set_in * (1.0 - pebble);
	c *= 1.0 - foot * 0.45;
	c = mix(c, mix(vec3(0.16, 0.11, 0.08), vec3(0.46, 0.38, 0.29), fract(lot.r * 7.3)) * (1.0 - off.y * 2.2), pebble);
	// Dark damp soil down the banks, with moss creeping over its lip.
	float lane = abs(UV.x * 2.5);
	float ragged = (fine - 0.5) * 1.4 + (big.r - 0.5) * 2.2;
	float soil = smoothstep(8.9, 10.4, lane + ragged * 0.5);
	c = mix(c, c * vec3(0.46, 0.38, 0.32), soil);
	float moss = smoothstep(10.3, 11.1, lane + ragged);
	c = mix(c, mix(vec3(0.035, 0.085, 0.018), vec3(0.19, 0.29, 0.055), smoothstep(0.3, 0.7, texture(noise, UV * 3.1).g)), moss * 0.92);
	// Compressed soil in the wheel channels, loose pale shoulders beside them.
	float worn = smoothstep(0.06, 0.64, COLOR.b + (fine - 0.5) * 0.18);
	float lip = 4.0 * worn * (1.0 - worn);
	c *= 1.0 + loose_way * (0.15 * lip - worn * (0.28 + big.r * 0.18));
	ALBEDO = c * (0.84 + big.g * 0.32);
	// (dirt_n alone reads as sackcloth at this distance, so it is mostly earth.)
	vec3 n = mix(mix(texture(dirt_n, UV * 0.7).rgb, texture(earth_n, UV * 0.62).rgb, 0.75), texture(earth_n, UV * 1.35).rgb, verge * 0.8);
	// Recover slopes from the displaced triangles while retaining the fine grain.
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = normalize(mix(NORMAL, face * sign(dot(face, NORMAL)), 0.55 * loose_way));
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = mix(0.45, 0.30, max(dust, rut * 0.5)) * mix(1.0, 0.6, mud) * mix(1.0, 0.25, max(stone, plank));
	float puddle = mud * smoothstep(0.50, 0.62, big.r);
	ROUGHNESS = mix(mix(mix(0.92, 0.80, rut), 0.68, max(stone, plank)), mix(0.42, 0.10, puddle), mud);
	SPECULAR = mix(0.25, 0.6, mud);
}
