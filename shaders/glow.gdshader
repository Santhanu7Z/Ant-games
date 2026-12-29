shader_type spatial;
// Fungus comb and lit windows: soft light that breathes slowly.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool cap = false;
uniform float energy = 2.2;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float n = texture(noise_tex, world.xy * 0.2 + world.z * 0.17).g;
	if (cap) {
		float pores = texture(noise_tex, world.xz * 3.6 + world.y).b;
		float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
		c *= 0.56 + 0.66 * pores;
		c += rim * vec3(0.12, 0.17, 0.14);
	}
	// Scatter a little of the direct light under the waxy caps. Keep the
	// emission of windows and lanterns sharp.
	SSS_STRENGTH = cap ? 0.085 : 0.0;
	ALBEDO = c * 0.6;
	ROUGHNESS = 0.8;
	EMISSION = c * energy * (0.55 + 0.6 * n) * (0.9 + 0.1 * sin(TIME * 0.8 + world.x * 1.7 + world.y));
}
