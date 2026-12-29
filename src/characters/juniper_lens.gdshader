shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx;

// Polished resin. Preserve the brow beneath the dome and catch the sky
// on the curved shoulder without putting the rest of the ant in the alpha pass.
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float sky = smoothstep(0.1, 0.8, (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y);
	ALBEDO = vec3(0.085, 0.24, 0.26);
	ROUGHNESS = 0.18;
	SPECULAR = 0.42;
	EMISSION = vec3(0.09, 0.16, 0.21) * (sky + edge);
	ALPHA = 0.055 + 0.105 * sky + 0.64 * edge;
}
