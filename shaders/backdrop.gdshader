shader_type spatial;
render_mode cull_disabled, fog_disabled, shadows_disabled, specular_disabled;
// House, fence and trees at true size and distance. They mix their own haze, because the
// yard's fog is tuned for a world of centimetres and would swallow them.
uniform vec3 haze : source_color = vec3(0.72, 0.62, 0.74);
uniform vec3 sunward : source_color = vec3(1.0, 0.74, 0.50);
uniform vec3 sun_dir = vec3(0.6, 0.4, -0.7);
uniform float thickness = 0.00068;
uniform float lit = 0.0;
uniform vec3 plain : source_color = vec3(1.0);
uniform sampler2D leaves : filter_linear_mipmap, repeat_enable;
uniform float leafy = 0.0; // 1 breaks a crown's outline and surface into leaves
varying vec3 world;
varying vec3 wn;
void vertex() {
	if (!(dot(NORMAL, NORMAL) > 0.1)) NORMAL = vec3(0.0, 1.0, 0.0); wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 to = world - CAMERA_POSITION_WORLD;
	float far = length(to);
	float air = 1.0 - exp(-far * thickness * (1.0 + 0.7 * exp(-max(world.y, 0.0) / 110.0)));
	float toward = pow(max(dot(normalize(to), normalize(sun_dir)), 0.0), 5.0);
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * plain;
	if (leafy > 0.0) {
		vec3 k = pow(abs(normalize(wn)), vec3(3.0));
		k /= k.x + k.y + k.z;
		vec3 q = world * 0.0045;
		float h = texture(leaves, q.zy).a * k.x + texture(leaves, q.xz).a * k.y + texture(leaves, q.xy).a * k.z;
		float big = texture(leaves, q.xy * 0.23 + q.z * 0.23).a;
		h = clamp((h - 0.15) * 1.5, 0.0, 1.0);
		if (abs(dot(normalize(wn), normalize(to))) < 0.50 - 0.55 * h * (0.6 + 0.8 * big)) discard;
		base *= 0.35 + 1.25 * h;
	}
	ALBEDO = base * (1.0 - air);
	ROUGHNESS = 1.0;
	EMISSION = mix(haze * 0.54, sunward * 1.15, toward) * air + base * lit * (1.0 - air * 0.6);
}
