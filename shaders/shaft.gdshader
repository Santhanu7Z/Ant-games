shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// One beam of evening sun. The quad turns about its own axis to face the camera.
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.40);
uniform float strength = 0.16;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying float near_fade;
varying float elevation;
void vertex() {
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - centre));
	vec3 at = centre + MODEL_MATRIX[1].xyz * VERTEX.y + side * VERTEX.x * length(MODEL_MATRIX[0].xyz);
	elevation = at.y;
	// Feather oblique shafts when seen from above the ground mist.
	near_fade = smoothstep(1.5, 5.0, distance(at, CAMERA_POSITION_WORLD)) * (1.0 - 0.68 * smoothstep(2.5, 3.5, CAMERA_POSITION_WORLD.y));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float streak = texture(noise_tex, vec2(UV.x * 0.22 + TIME * 0.004, TIME * 0.002)).r;
	float body = pow(max(1.0 - x * x, 0.0), 2.0) * (0.35 + 1.3 * smoothstep(0.30, 0.75, streak));
	float run = smoothstep(0.0, 0.30, UV.y) * smoothstep(1.0, 0.72, UV.y);
	ALBEDO = tint * strength * body * run * near_fade * smoothstep(0.04, 0.85, elevation);
}
