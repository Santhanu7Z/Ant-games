shader_type sky;
// Low sun: peach haze at the horizon, mauve then clear blue above, painted clouds lit from one side.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.16, 0.34, 0.66);
uniform vec3 mid : source_color = vec3(0.42, 0.54, 0.80);
uniform vec3 haze : source_color = vec3(0.80, 0.62, 0.62);
uniform vec3 sun_tint : source_color = vec3(1.0, 0.66, 0.30);
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	float toward = max(dot(d, LIGHT0_DIRECTION), 0.0);
	vec3 c = mix(haze, mid, smoothstep(0.0, 0.34, h));
	c = mix(c, top, smoothstep(0.20, 0.80, h));
	c = mix(c, vec3(0.95, 0.62, 0.36), pow(toward, 4.0) * 0.55 * (1.0 - h));
	if (!AT_CUBEMAP_PASS && h > 0.01) {
		vec2 uv = d.xz / (h + 0.30) * 0.055;
		vec2 drift = vec2(TIME * 0.0005, 0.0);
		vec3 n = texture(noise_tex, uv + drift).rgb;
		vec3 m = texture(noise_tex, uv * 2.7 + drift * 2.0 + 0.3).rgb;
		float f = n.r * 0.60 + m.r * 0.28 + m.g * 0.12;
		// Compare density toward the sun for a lit side and a shaded belly.
		float g = texture(noise_tex, uv + drift + LIGHT0_DIRECTION.xz * 0.012).r * 0.60 + m.r * 0.28 + m.g * 0.12;
		float cloud = smoothstep(0.53, 0.66, f) * smoothstep(0.03, 0.22, h);
		float lit = clamp(0.45 + (f - g) * 9.0 + toward * 0.35, 0.0, 1.0);
		c = mix(c, mix(vec3(0.42, 0.40, 0.56), vec3(1.05, 0.80, 0.60), lit), cloud * 0.85);
	}
	c += sun_tint * (pow(toward, 30.0) * 0.10 + pow(toward, 300.0) * 0.8);
	if (!AT_CUBEMAP_PASS) c += vec3(1.0, 0.82, 0.52) * smoothstep(0.9988, 0.9995, toward) * 12.0;
	c = mix(c, vec3(0.10, 0.09, 0.07), smoothstep(0.0, -0.25, d.y));
	COLOR = c;
}
