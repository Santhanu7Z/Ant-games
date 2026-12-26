shader_type spatial;
// Lips are clay; inside them a shallow cavity is faked by parallax: teeth in front, tongue, dark throat.
// UV = across, up (both -1..1 over the opening). UV2.y >= 1 marks the lips. COLOR is the lip colour.
instance uniform float gape = 0.0;
varying float lip;

void vertex() {
	lip = UV2.y;
}

void fragment() {
	if (lip > 0.9) {
		ALBEDO = COLOR.rgb * 0.78;
		ROUGHNESS = 0.45;
	} else {
		// View direction expressed in mouth units.
		vec2 ux = dFdx(UV), uy = dFdy(UV);
		vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
		vec3 a = cross(py, NORMAL), b = cross(NORMAL, px);
		float det = dot(px, a);
		vec3 T = (a * ux.x + b * uy.x) / det, B = (a * ux.y + b * uy.y) / det;
		vec2 slide = vec2(dot(T, VIEW), dot(B, VIEW));
		vec2 teeth = UV - slide * 0.010;
		vec2 tongue = UV - slide * 0.030;
		float open = smoothstep(0.08, 0.35, gape);
		vec3 col = vec3(0.012, 0.005, 0.005);
		float t = 1.0 - smoothstep(0.55, 0.75, length((tongue - vec2(0.0, -0.95)) * vec2(1.15, 0.75)));
		col = mix(col, vec3(0.42, 0.10, 0.08) * (0.7 + 0.3 * smoothstep(0.03, 0.12, abs(tongue.x))), t * open);
		float edge = 0.42 + 0.10 * teeth.x * teeth.x;
		float w = smoothstep(edge - 0.05, edge + 0.05, teeth.y) * smoothstep(0.98, 0.85, abs(teeth.x));
		col = mix(col, vec3(0.80, 0.72, 0.58) * (0.75 + 0.25 * smoothstep(0.0, 0.06, abs(teeth.x))), w * open);
		// The upper lip shades the cavity.
		col *= mix(1.0, 0.35 + 0.65 * smoothstep(1.0, 0.55, UV.y), open);
		ALBEDO = col;
		ROUGHNESS = 0.35;
		AO = 0.6;
	}
}
