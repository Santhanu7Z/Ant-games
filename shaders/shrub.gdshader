shader_type spatial;
render_mode cull_disabled, fog_disabled, diffuse_burley, specular_schlick_ggx;
// Garden shrubs by the fence: lit like the plants, hazed like the house and trees behind them.
uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 haze : source_color = vec3(0.72, 0.62, 0.74);
uniform vec3 sunward : source_color = vec3(1.0, 0.74, 0.50);
uniform vec3 sun_dir = vec3(0.6, 0.4, -0.7);
uniform float thickness = 0.00068;
uniform bool oak = false;
uniform float wind : hint_range(0.0, 1.5) = 1.0;
varying vec3 world;

void vertex() {
	if (!(dot(NORMAL, NORMAL) > 0.1)) NORMAL = vec3(0.0, 1.0, 0.0);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 push;
	if (oak) {
		// The oak sprigs grow along local +Z. Pin the twig where it meets the limb.
		vec3 origin = MODEL_MATRIX[3].xyz;
		float flex = smoothstep(0.0, 15.0, VERTEX.z);
		float breeze = textureLod(noise_tex, origin.xz * 0.011 + vec2(-0.021, 0.009) * TIME, 0.0).r;
		float phase = dot(origin, vec3(0.057, 0.041, 0.079));
		float roll = sin(1.6 * TIME - phase) + 0.42 * sin(2.75 * TIME - phase * 1.7);
		float sway = clamp((breeze - 0.36) * 4.8 + roll * 0.92, -2.6, 2.6) * flex;
		push = vec3(0.85 * sway, -sway * sway / 30.0, 0.5 * sway);
		// UV.y runs from petiole to tip. The woody spine uses a constant UV.
		float tip = smoothstep(0.025, 1.0, UV.y);
		float ripple = sin(TIME * 5.4 + phase * 3.0 + dot(VERTEX, vec3(0.42, 0.11, -0.26)));
		float flutter = (0.28 + breeze * 0.72) * ripple * tip;
		push += vec3(0.14, 1.0, -0.21) * flutter;
		push *= wind;
		NORMAL = normalize(NORMAL + vec3(0.11, 0.03, -0.12) * flutter * wind);
	} else {
		float gust = textureLod(noise_tex, world.xz * 0.004 + vec2(-TIME * 0.02, TIME * 0.009), 0.0).r - 0.4;
		push = vec3(gust * 1.6, sin(TIME * 2.3 + world.x * 0.7 + world.z * 0.5) * 0.12, gust) * smoothstep(5.0, 70.0, world.y);
	}
	world += push;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec3 to = world - CAMERA_POSITION_WORLD;
	float air = 1.0 - exp(-length(to) * thickness * (1.0 + 1.9 * exp(-max(world.y, 0.0) / 75.0)));
	float toward = pow(max(dot(normalize(to), normalize(sun_dir)), 0.0), 5.0);
	vec3 detail = texture(leaf_tex, UV).rgb;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	base *= mix(vec3(0.78, 0.90, 0.92), vec3(1.18, 1.06, 0.80), texture(noise_tex, world.xz * 0.013 + world.y * 0.009).r);
	base = mix(base * 0.88, base * 1.75 + vec3(0.02, 0.035, 0.01), detail.r * 0.6 + detail.g * 0.30);
	base *= mix(0.40, 1.0, smoothstep(0.0, 30.0, world.y));
	if (oak) {
		// Taper paired veins up each lobe and filter sub-pixel lines in the crown.
		float x = abs(UV.x - 0.75) / 0.19;
		float wave = UV.y * 3.9 - x * 0.43;
		float footprint = fwidth(wave);
		float line = abs(fract(wave + 0.5) - 0.5);
		float veins = 1.0 - smoothstep(0.0, 0.055 + footprint, line);
		base *= 0.93 + 0.30 * veins * step(0.5, COLOR.a) * (1.0 - smoothstep(0.01, 0.18, footprint)) * (1.0 - 0.75 * x);
	}
	// Blend toward the light field of a whole spray when individual leaves
	// approach pixel size. Share a normal across neighbouring leaves.
	float cluster = 0.0;
	if (oak) {
		cluster = smoothstep(95.0, 310.0, length(to)) * 0.79;
		vec3 flow = texture(noise_tex, world.xz * 0.007 + world.y * 0.004).rgb;
		vec3 canopy = normalize(vec3(flow.r - 0.5, 0.36, flow.g - 0.5));
		float pocket = smoothstep(0.27, 0.70, flow.g * 0.68 + flow.b * 0.32);
		// Broad pools of skylight cross the upper boughs.
		float light = smoothstep(0.33, 0.66, texture(noise_tex, world.xy * 0.005 + world.z * 0.001).r);
		vec3 facing = mat3(VIEW_MATRIX) * canopy;
		NORMAL = normalize(mix(NORMAL, facing, cluster) + VIEW * 0.06);
		base = mix(base, vec3(0.13, 0.245, 0.039) * (0.4 + flow.b), cluster * 0.78);
		base *= mix(vec3(1.0), mix(vec3(0.21, 0.35, 0.48), vec3(1.09, 1.04, 0.93), pocket), cluster * 1.25);
		base *= mix(vec3(1.0), mix(vec3(0.43, 0.65, 0.86), vec3(1.82, 1.39, 0.84), light), cluster);
	}
	ALBEDO = base * (1.0 - air);
	if (oak) {
		float edge = pow(max(0.0, 1.0 - abs(dot(VIEW, NORMAL))), 3.0);
		// Exposed eastern boughs transmit warm light at the crown edge.
		float east = dot(world.xz - vec2(-220.0, -265.0), vec2(0.77, -0.638));
		float rim = smoothstep(48.0, 151.0, east + 0.28 * (world.y - 262.0));
		ALBEDO += vec3(0.30, 0.17, 0.028) * rim * cluster * COLOR.a * (1.0 - air);
		ALBEDO += vec3(0.13, 0.074, 0.012) * (1.0 - cluster) * edge * COLOR.a * (1.0 - air);
	}
	ROUGHNESS = 0.55 + detail.b * 0.2;
	SPECULAR = 0.35 * (1.0 - cluster) * (1.0 - air);
	BACKLIGHT = base * vec3(1.1, 1.0, 0.5) * COLOR.a * (1.0 - air);
	EMISSION = mix(haze * 0.54, sunward * 1.15, toward) * air;
}
