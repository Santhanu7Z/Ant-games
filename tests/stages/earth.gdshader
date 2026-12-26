shader_type spatial;
// Damp trodden earth for the creature set.
varying vec3 w;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 6; i++) { v += a * noise(p); p = p * 2.07 + 13.1; a *= 0.5; }
	return v;
}
float stones(vec2 p, float size) {
	vec2 g = p / size, c = floor(g);
	float best = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 q = c + vec2(float(x), float(y));
		vec2 o = q + vec2(hash(q), hash(q + 7.3));
		float r = 0.10 + 0.38 * hash(q + 3.1) * hash(q + 5.7);
		best = max(best, (1.0 - smoothstep(r * 0.55, r, length((g - o) * vec2(1.0, 0.75 + 0.5 * hash(q + 1.9))))) * r * step(0.45, hash(q + 9.0)));
	}
	return best * size;
}
float height(vec2 p) {
	return fbm(p * 1.3) * 0.16 + fbm(p * 7.0) * 0.045 + stones(p + 0.06 * fbm(p * 5.0), 0.30) * 0.9 + stones(p + 41.0, 0.09) * 0.9;
}
void vertex() {
	w = VERTEX;
	VERTEX.y += (fbm(w.xz * 0.35) - 0.5) * 0.5 * smoothstep(4.0, 9.0, length(w.xz));
}
void fragment() {
	vec2 p = w.xz;
	float e = 0.006;
	float h = height(p);
	vec3 n = normalize(vec3(h - height(p + vec2(e, 0)), e * 0.8, h - height(p + vec2(0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float broad = fbm(p * 0.8), fine = fbm(p * 14.0);
	vec3 earth = mix(vec3(0.045, 0.022, 0.012), vec3(0.20, 0.105, 0.05), smoothstep(0.3, 0.7, broad * 0.6 + fine * 0.4));
	float rock = smoothstep(0.004, 0.012, max(stones(p + 0.06 * fbm(p * 5.0), 0.30), stones(p + 41.0, 0.09)));
	earth = mix(earth, mix(vec3(0.20, 0.13, 0.09), vec3(0.33, 0.25, 0.18), fine), rock * 0.8);
	float moss = smoothstep(0.52, 0.66, fbm(p * 1.1 + 20.0)) * (1.0 - rock * 0.7);
	earth = mix(earth, mix(vec3(0.05, 0.075, 0.01), vec3(0.22, 0.26, 0.03), fine), moss * 0.85);
	ALBEDO = earth * (0.6 + 0.9 * fine);
	ROUGHNESS = mix(0.62, 0.95, smoothstep(0.3, 0.6, fine + moss));
	AO = smoothstep(0.02, 0.18, h);
}
