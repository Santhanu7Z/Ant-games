shader_type spatial;
render_mode cull_disabled, fog_disabled, diffuse_burley, specular_schlick_ggx;
// Garden shrubs by the fence: lit like the plants, hazed like the house and trees behind them.
uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 haze : source_color = vec3(0.72, 0.62, 0.74);
uniform vec3 sunward : source_color = vec3(1.0, 0.74, 0.50);
uniform vec3 sun_dir = vec3(0.6, 0.4, -0.7);
uniform float thickness = 0.00068;
varying vec3 world;

void vertex() {
	if (!(dot(NORMAL, NORMAL) > 0.1)) NORMAL = vec3(0.0, 1.0, 0.0);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = textureLod(noise_tex, world.xz * 0.004 + vec2(-TIME * 0.02, TIME * 0.009), 0.0).r - 0.4;
	vec3 push = vec3(gust * 1.6, sin(TIME * 2.3 + world.x * 0.7 + world.z * 0.5) * 0.12, gust) * smoothstep(5.0, 70.0, world.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world + push, 1.0)).xyz;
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
	ALBEDO = base * (1.0 - air);
	ROUGHNESS = 0.55 + detail.b * 0.2;
	SPECULAR = 0.35 * (1.0 - air);
	BACKLIGHT = base * vec3(1.1, 1.0, 0.5) * COLOR.a * (1.0 - air);
	EMISSION = mix(haze * 0.54, sunward * 1.15, toward) * air;
}
