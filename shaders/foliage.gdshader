shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Leaves, stems and petals. COLOR.rgb is painted colour (sRGB), COLOR.a is how much sun shines through.
// Stems and moss hairs share single atlas texels. Zero UV gradients produced invalid anisotropic samples on llvmpipe.
uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float wind = 1.0;
// World XZ, contact radius, signed spring force. The empty path adds no sway.
uniform vec4 brushes[8];
uniform float brush_y[8];
uniform vec4 brush_bounds; // min XZ, max XZ
uniform int brush_count = 0;
varying vec3 world;
varying float shade;

vec3 brush_offset(vec3 point, float h) {
	vec2 bend = vec2(0.0);
	for (int i = 0; i < brush_count; i++) {
		vec4 hit = brushes[i];
		vec2 delta = point.xz - hit.xy;
		float d2 = dot(delta, delta);
		if (d2 >= hit.z * hit.z) continue;
		float reach = 1.0 - smoothstep(1.2, 2.8, abs(point.y - brush_y[i]));
		float falloff = 1.0 - smoothstep(0.0, hit.z * hit.z, d2);
		bend += delta * inversesqrt(d2 + 0.0064) * (falloff * reach * hit.w);
	}
	// Saturate overlapping pushes, then lower the tip along a circular arc.
	// Lateral travel stays below 0.8 h, leaving at least 0.6 h upright.
	vec2 lateral = bend * (0.8 * inversesqrt(0.55 + dot(bend, bend)));
	float drop = sqrt(max(0.36, 1.0 - dot(lateral, lateral))) - 1.0;
	float arm = min(h, 1.0) + (1.0 - exp(-max(h - 1.0, 0.0)));
	return vec3(lateral.x, drop, lateral.y) * arm;
}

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
	if (brush_count > 0 && h > 0.0) {
		// Blades part individually near the ground. Tall crowns follow the
		// stalk as a unit rather than stretching each leaflet independently.
		vec3 contact = vec3(world.x, origin.y, world.z);
		contact.xz = mix(world.xz, origin.xz, smoothstep(0.6, 2.6, h) * 0.9);
		if (all(greaterThanEqual(contact.xz, brush_bounds.xy)) && all(lessThanEqual(contact.xz, brush_bounds.zw))) {
			push += brush_offset(contact, h);
		}
	}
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
