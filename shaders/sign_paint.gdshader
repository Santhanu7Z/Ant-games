shader_type spatial;
// Milk paint rubbed into the cut grain. Use the full line's coordinates so the
// same grain runs through neighbouring letters and the edges keep their depth.
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec2 board;
varying float face;
void vertex() {
	// Let the brush baseline wander a fraction of a millimetre.
	VERTEX.y += 0.009 * sin(VERTEX.x * 20.0 + MODEL_MATRIX[3].y * 5.0);
	VERTEX.x += 0.006 * sin(VERTEX.y * 33.0 + VERTEX.x * 17.0);
	board = VERTEX.xy + MODEL_MATRIX[3].xy;
	face = max(NORMAL.z, 0.0);
}
void fragment() {
	float grain = texture(wood, board * vec2(0.9, 1.6)).r;
	float fleck = texture(noise_tex, board * vec2(1.1, 4.0)).g;
	float dry = smoothstep(0.52, 0.74, fleck * 0.65 + (1.0 - grain) * 0.35);
	vec3 chalk = vec3(0.89, 0.735, 0.445) * (0.89 + grain * 0.22);
	vec3 cut = vec3(0.32, 0.135, 0.049) * (0.7 + grain * 0.6);
	ALBEDO = mix(cut, chalk, smoothstep(0.15, 0.90, face) * (1.0 - dry * 0.84));
	ROUGHNESS = 0.84 + 0.11 * dry;
	SPECULAR = 0.21;
}
