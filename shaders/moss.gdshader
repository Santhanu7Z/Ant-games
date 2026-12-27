shader_type spatial;
// Moss cushions. World-space triplanar so mounds and ground share a grain.
uniform sampler2D moss_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world;
varying vec3 wn;
void vertex() {
	if (!(dot(NORMAL, NORMAL) > 0.1)) NORMAL = vec3(0.0, 1.0, 0.0);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 w = pow(abs(normalize(wn)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = world * 0.36;
	vec4 m = texture(moss_tex, p.zy) * w.x + texture(moss_tex, p.xz) * w.y + texture(moss_tex, p.xy) * w.z;
	// Finer leaves show up close, where the broad grain would blur.
	float close = smoothstep(9.0, 2.0, length(world - CAMERA_POSITION_WORLD));
	vec3 q = world * 1.9;
	vec4 f = texture(moss_tex, q.zy) * w.x + texture(moss_tex, q.xz) * w.y + texture(moss_tex, q.xy) * w.z;
	m = mix(m, vec4(sqrt(m.rgb * f.rgb), f.a), close * 0.65);
	float ao = COLOR.r * COLOR.r;
	ALBEDO = m.rgb * (0.45 + 0.75 * m.a) * mix(vec3(0.42, 0.52, 0.50), vec3(0.86, 0.90, 0.70), ao);
	ROUGHNESS = 0.95;
	SPECULAR = 0.02;
	// No rim: looking into a low sun it turned every flat cushion near white.
	RIM = 0.0;
	RIM_TINT = 0.8;
}
