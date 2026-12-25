shader_type spatial;
render_mode cull_back;
// Eyes and hair: colour comes from the vertices.
uniform bool hair = false;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
varying vec3 paint;

void vertex() { paint = COLOR.rgb; }

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (hair) {
		ALBEDO = paint;
		ROUGHNESS = 0.55;
		SPECULAR = 0.3;
		BACKLIGHT = paint * 1.6;
	} else {
		// A dark lens with depth: a warm ring glints inside, under a wet surface.
		float ring = smoothstep(0.35, 0.72, facing) * smoothstep(0.98, 0.78, facing);
		ALBEDO = paint + vec3(0.16, 0.045, 0.008) * ring;
		ROUGHNESS = 0.06;
		SPECULAR = 0.7;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.03;
		EMISSION = vec3(0.09, 0.022, 0.003) * ring;
	}
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.86, 0.7), flash * 0.7);
}
