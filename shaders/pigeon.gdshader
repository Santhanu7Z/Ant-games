shader_type spatial;
render_mode cull_disabled, fog_disabled;      // close enough that no haze lies between
uniform int kind = 0;         // 0 body and arm skin, 1 flight and contour feathers, 3 eye
uniform sampler2D grain : hint_default_white, filter_linear_mipmap_anisotropic;   // value, roughness
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;

void fragment() {
	vec3 base = COLOR.rgb;
	float rough = 0.7;
	float specular = 0.18;
	bool bare = UV2.x > 0.5;
	float sheen = 0.0;
	if (kind < 2 && !bare) {
		if (kind == 1 && !FRONT_FACING) {
			base = mix(base, vec3(0.36, 0.39, 0.45), UV2.y < -1.5 ? 0.9 : max(UV2.y, 0.0));      // a rock dove is white under the wing
		}
		vec3 g = texture(grain, UV).rgb;
		bool contour = kind == 1 && UV2.x > 0.02;      // body feathers carry their own number
		if (contour) {
			g.b = 0.48 + (UV2.x - 0.24) * 1.1;
		}
		base *= g.r * 1.2;
		rough = g.g;
		NORMAL_MAP = texture(relief, UV).rgb;
		NORMAL_MAP_DEPTH = (kind == 0 ? 0.8 : 0.55) * (contour ? 1.0 - 0.7 * COLOR.a : 1.0);
		// The collar: green low down, violet above, shifting with the view and
		// broken up feather by feather.
		float edge = 1.0 - abs(dot(NORMAL, VIEW));
		float turn = smoothstep(0.25, 0.85, COLOR.a) * 0.4 + edge * 0.9 - 0.1 + (g.b - 0.5) * (contour ? 0.75 : 0.75);      // each feather catches it at its own angle
		vec3 hue = mix(vec3(0.02, 0.17, 0.11), vec3(0.15, 0.035, 0.17), clamp(turn, 0.0, 1.0));
		float glint = COLOR.a * smoothstep(0.0, 0.5, COLOR.a + (g.r - 0.75) * 0.9) * (0.35 + 0.65 * smoothstep(0.55, 1.0, g.r + (g.b - 0.5) * 0.5));
		// Each feather keeps its own shade under the colour: dark at the root, bright at the rim.
		hue *= contour ? 1.35 * clamp(pow(COLOR.g / 0.16, 1.4), 0.30, 2.0) * (0.88 + g.b * 0.24) : 1.0;
		base *= mix(1.0, 0.80, smoothstep(0.35, 1.0, 0.5 - 0.5 * dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)) * (contour || kind == 0 ? 1.0 : 0.0));      // the belly keeps its own shade
		base *= kind == 0 ? 0.90 : 1.0;      // down between feathers lies in their shade
		if (kind == 0) {      // bare skin between the feathers stays dark
			hue = vec3(0.045, 0.05, 0.06);
		}
		base = mix(base, hue, min(1.0, glint * 1.35));
		rough = mix(rough, 0.66, glint);
		specular = mix(specular, 0.14, glint);
	} else if (kind == 3) {
		// Orange iris, black pupil, a pale ring of bare lid and one catch of sky.
		vec2 p = (UV - 0.5) * 2.0;
		float r = length(p);
		float fleck = 0.85 + 0.3 * fract(sin(atan(p.y, p.x) * 41.0) * 93.7);
		base = mix(vec3(0.82, 0.19, 0.004) * fleck, vec3(0.34, 0.03, 0.002), smoothstep(0.45, 0.72, r));
		base = mix(vec3(0.004), base, smoothstep(0.38, 0.43, r));
		base = mix(base, vec3(0.012), smoothstep(0.67, 0.72, r));
		base = mix(base, vec3(1.0), 1.0 - smoothstep(0.09, 0.13, length(p - vec2(0.17, 0.24))));
		// A heavy lid, lower toward the bill, and the shadow under it.
		float lid = p.y - (0.58 - 0.16 * p.x);
		base *= mix(0.35, 1.0, smoothstep(0.0, -0.45, lid));
		base = mix(base, vec3(0.020, 0.021, 0.026), smoothstep(-0.02, 0.03, lid));
		rough = r < 0.74 && lid < 0.0 ? 0.05 : 0.6;
		specular = 0.5;
		// Seen edge-on, past the curve of the head, the feathers round it close over it.
		float turned = smoothstep(0.22, 0.45, abs(dot(NORMAL, VIEW)));
		base = mix(vec3(0.060, 0.064, 0.082), base, turned);
		specular *= turned;
		rough = mix(0.8, rough, turned);
	} else {
		rough = 0.34;      // satin horn and scale
		specular = 0.55;
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	SPECULAR = specular;
	// Warm light bounced off the sunlit road and lawn: strongest on what faces
	// down, so the shaded side keeps its form instead of going flat and blue.
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float below = 0.5 - 0.5 * dot(NORMAL, up);
	EMISSION = base * (kind == 3 || bare ? vec3(kind == 3 ? 0.22 : 0.03) : mix(0.07, 0.40, below * below) * vec3(1.25, 1.0, 0.76));
	// Low sun shows through the flight feathers.
	if (kind == 1 && UV2.x < 0.02) {
		BACKLIGHT = base * 1.25 * vec3(1.0, 0.80, 0.58) * (0.25 + 0.75 * UV.y) * clamp(1.0 + UV2.y, 0.0, 1.0);
	}
}
