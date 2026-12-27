shader_type spatial;
render_mode cull_back;
// Eyes and hair: colour comes from the vertices.
uniform bool hair = false;
uniform float dull : hint_range(0.0, 1.0) = 0.0; // clouded over in death
uniform float dead_dark : hint_range(0.0, 1.0) = 0.0; // 1: the dead eye stays near black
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
		EMISSION += vec3(1.0, 0.97, 0.9) * glint * 0.9;
		ROUGHNESS = mix(0.32, 0.5, dull);  // soft body, so no hard horizon line; the coat is sharp
		SPECULAR = mix(0.45, 0.35, dull);
		CLEARCOAT = 0.6 * (1.0 - 0.6 * dull);
		CLEARCOAT_ROUGHNESS = mix(0.03, 0.2, dull);
		// In death the light inside goes out under a thin film; the ball stays dark and wet.
		float film = 0.35 + 0.65 * smoothstep(0.25, 0.95, facing);
		ALBEDO = mix(ALBEDO, ALBEDO * 0.45 + vec3(0.050, 0.054, 0.052) * film, dull * step(0.004, max(paint.r, max(paint.g, paint.b))));
		EMISSION *= 1.0 - dull * 0.55;
		ALBEDO = mix(ALBEDO, vec3(0.008, 0.012, 0.011) + vec3(0.020, 0.024, 0.026) * film, dull * dead_dark);
		EMISSION *= 1.0 - dull * dead_dark * 0.85;
		// Still wet: a near-black bead that keeps one crisp glint of sky.
		ROUGHNESS = mix(ROUGHNESS, 0.12, dull * dead_dark);
		SPECULAR = mix(SPECULAR, 0.5, dull * dead_dark);
		CLEARCOAT = mix(CLEARCOAT, 0.8, dull * dead_dark);
		CLEARCOAT_ROUGHNESS = mix(CLEARCOAT_ROUGHNESS, 0.05, dull * dead_dark);
		EMISSION += vec3(1.0, 0.97, 0.9) * glint * 0.7 * dull * dead_dark;
	}
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.86, 0.7), flash * 0.7);
}
