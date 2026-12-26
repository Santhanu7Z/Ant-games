shader_type spatial;
// Fungus comb and lit windows: soft light that breathes slowly.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float energy = 2.2;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float n = texture(noise_tex, world.xy * 0.2 + world.z * 0.17).g;
	ALBEDO = c * 0.6;
	ROUGHNESS = 0.8;
	EMISSION = c * energy * (0.55 + 0.6 * n) * (0.9 + 0.1 * sin(TIME * 0.8 + world.x * 1.7 + world.y));
}
