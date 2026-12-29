shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Leaves, stems and petals. COLOR.rgb is painted colour (sRGB), COLOR.a is how much sun shines through.
// Stems and moss hairs share single atlas texels. Zero UV gradients produced invalid anisotropic samples on llvmpipe.
uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float wind = 1.0;
varying vec3 world;
varying float shade;

void vertex() {
	if (!(dot(NORMAL, NORMAL) > 0.1)) NORMAL = vec3(0.0, 1.0, 0.0);
	vec3 origin = MODEL_MATRIX[3].xyz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(world.y - origin.y, 0.0);
	// One slow gust crosses the yard; each plant adds its own flutter.
	float gust = textureLod(noise_tex, world.xz * 0.011 + vec2(-TIME * 0.021, TIME * 0.009), 0.0).r;
	float phase = origin.x * 1.7 + origin.z * 2.3;
	vec2 sway = vec2(0.85, 0.5) * (gust - 0.36) * 0.20 + vec2(sin(TIME * 1.6 + phase), cos(TIME * 1.25 + phase * 1.3)) * 0.018;
	vec3 push = vec3(sway.x, 0.0, sway.y) * wind * min(h * h * 0.30, h * 0.8);
	push.y = -dot(push.xz, push.xz) * 0.25 / max(h, 0.3);
	push.y += sin(TIME * 3.1 + world.x * 2.1 + world.z * 1.7) * 0.006 * h * wind;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world + push, 1.0)).xyz;
	// Moss hairs take the light of the cushion they stand on.
	if (abs(COLOR.a - 0.8) < 0.012 && UV.x > 0.97) NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
	shade = mix(0.42, 1.0, smoothstep(-0.05, 1.5, world.y));
	if (abs(COLOR.a - 0.8) < 0.012 && UV.x > 0.97) shade = max(shade, 0.9);
	// The nap of a moss cushion shares the cushion's own light.
	if (COLOR.a > 0.705 && COLOR.a < 0.735 && UV.x > 0.97) { NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.8)); shade = 1.15; }
	if (COLOR.a > 0.61 && COLOR.a < 0.66) shade = 1.0;  // loose shavings are not in the plants' own shade
}

void fragment() {
	// Two-sided shoots would light their backs from below; keep moss lit from the sky.
	if (!FRONT_FACING && COLOR.a > 0.705 && COLOR.a < 0.735 && UV.x > 0.97) NORMAL = -NORMAL;
	vec3 detail = texture(leaf_tex, UV).rgb;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float broad = texture(noise_tex, world.xz * 0.023).r;
	base *= mix(vec3(0.80, 0.90, 0.90), vec3(1.16, 1.06, 0.84), broad);
	base *= 0.92 + 0.12 * detail.b;
	base = mix(base * 0.88, base * 1.75 + vec3(0.03, 0.045, 0.01), detail.r * 0.6 + detail.g * 0.30);
	// Moss tips keep their yellow-green in the shade instead of taking the sky's grey.
	if (COLOR.a > 0.705 && COLOR.a < 0.735 && UV.x > 0.97) base *= vec3(1.12, 1.16, 0.55);
	ALBEDO = base * shade;
	ROUGHNESS = 0.58 + detail.b * 0.2;
	SPECULAR = 0.3;
	float through = COLOR.a * shade * (1.0 - detail.r * 0.5);
	BACKLIGHT = base * vec3(1.15, 1.0, 0.45) * through * 1.25;
	if (COLOR.a > 0.93 && COLOR.a < 0.97) {
		// Thin petals scatter light sideways too, so they never go grey from below.
		BACKLIGHT = base * vec3(1.05, 0.92, 0.74) * shade * 1.25;
		EMISSION = base * vec3(1.0, 0.80, 0.56) * 0.20 * shade;
	}
}
