shader_type spatial;
render_mode cull_disabled, fog_disabled;
// Bark, boards and leaf cloth of the great tree. It stands three metres from the Commons, so it
// mixes the same thin haze as the house and fence. COLOR.a is the sun that gets through the crown.
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float uv_scale = 0.11;
uniform float contrast = 0.8;
uniform float sculpt = 0.0;
uniform float moss_amount = 0.0;
uniform float normal_strength = 1.0;
uniform float cloth = 0.0;
uniform float glow = 0.0;
uniform vec3 haze : source_color = vec3(0.72, 0.62, 0.74);
uniform vec3 sunward : source_color = vec3(1.0, 0.74, 0.50);
uniform float daylight = 1.0;
uniform vec3 sun_dir = vec3(0.6, 0.4, -0.7);
uniform float thickness = 0.00068;
varying vec3 world;
varying vec3 local;
varying vec3 ln;
varying vec3 wn;

void vertex() {
	if (!(dot(NORMAL, NORMAL) > 0.1)) NORMAL = vec3(0.0, 1.0, 0.0);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
	ln = NORMAL;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

vec3 map(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z;
}

void fragment() {
	vec3 to = world - CAMERA_POSITION_WORLD;
	float far = length(to);
	float air = 1.0 - exp(-far * thickness * 0.54 * (1.0 + 1.9 * exp(-max(world.y, 0.0) / 75.0)));
	// Cool, humid air in the low hollow between the cutting table and the roots.
	float hollow = (1.0 - smoothstep(14.0, 36.0, length(CAMERA_POSITION_WORLD - vec3(-210.0, 0.0, -204.0)))) * smoothstep(8.0, 40.0, far);
	air = mix(air, 1.0, hollow * mix(0.27, 0.15, daylight));
	float toward = pow(max(dot(normalize(to), normalize(sun_dir)), 0.0), 5.0);
	vec3 n = normalize(ln);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float open = COLOR.a;
	if (cloth < 0.5) {
		// Two sizes of grain: plates seen from the yard, crumbs of bark under an ant's feet.
		vec3 gr = map(grain, local * uv_scale, w);
		vec3 fine = map(grain, local.yzx * uv_scale * 5.3, w.yzx);
		float close = smoothstep(60.0, 8.0, far);
		vec3 g = mix(gr, gr * 0.45 + fine * 0.55, close);
		vec3 b0 = map(grain_n, local * uv_scale, w) - 0.5;
		vec3 b1 = map(grain_n, local.yzx * uv_scale * 5.3, w.yzx) - 0.5;
		vec2 b = (b0.xy + b1.xy * close) * (1.0 - 0.56 * hollow);
		vec3 bump = (b.x * vec3(0.6, 0.0, 0.8) + b.y * vec3(0.0, 1.0, 0.0)) * 2.0 * normal_strength;
		vec3 m = normalize(n - bump + n * dot(bump, n));
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(m, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
		base *= clamp(1.0 + (g.r - 0.5) * 2.0 * contrast, 0.12, 2.2);
		base *= mix(1.0, 0.20 + 0.98 * g.g, sculpt);
		base = mix(base, base * 1.5 + vec3(0.05, 0.04, 0.027), g.b * sculpt);
		vec3 nz = texture(noise_tex, world.xz * 0.017 + world.y * 0.011).rgb;
		// Moss on whatever faces the sky, pale lichen down the weather side.
		float moss = smoothstep(0.62, 0.80, normalize(wn).y * 0.45 + nz.g * 0.42 + moss_amount * 0.45 - g.r * 0.12) * step(0.001, moss_amount);
		vec4 mt = texture(moss_tex, world.xz * 0.27 + world.y * 0.13);
		base = mix(base, mt.rgb * (0.4 + 0.8 * mt.a), moss);
		float li = smoothstep(0.60, 0.72, texture(noise_tex, vec2(local.x + local.z, local.y) * 0.031).b * 0.7 + g.r * 0.28) * step(0.001, moss_amount) * (1.0 - moss);
		base = mix(base, vec3(0.30, 0.33, 0.20) * (0.4 + 0.8 * g.r), li * 0.55);
	} else {
		vec3 d = texture(grain, UV).rgb;
		base = mix(base * 0.88, base * 1.6 + vec3(0.03, 0.03, 0.01), d.r * 0.6 + d.g * 0.3);
		BACKLIGHT = base * vec3(1.1, 0.9, 0.5) * open * 0.8 * (1.0 - air);
	}
	// Filtered skylight below the main fork. Project along the sun so that
	// the band stays continuous over bark, piers and their leaf awnings.
	vec3 across = vec3(0.77, 0.0, -0.638);
	vec3 from_fork = world - MODEL_MATRIX[3].xyz - vec3(0.0, 103.0, 0.0);
	float strip = dot(from_fork, across) - from_fork.y * dot(sun_dir, across) / sun_dir.y;
	float flecks = texture(noise_tex, vec2(strip, world.z - world.y * sun_dir.z / sun_dir.y) * 0.023).g;
	float gap = 1.0 - smoothstep(10.0, 54.0, abs(strip + 28.0 * (flecks - 0.5)));
	float below = 1.0 - smoothstep(145.0, 193.0, world.y);
	base *= mix(0.42, 1.10, open);
	base *= mix(vec3(1.0), mix(vec3(0.81, 0.78, 0.98), vec3(1.85, 1.40, 0.92), gap), below);
	base *= mix(vec3(1.0), vec3(0.64,0.8,1.04), hollow * daylight);
	ALBEDO = base * (1.0 - air);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25 * (1.0 - air);
	// Light thrown up from the sunlit garden keeps the underside of the crown from going black.
	vec3 bounce = base * mix(vec3(0.018, 0.026, 0.05), vec3(0.30, 0.28, 0.16), daylight) * (0.35 + 0.65 * max(-normalize(wn).y, 0.0));
	// Preserve the warm pool around the inhabited terraces as individual
	// lanterns shrink below a pixel. Leave the close-up lighting intact.
	vec3 terrace = (from_fork - vec3(0.0, 7.0, 29.0)) / vec3(34.0, 30.0, 25.0);
	float distant = smoothstep(120.0, 280.0, far);
	bounce += base * vec3(1.8, 0.86, 0.28) * exp(-dot(terrace, terrace)) * distant;
	float sun_edge = smoothstep(0.28, 0.86, dot(normalize(wn), normalize(sun_dir)));
	bounce += base * vec3(2.3, 1.53, 0.78) * daylight * sun_edge * distant;
	float lamp_gain = 1.0 + 1.4 * distant;
	EMISSION = (mix(haze * 0.54, sunward * 1.15, toward)) * air + (bounce + pow(COLOR.rgb, vec3(2.2)) * glow * lamp_gain) * (1.0 - air);
}
