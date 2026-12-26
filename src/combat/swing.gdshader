shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Ribbon behind the staff: a bright leading edge that thins to nothing.
uniform float sweep = 0.0;
uniform float power = 0.6;

void fragment() {
	float behind = sweep - UV.x;
	float tail = step(0.0, behind) * exp(-behind * 4.5);
	float rim = smoothstep(0.0, 0.85, UV.y) * smoothstep(1.0, 0.92, UV.y);
	float ends = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.9, UV.x);
	ALBEDO = mix(vec3(1.0, 0.62, 0.25), vec3(1.0, 0.95, 0.8), rim);
	ALPHA = tail * rim * ends * 0.45 * power * clamp(1.6 - sweep, 0.0, 1.0);
}
