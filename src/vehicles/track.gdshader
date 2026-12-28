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

uniform sampler2D stone_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec4 more;

vec2 seed(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Crazy paving. xy: which stone; z: distance to its edge; and the way to it.
vec3 paving(vec2 x, out vec2 way) {
	vec2 cell = floor(x);
	vec2 f = fract(x);
	vec2 near_cell = vec2(0.0);
	vec2 near_way = vec2(0.0);
	float best = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + 0.12 + 0.76 * seed(cell + g) - f;
			float d = dot(r, r);
			if (d < best) {
				best = d;
				near_way = r;
				near_cell = g;
			}
		}
	}
	float edge = 9.0;
	way = vec2(0.0);
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = near_cell + vec2(float(i), float(j));
			vec2 r = g + 0.12 + 0.76 * seed(cell + g) - f;
			vec2 apart = r - near_way;
			if (dot(apart, apart) > 0.0001) {
				float d = dot(0.5 * (near_way + r), normalize(apart));
				if (d < edge) {
					edge = d;
					way = normalize(apart);
				}
			}
		}
	}
	return vec3(cell + near_cell, edge);
}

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
	// Damp hollows, pale crowns and the odd paler scuff, so it never reads as cloth.
	float worn = texture(noise, UV * vec2(0.09, 0.05) + 0.3).r;
	vec3 c = mix(trodden, loose, clamp(verge * 0.8 + (1.0 - rut) * 0.25 * big.g, 0.0, 1.0));
	c *= mix(vec3(1.0), vec3(1.16, 1.05, 0.92), rut * 0.7);
	c *= mix(vec3(0.52, 0.47, 0.46), vec3(1.12, 1.0, 0.90), smoothstep(0.36, 0.60, worn + (fine - 0.5) * 0.22));
	c = mix(vec3(dot(c, vec3(0.35, 0.5, 0.15))), c, 0.78);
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
	// Broken paving laid by hand: every piece its own colour and lean, chipped
	// round the edge, with moss and earth sunk in the joints.
	float stone = UV2.x * (1.0 - verge);
	float joint = 0.0;
	float rim = 0.0;
	vec2 fall = vec2(0.0);
	vec3 slab_n = vec3(0.5, 0.5, 1.0);
	if (stone > 0.01) {
		vec2 wander = (texture(noise, UV * 0.33).rg - 0.5) * 0.22 + (texture(noise, UV * 1.9).rg - 0.5) * 0.05;
		vec3 slab = paving(UV * 0.52 + wander, fall);
		vec2 own = seed(slab.xy + 3.7);
		float wear = texture(noise, UV * 0.9 + own).g;
		float chipped = slab.z - (wear - 0.5) * 0.05;
		joint = 1.0 - smoothstep(0.030, 0.052, chipped);
		rim = (1.0 - smoothstep(0.045, 0.115, chipped)) * (1.0 - joint);
		vec2 turned = mat2(vec2(cos(own.x * 6.28), sin(own.x * 6.28)), vec2(-sin(own.x * 6.28), cos(own.x * 6.28))) * UV * 0.36 + own * 7.0;
		vec3 face = texture(stone_map, turned).rgb;
		float tone = face.r;
		vec3 hue = mix(vec3(0.40, 0.33, 0.27), vec3(0.33, 0.32, 0.35), step(0.45, own.y));
		hue = mix(hue, vec3(0.45, 0.29, 0.20), step(0.80, own.y));
		vec3 flag = hue * (0.62 + 0.42 * own.x) * (0.35 + tone * 1.55);
		flag = mix(flag, flag * vec3(0.62, 0.60, 0.50), smoothstep(0.52, 0.72, big.r) * 0.7);          // damp and lichen
		flag = mix(flag, vec3(0.52, 0.47, 0.30), smoothstep(0.66, 0.72, fine) * smoothstep(0.5, 0.65, big.g) * 0.55);
		flag *= (0.90 + 0.22 * smoothstep(0.42, 0.62, texture(noise, UV * 9.0 + own).g)) * (1.0 + rim * 0.25);
		vec3 green = texture(moss, UV * 1.3).rgb * 0.9;
		vec3 bed = mix(vec3(0.10, 0.065, 0.04), green, smoothstep(0.38, 0.58, big.g));
		float creep = smoothstep(0.55, 0.75, big.g + (0.10 - slab.z) * 1.6) * (1.0 - smoothstep(0.05, 0.16, slab.z));
		flag = mix(flag, green, creep * 0.85);
		c = mix(c, mix(flag, bed, joint), stone);
		slab_n = texture(stone_n, turned).rgb;
		fall = fall * (rim * 0.55 - joint * 0.12) + (own - 0.5) * 0.16;
	}
	// Bark planks laid across.
	float board = UV.y * 1.1;
	float gap = smoothstep(0.43, 0.49, abs(fract(board) - 0.5));
	float plank = UV2.y * (1.0 - verge);
	vec3 wood = vec3(0.45, 0.28, 0.14) * (0.75 + texture(noise, vec2(UV.x * 0.15, floor(board) * 0.31)).g * 0.6 + 0.12 * sin(UV.x * 23.0 + floor(board)));
	c = mix(c, mix(wood, vec3(0.06, 0.04, 0.02), gap), plank);
	ALBEDO = c * (0.84 + big.g * 0.32);
	vec3 n = mix(texture(dirt_n, UV).rgb, texture(earth_n, UV * 1.35).rgb, verge * 0.8);
	n = mix(n, vec3(clamp(slab_n.xy + fall * vec2(1.0, -1.0), 0.0, 1.0), slab_n.z), stone);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = mix(1.0, 0.45, max(dust, rut * 0.5)) * mix(1.0, 0.6, mud) * mix(1.0, 0.25, plank) * mix(1.0, 1.0, stone);
	float puddle = mud * smoothstep(0.50, 0.62, big.r);
	AO = 1.0 - stone * joint * 0.6;
	ROUGHNESS = mix(mix(mix(0.92, 0.80, rut), 0.68, max(stone, plank)), mix(0.42, 0.10, puddle), mud);
	SPECULAR = mix(0.25, 0.6, mud);
}
