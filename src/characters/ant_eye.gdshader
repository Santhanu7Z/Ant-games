shader_type spatial;
// Eyes are drawn in the shader: UV is the arc distance from the gaze axis, COLOR the iris colour.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 white : source_color = vec4(0.86, 0.79, 0.67, 1.0);
instance uniform float iris_size = 0.0405;
uniform float pupil = 0.60;
uniform bool angry_glow = false;

void fragment() {
	float r = length(UV);
	float a = atan(UV.y, UV.x);
	float t = r / iris_size;
	float w = fwidth(r) / iris_size + 0.03;
	float ray = 0.5 + 0.5 * sin(a * 17.0 + sin(a * 5.0) * 2.0);
	// Deep at the top, glowing towards the lower rim, as if light pools in the iris.
	float pool = smoothstep(0.9, -1.0, UV.y / iris_size);
	vec3 iris = COLOR.rgb * mix(0.45, 1.75, pool) * (0.88 + 0.24 * ray * t);
	iris = mix(iris, COLOR.rgb * 0.22, smoothstep(0.80, 0.98, t));
	iris = mix(vec3(0.006, 0.004, 0.004), iris, smoothstep(pupil - w, pupil + w, t));
	vec3 ball = white.rgb * (1.0 - 0.32 * smoothstep(0.03, 0.10, r)) * mix(0.80, 1.0, smoothstep(0.055, 0.0, UV.y));
	vec3 col = mix(iris, ball, smoothstep(1.0 - w, 1.0 + w, t));
	// Two painted catch-lights keep the gaze alive in shade.
	float h1 = length((UV - vec2(-0.013, 0.015)) * vec2(1.0, 0.85)) / 0.0085;
	float h2 = length(UV - vec2(0.013, -0.015)) / 0.0042;
	float shine = smoothstep(1.15, 0.8, h1) + 0.45 * smoothstep(1.2, 0.7, h2);
	ALBEDO = mix(col, vec3(1.0, 0.97, 0.9), clamp(shine, 0.0, 1.0));
	EMISSION = vec3(1.0, 0.95, 0.85) * shine * 0.45 + iris * (1.0 - smoothstep(0.95, 1.05, t)) * 0.12;
	ROUGHNESS = 0.16;
	SPECULAR = 0.55;
}
