shader_type sky;
// Low sun: peach haze at the horizon, violet then blue above, painted clouds lit from below.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.27, 0.40, 0.74);
uniform vec3 mid : source_color = vec3(0.60, 0.62, 0.86);
uniform vec3 haze : source_color = vec3(0.98, 0.72, 0.56);
uniform vec3 sun_tint : source_color = vec3(1.0, 0.70, 0.36);
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	float toward = max(dot(d, LIGHT0_DIRECTION), 0.0);
	vec3 c = mix(haze, mid, smoothstep(0.0, 0.30, h));
	c = mix(c, top, smoothstep(0.18, 0.85, h));
	c = mix(c, haze * 1.05, pow(toward, 3.0) * 0.45 * (1.0 - h));
	if (!AT_CUBEMAP_PASS && h > 0.02) {
		vec2 uv = d.xz / (h + 0.22) * 0.10;
		vec3 n = texture(noise_tex, uv + TIME * 0.0006).rgb;
		float f = n.r * 0.62 + n.g * 0.28 + n.b * 0.10;
		float cloud = smoothstep(0.52, 0.70, f) * smoothstep(0.02, 0.2, h);
		vec3 lit = mix(vec3(0.93, 0.90, 0.88), vec3(1.25, 1.02, 0.76), clamp(toward * 0.7 + smoothstep(0.75, 0.55, f) * 0.5, 0.0, 1.0));
		c = mix(c, lit, cloud * 0.75);
	}
	c += sun_tint * (pow(toward, 40.0) * 0.35 + pow(toward, 400.0) * 1.2);
	if (!AT_CUBEMAP_PASS) c += vec3(1.0, 0.86, 0.62) * smoothstep(0.9990, 0.9996, toward) * 14.0;
	c = mix(c, vec3(0.13, 0.15, 0.08), smoothstep(0.0, -0.25, d.y));
	COLOR = c * 0.8;
}
