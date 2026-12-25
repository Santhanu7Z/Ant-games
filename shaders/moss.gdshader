shader_type spatial;
// Moss cushions. World-space triplanar so mounds and ground share a grain.
uniform sampler2D moss_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_n : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying vec3 wn;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 w = pow(abs(normalize(wn)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = world * 0.36;
	vec4 m = texture(moss_tex, p.zy) * w.x + texture(moss_tex, p.xz) * w.y + texture(moss_tex, p.xy) * w.z;
	float ao = COLOR.r * COLOR.r;
	ALBEDO = m.rgb * (0.45 + 0.75 * m.a) * mix(vec3(0.42, 0.52, 0.50), vec3(1.08, 1.02, 0.86), ao);
	NORMAL_MAP = (texture(moss_n, p.zy) * w.x + texture(moss_n, p.xz) * w.y + texture(moss_n, p.xy) * w.z).rgb;
	NORMAL_MAP_DEPTH = 0.0;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	RIM = 0.5;
	RIM_TINT = 0.8;
}
