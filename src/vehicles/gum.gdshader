shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool mineral = false;
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	// Sample in centimetres so the tiny pores and damp spots follow the wad.
	vec2 p = local_pos.xz + local_pos.y * vec2(0.27, -0.19);
	vec3 flecks = texture(grain, p * 0.65).rgb;
	vec3 pores = texture(grain, p * 2.8).rgb;
	float film = texture(grain, p * 0.19 + flecks.rg * 0.009).g;
	float wet = smoothstep(0.53, 0.69, film + (flecks.b - 0.5) * 0.16);
	float thin = 1.0 - smoothstep(0.008, 0.074, local_pos.y);
	float dust = thin * smoothstep(0.32, 0.68, flecks.g);
	wet *= 1.0 - thin;
	vec3 rose = COLOR.rgb * (0.67 + 0.41 * flecks.r + 0.22 * pores.b);
	ALBEDO = mix(rose, vec3(0.27, 0.115, 0.052), dust * 0.72);
	float contact = smoothstep(-0.015, 0.068, local_pos.y + 0.023 * (flecks.b - 0.5));
	ALBEDO *= mix(0.52, 1.0, contact);
	AO = mix(0.6, 1.0, contact);
	ROUGHNESS = mix(0.82 + 0.1 * flecks.g, 0.32, wet);
	SPECULAR = mix(0.16, 0.62, wet);
	// Perturb in the local tangent plane without a UV seam at the polar centre.
	vec3 grain_dir = mat3(VIEW_MATRIX * MODEL_MATRIX) * vec3(pores.r - 0.5, 0.0, pores.g - 0.5);
	NORMAL = normalize(NORMAL + (grain_dir - NORMAL * dot(grain_dir, NORMAL)) * (0.30 - 0.25 * wet));
	BACKLIGHT = vec3(0.09, 0.026, 0.018) * contact * thin * (1.0 - dust);
	EMISSION = rose * vec3(0.23, 0.20, 0.13) * contact;
	SSS_STRENGTH = 0.018;
	SSS_TRANSMITTANCE_COLOR = vec4(0.21, 0.05, 0.03, 1.0);
	SSS_TRANSMITTANCE_DEPTH = 0.04;
	if (mineral) {
		vec3 sand = texture(grain, p * 5.4).rgb;
		ALBEDO = COLOR.rgb * vec3(0.85, 1.03, 1.24) * (0.4 + sand.r + 0.25 * flecks.b);
		ROUGHNESS = 0.59 + 0.36 * sand.g;
		SPECULAR = 0.23;
		BACKLIGHT = vec3(0.0);
		EMISSION = ALBEDO * 0.07;
		SSS_STRENGTH = 0.0;
		SSS_TRANSMITTANCE_COLOR = vec4(0.0);
	}
}
