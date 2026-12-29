shader_type spatial;
render_mode specular_schlick_ggx;
// A water lens magnifies the veins beneath it. Screen sampling is bounded
// by the projected height above the leaf, even for a grazing ray.
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
void fragment() {
	vec3 local_eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 local_n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 bent = refract(-local_eye, local_n, 0.75);
	float h = max(0.0, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y + 0.042);
	vec3 towards_pad = bent * min(h / max(-bent.y, 0.3), 0.10);
	vec4 q = PROJECTION_MATRIX * vec4(VERTEX + mat3(VIEW_MATRIX) * towards_pad, 1.0);
	vec2 uv = q.xy / max(q.w, 0.001) * 0.5 + 0.5;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = texture(scene, uv).rgb * (1.12 - 0.74 * rim);
	ALBEDO = vec3(0.028, 0.042, 0.038);
	ROUGHNESS = 0.095;
	SPECULAR = 0.35;
	ALPHA = 1.0;
}
