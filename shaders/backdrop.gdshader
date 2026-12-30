shader_type spatial;
render_mode cull_disabled, fog_disabled, shadows_disabled, specular_disabled;
// House, fence and trees at true size and distance. They mix their own haze, because the
// yard's fog is tuned for a world of centimetres and would swallow them.
uniform vec3 haze : source_color = vec3(0.72, 0.62, 0.74);
uniform vec3 sunward : source_color = vec3(1.0, 0.74, 0.50);
uniform vec3 sun_dir = vec3(0.6, 0.4, -0.7);
uniform float thickness = 0.00068;
uniform float lit = 0.0;
uniform float dapple = 0.0; // soft shade of trees outside the picture
uniform float paved = 0.0; // slab size in units; 0 for none
uniform vec3 plain : source_color = vec3(1.0);
uniform sampler2D leaves : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float leafy = 0.0; // 1 breaks a crown's outline and surface into leaves
uniform float lawn = 0.0; // mown grass of the gardens next door
varying vec3 world;
varying vec3 wn;
void vertex() {
	if (!(dot(NORMAL, NORMAL) > 0.1)) NORMAL = vec3(0.0, 1.0, 0.0); wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 to = world - CAMERA_POSITION_WORLD;
	float far = length(to);
	float air = 1.0 - exp(-far * 1.18 * thickness * (1.0 + 1.9 * exp(-max(world.y, 0.0) / 75.0)));
	// Losing contrast through the extra air beyond the main garden.
	air = mix(air, 1.0, 0.74 * smoothstep(330.0, 505.0, far));
	float toward = pow(max(dot(normalize(to), normalize(sun_dir)), 0.0), 5.0);
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * plain;
	if (paved > 0.0) {
		// Real slabs: uneven tone, stained faces, dark mossy joints.
		vec2 cell = world.xz / paved;
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		vec2 id = floor(cell);
		vec2 e = 0.5 - abs(fract(cell) - 0.5);
		float tone = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5);
		float stain = texture(leaves, world.xz * 0.0031).a * 0.6 + texture(leaves, world.zx * 0.017).a * 0.4;
		base *= (0.74 + 0.42 * tone) * (0.62 + 0.72 * stain);
		float joint = smoothstep(0.045, 0.018, min(e.x, e.y));
		base = mix(base, vec3(0.075, 0.085, 0.035), joint * 0.85);
	}
	if (lawn > 0.0) {
		vec3 n0 = texture(noise_tex, world.xz * 0.0011).rgb;
		vec3 n1 = texture(noise_tex, world.zx * 0.0093).rgb;
		float blades = texture(leaves, world.xz * 0.013).a;
		float mown = smoothstep(-0.25, 0.25, sin(world.x * 0.105 + n0.b * 2.0));
		base *= mix(vec3(0.62, 0.80, 0.70), vec3(1.25, 1.10, 0.72), n0.r) * (0.70 + 0.45 * n1.g) * (0.72 + 0.5 * blades) * mix(0.88, 1.08, mown);
		// Flower beds and worn earth break the green.
		base = mix(base, vec3(0.16, 0.10, 0.055), smoothstep(0.66, 0.74, n0.g * 0.75 + n1.r * 0.25) * 0.8);
	}
	if (dapple > 0.0) {
		vec2 q = vec2(world.x + world.z * 0.4 + world.y * 0.5, world.y) * 0.00042;
		float cast = texture(noise_tex, q).r * 0.65 + texture(noise_tex, q * 2.7 + 0.4).g * 0.35;
		base *= mix(0.58, 1.25, smoothstep(0.40, 0.60, cast));
	}
	if (leafy > 0.0) {
		vec3 k = pow(abs(normalize(wn)), vec3(3.0));
		k /= k.x + k.y + k.z;
		vec3 q = world * 0.0045;
		float h = texture(leaves, q.zy).a * k.x + texture(leaves, q.xz).a * k.y + texture(leaves, q.xy).a * k.z;
		float big = texture(leaves, q.xy * 0.23 + q.z * 0.23).a;
		h = clamp((h - 0.15) * 1.5, 0.0, 1.0);
		if (abs(dot(normalize(wn), normalize(to))) < 0.50 - 0.55 * h * (0.6 + 0.8 * big)) discard;
		base *= 0.35 + 1.25 * h;
	}
	ALBEDO = base * (1.0 - air);
	ROUGHNESS = 1.0;
	EMISSION = mix(haze * 0.54, sunward * 1.15, toward) * air + base * lit * (1.0 - air * 0.6);
}
