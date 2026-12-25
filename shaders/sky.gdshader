shader_type sky;
// Late sun: gold at the horizon, clear blue above, tall painted clouds with lit edges and mauve bellies.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.10, 0.27, 0.66);
uniform vec3 mid : source_color = vec3(0.32, 0.55, 0.88);
uniform vec3 haze : source_color = vec3(0.92, 0.70, 0.58);
uniform vec3 gold : source_color = vec3(1.0, 0.74, 0.40);
float density(vec2 uv, float h) {
	vec3 n = texture(noise_tex, uv).rgb;
	vec3 m = texture(noise_tex, uv * 3.1 + 0.37).rgb;
	vec3 f = texture(noise_tex, uv * 8.3 + 0.71).rgb;
	return n.r * 0.62 + (m.r - 0.5) * 0.34 + (f.r - 0.5) * 0.16 + 0.05 * smoothstep(0.5, 0.05, h);
}
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	float toward = max(dot(d, LIGHT0_DIRECTION), 0.0);
	vec3 c = mix(haze, mid, smoothstep(-0.02, 0.17, h));
	c = mix(c, top, smoothstep(0.16, 0.70, h));
	c = mix(c, gold, pow(toward, 11.0) * 0.70 * (1.0 - h * 0.8));
	c = mix(c, gold, smoothstep(0.12, 0.0, h) * 0.45);
	if (!AT_CUBEMAP_PASS && h > 0.01) {
		vec2 uv = d.xz / (h + 0.42) * 0.115 + vec2(0.13 + TIME * 0.0006, 0.42);
		vec2 step_ = normalize(LIGHT0_DIRECTION.xz) * 0.022;
		float a = density(uv, h);
		float ahead = density(uv + step_, h);
		float cloud = smoothstep(0.37, 0.455, a) * smoothstep(0.02, 0.12, h);
		float lit = clamp(0.55 + (a - ahead) * 7.0 - smoothstep(0.40, 0.60, a) * 0.45, 0.0, 1.0);
		vec3 belly = mix(vec3(0.46, 0.46, 0.70), vec3(0.86, 0.60, 0.56), toward * toward);
		vec3 edge = mix(vec3(1.0, 0.88, 0.78), vec3(1.5, 1.02, 0.60), pow(toward, 3.0));
		c = mix(c, mix(belly, edge, lit), cloud * 0.92);
	}
	c += gold * (pow(toward, 40.0) * 0.16 + pow(toward, 300.0) * 0.8);
	if (!AT_CUBEMAP_PASS) c += vec3(1.0, 0.82, 0.52) * smoothstep(0.9988, 0.9995, toward) * 12.0;
	c = mix(c, vec3(0.42, 0.36, 0.52), smoothstep(0.02, -0.10, d.y));
	COLOR = c;
}
