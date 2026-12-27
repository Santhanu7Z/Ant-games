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
}

void fragment() {
	vec2 big = texture(noise, UV * vec2(0.23, 0.25)).rg;
	float fine = texture(noise, UV * 1.7).r;
	float mud = smoothstep(0.35, 0.65, COLOR.r + (big.r - 0.5) * 0.5 + (fine - 0.5) * 0.25);
	float dust = smoothstep(0.30, 0.75, COLOR.g + (big.g - 0.5) * 0.5 + (fine - 0.5) * 0.35);
	float rut = smoothstep(0.25, 0.8, COLOR.b + (fine - 0.5) * 0.4);
	float verge = smoothstep(0.35, 0.65, COLOR.a + (fine - 0.5) * 0.5 + (big.r - 0.5) * 0.3);
	vec3 trodden = texture(dirt, UV).rgb;
	vec3 loose = texture(earth, UV * 1.35).rgb * 1.25;
	vec3 c = mix(trodden, loose, clamp(verge * 0.8 + (1.0 - rut) * 0.25 * big.g, 0.0, 1.0));
	c *= mix(vec3(1.0), vec3(1.16, 1.05, 0.92), rut * 0.7);
	c = mix(c, vec3(0.60, 0.40, 0.22) * (0.75 + fine * 0.5), dust * 0.62);
	c = mix(c, c * vec3(0.30, 0.24, 0.20), mud * 0.9);
	// Gravel: separate small stones, pale and dark.
	float grit = texture(noise, UV * 5.3).g;
	float gravel = more.r * (1.0 - verge);
	c = mix(c, mix(vec3(0.20, 0.18, 0.16), vec3(0.66, 0.62, 0.55), smoothstep(0.35, 0.7, grit)), gravel * 0.85);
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
	ALBEDO = c * (0.84 + big.g * 0.32);
	vec3 n = mix(texture(dirt_n, UV).rgb, texture(earth_n, UV * 1.35).rgb, verge * 0.8);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = mix(1.0, 0.45, max(dust, rut * 0.5)) * mix(1.0, 0.6, mud) * mix(1.0, 0.25, max(stone, plank));
	float puddle = mud * smoothstep(0.50, 0.62, big.r);
	ROUGHNESS = mix(mix(mix(0.92, 0.80, rut), 0.68, max(stone, plank)), mix(0.42, 0.10, puddle), mud);
	SPECULAR = mix(0.25, 0.6, mud);
}
