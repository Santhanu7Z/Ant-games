shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 paper_pos;

void vertex() {
	paper_pos = VERTEX;
}

void fragment() {
	vec2 p = paper_pos.xz + paper_pos.y * vec2(0.36, 0.21);
	vec3 fibres = texture(grain, p * vec2(2.0, 7.5)).rgb;
	// The exposed aluminium has a cool, nearly neutral tint.
	float silver = smoothstep(0.27, 0.43, COLOR.b);
	vec3 ink = COLOR.rgb * (0.62 + 0.5 * fibres.g);
	ALBEDO = mix(ink, vec3(0.42, 0.5, 0.58), silver);
	METALLIC = silver * 0.88;
	ROUGHNESS = mix(0.63, 0.22, silver) + (fibres.r - 0.5) * 0.23;
	SPECULAR = 0.37;
	NORMAL = normalize(NORMAL + vec3(fibres.rg - 0.5, 0.0) * 0.36);
}
