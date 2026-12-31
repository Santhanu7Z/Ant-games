shader_type spatial;
// The course underfoot. Vertex colour: r mud, g sand, b wheel rut, a verge.
// UV2: patio stone, bark planks. CUSTOM0: gravel, leaf litter, clover, roots.
// UV is (lane, distance) in tiles of 2.5 cm.
render_mode diffuse_burley;
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

uniform sampler2D stone_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 kick;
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

// The same map twice, turned and offset, mixed by broad noise: no repeat to see.
vec3 broken(sampler2D map, vec2 uv, float which) {
	vec2 other = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * uv * 0.83 + vec2(0.37, 0.71);
	return mix(texture(map, uv).rgb, texture(map, other).rgb, which);
}

// Small stones bedded in the road, each a worn, tilted oval in a cell of its
// own. rgb: colour, a: how much of a stone; and its lean.
vec4 pebbles(vec2 uv, float share, out vec2 lean) {
	vec2 cell = floor(uv);
	vec2 own = seed(cell + 1.3);
	vec2 two = seed(cell + 8.1);
	vec2 d = uv - cell - 0.36 - 0.28 * two;
	float t = own.y * 6.2832;
	vec2 q = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * d;
	float size = 0.20 + 0.15 * two.x;
	float r = length(q * vec2(1.0, 1.25 + 0.5 * two.y)) / size;
	r += 0.10 * sin(atan(q.y, q.x) * 3.0 + t * 5.0);
	float there = step(1.0 - share, own.x) * (1.0 - smoothstep(0.88, 1.0, r));
	vec3 hue = mix(vec3(0.16, 0.145, 0.14), vec3(0.42, 0.385, 0.34), two.y * two.y);
	hue = mix(hue, vec3(0.36, 0.22, 0.14), step(0.74, fract(own.y * 7.3)));
	lean = normalize(d + 0.0001) * smoothstep(0.25, 1.0, r) * 0.42 * there;
	return vec4(hue * (1.12 - 0.42 * smoothstep(0.45, 1.0, r)), there);
}

void vertex() {
	more = CUSTOM0;
}

void fragment() {
	vec2 big = texture(noise, UV * vec2(0.23, 0.25)).rg;
	float fine = texture(noise, UV * 1.7).r;
	float mud = smoothstep(0.35, 0.65, COLOR.r + (big.r - 0.5) * 0.5 + (fine - 0.5) * 0.25);
	float dust = smoothstep(0.30, 0.75, COLOR.g + (big.g - 0.5) * 0.5 + (fine - 0.5) * 0.35);
	float rut = smoothstep(0.22, 0.72, COLOR.b + (fine - 0.5) * 0.7 + (big.r - 0.5) * 0.5);
	float verge = smoothstep(0.35, 0.65, COLOR.a + (fine - 0.5) * 0.5 + (big.r - 0.5) * 0.3);
	float which = smoothstep(0.42, 0.58, texture(noise, UV * vec2(0.31, 0.27) + 0.6).g);
	vec3 trodden = broken(dirt, UV, which);
	vec3 loose = broken(earth, UV * 1.35, which) * 1.2;
	// Damp hollows, pale crowns and the odd paler scuff, so it never reads as cloth.
	float worn = texture(noise, UV * vec2(0.09, 0.05) + 0.3).r;
	vec3 c = mix(trodden, loose, clamp(verge * 0.8 + (1.0 - rut) * 0.25 * big.g, 0.0, 1.0));
	c *= mix(vec3(1.0), vec3(0.55, 0.50, 0.47), rut * 0.85);          // wheels have pressed it dark and damp
	c *= mix(vec3(0.46, 0.44, 0.45), vec3(1.10, 1.02, 0.94), smoothstep(0.36, 0.60, worn + (fine - 0.5) * 0.22));
	c = mix(vec3(dot(c, vec3(0.35, 0.5, 0.15))), c, 0.56);
	// Moss creeping in where nobody drives, and crumbs of dead leaf.
	float quiet = smoothstep(0.60, 0.72, big.g * 0.55 + 0.20 + (fine - 0.5) * 0.22 + (abs(UV.x) - 2.3) * 0.13) * (1.0 - rut) * (1.0 - dust) * (1.0 - mud);
	c = mix(c, broken(moss, UV * 1.3, which) * 0.75, quiet * 0.85);
	float crumbs = smoothstep(0.66, 0.70, texture(noise, UV * 3.1 + 0.2).g) * smoothstep(0.45, 0.60, big.r);
	c = mix(c, vec3(0.30, 0.17, 0.07), crumbs * 0.7);
	c = mix(c, vec3(0.60, 0.40, 0.22) * (0.75 + fine * 0.5), dust * 0.62);
	c = mix(c, c * vec3(0.30, 0.24, 0.20), mud * 0.9);
	// Gravel: separate small stones, pale and dark.
	float grit = texture(noise, UV * 5.3).g;
	float gravel = more.r * (1.0 - verge);
	// Two sizes of it, thick on the gravel and thinly bedded elsewhere. Far off
	// they blend to their mean, so nothing shimmers.
	float far = smoothstep(0.25, 1.1, length(fwidth(UV)) * 9.0);
	vec2 lean_a;
	vec2 lean_b;
	float loose_here = clamp(gravel * 1.1, 0.0, 1.0);
	vec4 small_ones = pebbles(UV * 9.0, mix(0.10, 1.0, loose_here), lean_a);
	vec2 lean_c;
	vec4 more_ones = pebbles(UV * 7.3 + 0.47, mix(0.06, 0.9, loose_here), lean_c);
	vec4 large_ones = pebbles(UV * 4.1 + 9.2, mix(0.05, 0.40, loose_here), lean_b);
	vec3 bedding = mix(c, vec3(0.17, 0.145, 0.12) * (0.7 + 0.6 * fine), loose_here);
	vec3 stones = mix(bedding, small_ones.rgb, small_ones.a);
	stones = mix(stones, more_ones.rgb, more_ones.a);
	lean_a = mix(lean_a, lean_c, more_ones.a);
	stones = mix(stones, large_ones.rgb * 1.1, large_ones.a);
	vec3 mean = mix(c, vec3(0.265, 0.235, 0.205) * (0.8 + 0.4 * big.r), loose_here);
	float bare = (1.0 - verge) * (1.0 - min(UV2.x, 1.0) * (1.0 - UV2.y)) * (1.0 - UV2.y) * (1.0 - dust * 0.8);
	c = mix(c, mix(stones, mean, far), bare);
	vec2 bumps = mix(lean_a * (1.0 - large_ones.a) + lean_b, vec2(0.0), far) * bare;
	// Fallen leaves: broad patches of tan and rust.
	vec2 blotch = texture(noise, UV * 0.55).rg;
	vec3 leaf = mix(vec3(0.42, 0.20, 0.07), vec3(0.66, 0.46, 0.16), smoothstep(0.4, 0.62, blotch.g));
	c = mix(c, leaf * (0.7 + fine * 0.6), more.g * (1.0 - verge) * smoothstep(0.36, 0.52, blotch.r));
	// Clover and short grass pushing up through the earth.
	c = mix(c, mix(vec3(0.10, 0.22, 0.05), vec3(0.30, 0.45, 0.10), fine), more.b * smoothstep(0.34, 0.6, big.r + fine * 0.3) * 0.9);
	// Roots lying across the road: each wanders, swells, thins and dives under the earth.
	float along_roots = (UV.y * 2.5 + UV.x * 0.75) / 7.0 + 0.16 * sin(UV.x * 0.83 + UV.y * 0.19) + 0.07 * sin(UV.x * 2.1 - UV.y * 0.31) + 0.022 * sin(UV.x * 5.7 + UV.y * 0.9);
	float which_root = floor(along_roots);
	float across_root = fract(along_roots) - 0.5;
	vec2 root_own = seed(vec2(which_root, 2.0));
	float girth = 0.085 + 0.05 * root_own.x + 0.035 * sin(UV.x * 1.3 + root_own.y * 6.3) + 0.012 * sin(UV.x * 4.9 + root_own.x * 9.0);
	float root = more.a * (1.0 - verge) * (1.0 - smoothstep(0.80, 1.0, abs(across_root) / girth));
	float root_grain = texture(wood_map, vec2(across_root * 2.2 + root_own.x, UV.x * 0.30 + root_own.y)).r;
	vec3 root_c = mix(vec3(0.10, 0.055, 0.03), vec3(0.34, 0.22, 0.13), smoothstep(0.35, 0.65, root_grain));
	c *= 1.0 - 0.55 * more.a * (1.0 - verge) * (1.0 - smoothstep(0.9, 1.5, abs(across_root) / girth));   // they sit in their own shade
	c = mix(c, root_c * (1.15 - 0.55 * abs(across_root) / girth), root);
	// Broken paving laid by hand: every piece its own colour and lean, chipped
	// round the edge, with moss and earth sunk in the joints.
	float stone = min(UV2.x, 1.0) * (1.0 - UV2.y);
	float joint = 0.0;
	float rim = 0.0;
	vec2 fall = vec2(0.0);
	vec3 slab_n = vec3(0.5, 0.5, 1.0);
	if (stone > 0.01) {
		vec2 wander = (texture(noise, UV * 0.33).rg - 0.5) * 0.22 + (texture(noise, UV * 1.9).rg - 0.5) * 0.05;
		vec3 slab = paving(UV * 0.52 + wander, fall);
		vec2 own = seed(slab.xy + 3.7);
		// Each piece is laid whole or not at all, so the edge of the paving is
		// the edges of stones and never a line cut across them.
		float middle = abs(slab.x + 0.12 + 0.76 * seed(slab.xy).x) / 0.52 * 2.5;
		stone *= 1.0 - step(8.1 + own.x * 0.9, middle) ;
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
	// Bark boards laid across, split by hand: no two of a width, a length or a colour.
	float run = UV.y * 0.62 + (texture(noise, vec2(UV.x * 0.05, UV.y * 0.013)).r - 0.5) * 0.35;
	float number = floor(run);
	float edge_a = 0.22 * seed(vec2(number, 4.0)).x;
	float edge_b = 0.22 * seed(vec2(number + 1.0, 4.0)).x;
	float inside_a = fract(run) - edge_a;
	number -= step(inside_a, 0.0);
	float low = inside_a > 0.0 ? edge_a : 0.22 * seed(vec2(number, 4.0)).x - 1.0;
	float high = inside_a > 0.0 ? 1.0 + edge_b : edge_a;
	vec2 mine = seed(vec2(number, 9.0));
	vec2 grain_at = vec2(UV.x * 0.16, UV.y * 1.5) + mine * 7.0;
	vec2 fibre = vec2(UV.y * 0.75, UV.x * 0.22) + mine * 7.0;
	float grain = texture(noise, grain_at).g * 0.45 + texture(wood_map, fibre).r * 0.55;
	float ragged = (texture(noise, vec2(UV.x * 0.45, number * 0.37)).g - 0.5) * 0.035 + (texture(noise, vec2(UV.x * 0.22, number * 0.61)).r - 0.5) * 0.16;
	float to_low = fract(run) - low + ragged;
	float to_high = high - fract(run) + ragged * 0.8;
	float rim_board = min(to_low, to_high);
	float gap = 1.0 - smoothstep(0.045, 0.075, rim_board);
	float crack = (1.0 - smoothstep(0.015, 0.05, abs(grain - 0.5))) * smoothstep(0.50, 0.66, texture(noise, grain_at * 0.7 + 0.4).r);
	// The ends stop where they stop, short of the moss or a little over it.
	float reach = abs(UV.x) * 2.5 - 8.0 - (UV.x > 0.0 ? mine.x : mine.y) * 1.6 - (fine - 0.5) * 0.5;
	float plank = UV2.y * (1.0 - smoothstep(0.0, 0.12, reach));
	vec3 wood = mix(vec3(0.17, 0.095, 0.05), vec3(0.50, 0.33, 0.19), smoothstep(0.32, 0.68, grain));
	wood *= mix(vec3(0.72, 0.70, 0.74), vec3(1.16, 1.02, 0.88), mine.x) * (0.86 + 0.28 * mine.y);
	wood = mix(wood, vec3(0.42, 0.38, 0.34) * (0.6 + 0.7 * grain), smoothstep(0.50, 0.80, big.g) * 0.45);      // bleached
	wood = mix(wood, broken(moss, UV * 1.3, which) * 0.7, smoothstep(0.56, 0.68, big.r + (0.10 - min(rim_board, 0.2)) * 0.6) * 0.8);
	wood *= 1.0 - 0.75 * crack;
	wood *= 0.55 + 0.45 * smoothstep(0.05, 0.16, rim_board);
	c = mix(c, mix(wood, vec3(0.035, 0.024, 0.016), gap), plank);
	// Worn round at both edges, each board lying at its own slight tilt.
	float roll = (1.0 - smoothstep(0.05, 0.17, to_high)) - (1.0 - smoothstep(0.05, 0.17, to_low)) + (mine.x - 0.5) * 0.28;
	float ridges = (texture(wood_map, fibre).r - texture(wood_map, fibre + vec2(0.006, 0.0)).r) * 1.6;
	vec2 board_lean = vec2(0.0, clamp(roll * 0.36 + ridges, -0.45, 0.45)) * (1.0 - gap);
	ALBEDO = c * (0.84 + big.g * 0.32);
	vec3 n = mix(broken(dirt_n, UV, which), broken(earth_n, UV * 1.35, which), verge * 0.8);
	n = vec3(clamp(mix(n.xy, vec2(0.5), loose_here * bare * 0.8) + bumps * vec2(1.0, -1.0), 0.0, 1.0), n.z);
	n = mix(n, vec3(clamp(slab_n.xy + fall * vec2(1.0, -1.0), 0.0, 1.0), slab_n.z), stone);
	n = mix(n, vec3(0.5 + board_lean.x, 0.5 - board_lean.y, 1.0), plank);
	n = mix(n, vec3(0.5, 0.5 - clamp(across_root / girth, -1.0, 1.0) * 0.40, 1.0), root * 0.85);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = mix(1.0, 0.45, dust) * mix(1.0, 0.6, mud) * 1.0 * mix(1.0, 1.0, stone);
	float puddle = mud * smoothstep(0.50, 0.62, big.r);
	AO = 1.0 - stone * joint * 0.6;
	ROUGHNESS = mix(mix(mix(0.92, 0.84, rut), 0.68, max(stone, plank)), mix(0.42, 0.10, puddle), mud);
	SPECULAR = mix(mix(0.25, 0.10, rut), 0.6, mud);
	// Scored bark, pairs of pollen chevrons and a shallow film on the road.
	if (kick.z > 0.0) {
		vec2 cm = UV * 2.5 - kick.yx;
		float x = abs(cm.x);
		float lip = smoothstep(-9.2, -8.8, cm.y) * (1.0 - smoothstep(1.8, 2.7, cm.y));
		lip *= 1.0 - smoothstep(3.35, 3.85, x + fine * 0.2);
		float trail = abs(fract((cm.y + x * 0.62) / 2.9) - 0.5);
		float signpaint = (1.0 - smoothstep(0.10, 0.17, trail)) * (1.0 - smoothstep(2.2, 2.35, x));
		float rail_mark = smoothstep(2.6, 2.75, x) * (1.0 - smoothstep(3.0, 3.1, x));
		vec3 bark = vec3(0.23, 0.081, 0.027) * (0.38 + grain + fine);
		vec3 paint = vec3(1.0, 0.68, 0.11) * (0.75 + fine * 0.55);
		ALBEDO = mix(ALBEDO, mix(bark, paint, max(rail_mark, signpaint)), lip);
		// Keep the road visible through the shallows. Breaking up the
		// reflection with two moving wave trains prevents a solid white glare.
		float a = cm.x + 0.67*sin(cm.y*0.87) + 0.28*sin(cm.y*2.2);
		float b = cm.y - 9.5 + 0.58*sin(cm.x*1.65);
		float r = length(vec2(a/4.55, b/6.6)) + 0.055*sin(cm.x*2.5 + cm.y*1.5);
		r += 0.035 * (fine - 0.5);
		float wet = 1.0 - smoothstep(0.975, 1.02, r);
		float depth = 1.0 - smoothstep(0.22, 1.0, r);
		float shore = 1.0 - smoothstep(0.0, 0.19, abs(r-1.0));
		float wave = sin(cm.x*3.6 + cm.y*2.4 + TIME*2.2 + 3.0*big.g);
		float wave2 = sin(cm.y*4.7 - TIME*2.7 + 1.3*wave);
		float ripple = sin(9.0*length(cm-vec2(-1.5,10.0)) - TIME*4.0);
		vec2 swell = vec2(wave + ripple*0.45, wave2) * 0.058;
		vec3 bed = ALBEDO * vec3(0.36,0.52,0.53);
		vec3 pool = mix(bed, vec3(0.028,0.13,0.135), depth*0.8);
		pool += vec3(0.12,0.22,0.29) * pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.0);
		pool += vec3(0.16,0.22,0.24)*smoothstep(1.65,2.0,wave+wave2);
		if (kick.z > 1.5) {
			pool = mix(bed,vec3(0.59,0.115,0.008),0.47 + depth*0.43);
			swell = (big-0.5)*0.14;
		}
		ALBEDO = mix(ALBEDO*(1.0-shore*0.45), pool, wet);
		ALBEDO += vec3(0.24) * wet * smoothstep(0.936,1.0,r) * smoothstep(0.35,0.61,big.r);
		NORMAL_MAP = mix(n, vec3(vec2(0.5) + swell, 1.0), wet);
		ROUGHNESS = mix(ROUGHNESS, 0.28, wet);
		SPECULAR = mix(SPECULAR, 0.39, wet);
	}
	if (UV2.x > 1.5) {
		float lateral = abs(UV.x)*2.5;
		float tips = abs(fract((UV.y*2.5 + abs(lateral-6.6)*0.75)/6.0)-0.5);
		float arrows = (1.0-smoothstep(0.04,0.08,tips)) * (1.0-smoothstep(1.15,1.45,abs(lateral-6.6)));
		float rail = 1.0-smoothstep(0.06,0.14,abs(abs(lateral-6.6)-1.53));
		vec3 stripe = UV2.x > 2.55 ? vec3(0.04,0.75,0.68) : vec3(1.0,0.56,0.036);
		ALBEDO = mix(wood, stripe*(0.74+0.5*fine), max(rail, arrows));
	}
}
