shader_type spatial;
render_mode cull_back;
// Eyes and hair: colour comes from the vertices.
uniform bool hair = false;
uniform float dull : hint_range(0.0, 1.0) = 0.0; // clouded over in death
uniform float flash : hint_range(0.0, 1.0) = 0.0;
varying vec3 paint;

void vertex() {
	paint = COLOR.rgb;
	if (hair) {
		// Never thinner than about a pixel, or it breaks into dots.
		float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		VERTEX += NORMAL * clamp(away * 0.0008 - 0.003, 0.0, 0.007);
	}
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (hair) {
		ALBEDO = paint;
		ROUGHNESS = 0.55;
		SPECULAR = 0.3;
		BACKLIGHT = paint * 0.7;
	} else {
		// A dark lens with depth: a warm ring glints inside, under a wet surface.
		// Light enters at the top and gathers on the far, lower side, as in a drop.
		vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		float pool = smoothstep(0.15, -0.75, dot(NORMAL, up)) * smoothstep(0.1, 0.6, facing);
		float depth = mix(0.25, 1.0, smoothstep(0.1, 0.85, facing));
		ALBEDO = paint * depth * (0.55 + 0.75 * pool);
		EMISSION = paint * 0.30 * pool;
		// One small hard window of sky, broken by the horizon.
		vec3 bounce = reflect(-VIEW, NORMAL);
		vec3 spot = normalize(up * 0.75 + vec3(-0.42, 0.0, 0.55));
		float glint = smoothstep(0.970, 0.982, dot(bounce, spot));
		EMISSION += vec3(1.0, 0.97, 0.9) * glint * 0.9 * (1.0 - dull);
		ROUGHNESS = mix(0.32, 0.6, dull);  // soft body, so no hard horizon line; the coat is sharp
		SPECULAR = mix(0.45, 0.25, dull);
		CLEARCOAT = 0.6 * (1.0 - dull);
		CLEARCOAT_ROUGHNESS = 0.03;
		ALBEDO = mix(ALBEDO, vec3(0.20, 0.185, 0.165), dull * 0.88);
		EMISSION *= 1.0 - dull * 0.9;
	}
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.86, 0.7), flash * 0.7);
}
