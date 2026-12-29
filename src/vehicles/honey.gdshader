shader_type spatial;
// Honey as a solid with its depth painted in, because overlapping clear skins
// sort badly: thin edges glow gold, the middle is dark amber, bubbles hang inside.
render_mode diffuse_burley;
varying vec3 here;
varying vec3 inward;

vec3 scatter(vec3 p) {
	return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
}

// One layer of bubbles at a depth under the skin: x body, y the bright spot.
vec2 bubbles(vec3 p, float size) {
	vec3 cell = floor(p / size);
	vec3 r = scatter(cell);
	vec3 d = p / size - cell - 0.3 - 0.4 * r;
	float radius = 0.06 + 0.16 * r.x * r.x;
	float on = step(0.35, r.y);
	float q = length(d) / radius;
	return on * vec2(smoothstep(1.0, 0.75, q) * smoothstep(0.35, 0.95, q), smoothstep(0.4, 0.1, length(d / radius - vec3(0.2, 0.45, 0.1))));
}

void vertex() {
	here = VERTEX;
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	inward = VERTEX - eye;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float thin = max(pow(1.0 - facing, 1.6), 0.30 * (1.0 - smoothstep(0.004, 0.05, here.y)));
	vec3 way = normalize(inward);
	vec3 amber = mix(vec3(0.13, 0.036, 0.0008), vec3(0.62, 0.30, 0.020), thin);
	float swirl = sin(here.x * 9.0 + sin(here.z * 7.0) * 1.7 + here.y * 5.0) * 0.5 + 0.5;
	amber *= 0.85 + 0.3 * swirl;
	// The waxy floor, bent and dimmed by the honey over it.
	vec3 deep = here + way * 0.16;
	float floor_seen = smoothstep(0.2, 0.9, sin(deep.x * 21.0 + sin(deep.z * 17.0)) * sin(deep.z * 23.0 + deep.x * 6.0) * 0.5 + 0.5) * facing;
	amber = mix(amber, vec3(0.62, 0.27, 0.03), floor_seen * 0.38);
	vec2 air = bubbles(here + way * 0.05, 0.11) + 0.6 * bubbles(here + way * 0.13 + 3.0, 0.16);
	amber = mix(amber, vec3(1.0, 0.72, 0.25), clamp(air.x * 0.45 + air.y * 0.8, 0.0, 1.0));
	ALBEDO = amber * COLOR.rgb;
	ROUGHNESS = 0.07;
	SPECULAR = 0.22;
	EMISSION = amber * mix(0.26, 0.36, thin) * mix(vec3(1.0), vec3(1.0, 0.62, 0.25), 1.0 - thin);
}

// Light goes in on the sunny side and gathers, gold, against the far one.
void light() {
	float facing_sun = dot(NORMAL, LIGHT);
	float gathered = smoothstep(0.75, -0.05, facing_sun) * (0.35 + 0.65 * smoothstep(-0.6, 0.1, facing_sun));
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION / PI * (max(facing_sun, 0.0) * 0.40 + gathered * vec3(0.80, 0.52, 0.16));
	float glint = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * (pow(glint, 1400.0) * 5.0 + pow(glint, 90.0) * 0.05);
}
