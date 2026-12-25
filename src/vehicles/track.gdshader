shader_type spatial;
// Trodden earth. Vertex colour: r mud, g dust, b wheel rut, a verge.
render_mode diffuse_burley;
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 big = texture(noise, UV * vec2(0.23, 0.25)).rg;
	float fine = texture(noise, UV * 1.7).r;
	float mud = smoothstep(0.35, 0.65, COLOR.r + (big.r - 0.5) * 0.5 + (fine - 0.5) * 0.25);
	float dust = smoothstep(0.30, 0.75, COLOR.g + (big.g - 0.5) * 0.5 + (fine - 0.5) * 0.35);
	float rut = smoothstep(0.25, 0.8, COLOR.b + (fine - 0.5) * 0.4);
	float verge = smoothstep(0.35, 0.65, COLOR.a + (fine - 0.5) * 0.5 + (big.r - 0.5) * 0.3);
	vec3 trodden = texture(dirt, UV).rgb;
	vec3 loose = texture(earth, UV * 1.35).rgb * 1.25;
	vec3 c = mix(trodden, loose, clamp(verge * 0.8 + (1.0 - rut) * 0.25 * big.g, 0.0, 1.0));
	c *= mix(vec3(1.0), vec3(1.16, 1.05, 0.92), rut * 0.7);
	c = mix(c, vec3(0.60, 0.40, 0.22) * (0.75 + fine * 0.5), dust * 0.62);
	c = mix(c, c * vec3(0.30, 0.24, 0.20), mud * 0.9);
	ALBEDO = c * (0.84 + big.g * 0.32);
	vec3 n = mix(texture(dirt_n, UV).rgb, texture(earth_n, UV * 1.35).rgb, verge * 0.8);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = mix(1.0, 0.45, max(dust, rut * 0.5)) * mix(1.0, 0.6, mud);
	float puddle = mud * smoothstep(0.50, 0.62, big.r);
	ROUGHNESS = mix(mix(0.92, 0.80, rut), mix(0.42, 0.10, puddle), mud);
	SPECULAR = mix(0.25, 0.6, mud);
}
