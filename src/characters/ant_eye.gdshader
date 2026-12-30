shader_type spatial;
// Eyes are drawn in the shader: UV is the arc distance from the gaze axis, COLOR the iris colour.
render_mode diffuse_lambert_wrap, specular_disabled;

uniform vec4 white : source_color = vec4(0.86, 0.79, 0.67, 1.0);
instance uniform float iris_size = 0.0405;
instance uniform float lower_arc = 0.24;
uniform float pupil = 0.60;
uniform bool angry_glow = false;
// Set every frame by ant_life.gd, in radians on the eyeball: upper lid height and tilt, lower lid height and tilt.
instance uniform vec4 lids = vec4(1.0, 0.0, -1.0, 0.0);
instance uniform vec4 socket = vec4(0.15, 1.0, 0.0, 0.0); // eye radius, corner angle, gaze yaw and pitch

void fragment() {
	// The iris sits behind a clear cornea: shift it with the view so it has depth.
	vec2 ux = dFdx(UV), uy = dFdy(UV);
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec3 ca = cross(py, NORMAL), cb = cross(NORMAL, px);
	float det = dot(px, ca);
	det = (det < 0.0 ? -1.0 : 1.0) * max(abs(det), 1e-10);
	vec2 slide = vec2(dot((ca * ux.x + cb * uy.x) / det, VIEW), dot((ca * ux.y + cb * uy.y) / det, VIEW));
	vec2 p = UV - clamp(slide, vec2(-1.5), vec2(1.5)) * 0.006 * smoothstep(0.06, 0.03, length(UV));
	float r = length(p);
	float a = r > 0.000001 ? atan(p.y, p.x) : 0.0;
	float t = r / iris_size;
	float w = fwidth(r) / iris_size + 0.03;
	float ray = 0.5 + 0.5 * sin(a * 17.0 + sin(a * 5.0) * 2.0);
	// Deep at the top, glowing towards the lower rim, as if light pools in the iris.
	float pool = smoothstep(0.9, -1.0, p.y / iris_size);
	vec3 iris = COLOR.rgb * mix(0.45, 1.75, pool) * (0.88 + 0.24 * ray * t);
	iris = mix(iris, COLOR.rgb * 0.22, smoothstep(0.80, 0.98, t));
	iris = mix(vec3(0.006, 0.004, 0.004), iris, smoothstep(pupil - w, pupil + w, t));
	// Ember’s damaged eye has a translucent milky veil over the pupil.
	bool clouded = abs(COLOR.a - 0.25) < 0.01;
	if (clouded) {
		float haze = 1.0 - smoothstep(0.63, 1.0, t);
		iris = mix(iris, vec3(0.46, 0.53, 0.51) * (0.74 + 0.36 * pool + 0.1 * ray), haze * 0.88);
	}
	// Thistle's eyes retain a clear outer iris around the cloudy centre.
	if (abs(abs(COLOR.a - 0.5) - 0.375) < 0.01) {
		float mist = 1.0 - smoothstep(0.41, 0.93, t);
		iris = mix(iris, vec3(0.31, 0.45, 0.49) * (0.7 + 0.48 * pool), 0.60 * mist);
	}
	// Rounder whites: warm and bright by the iris, rosy at the corners, shaded by the upper lid.
	vec3 ball = white.rgb * mix(vec3(1.08, 1.05, 1.0), vec3(0.88, 0.72, 0.67), smoothstep(0.035, 0.095, abs(UV.x)));
	float lid_shade = smoothstep(0.012, 0.050, UV.y);
	ball *= mix(vec3(1.0), vec3(0.62, 0.60, 0.68), lid_shade);
	iris *= mix(1.0, 0.55, lid_shade);
	vec3 col = mix(iris, ball, smoothstep(1.0 - w, 1.0 + w, t));
	// Two painted catch-lights keep the gaze alive in shade.
	float h1 = length((UV - vec2(-0.013, 0.015)) * vec2(1.0, 0.85)) / 0.0085;
	float h2 = length(UV - vec2(0.013, -0.015)) / 0.0042;
	// Filter each painted reflection by its pixel footprint. A distant eye
	// must not alternate between a whole white pixel and no highlight.
	float footprint = max(length(ux), length(uy));
	float shine = (1.0 - smoothstep(0.65, 1.25, h1)) * (1.0 - smoothstep(0.004, 0.018, footprint));
	shine += 0.40 * (1.0 - smoothstep(0.6, 1.3, h2)) * (1.0 - smoothstep(0.002, 0.009, footprint));
	// A wet line where the lower lid meets the ball.
	float wet = smoothstep(-0.026, -0.034, UV.y - 0.24 * abs(UV.x)) * smoothstep(-0.046, -0.036, UV.y - 0.24 * abs(UV.x));
	shine += wet * 0.16 * (1.0 - smoothstep(0.004, 0.016, footprint));
	ALBEDO = mix(col, vec3(1.0, 0.97, 0.9), clamp(shine, 0.0, 1.0));
	// Soft contact shadow where lids and socket touch the ball. It also stops bright white ending hard against a dark lid.
	float side = COLOR.a > 0.5 ? 1.0 : -1.0;
	vec2 at = vec2((UV.x / socket.x - socket.z) * side, UV.y / socket.x + socket.w);
	float gap_up = lids.x + lids.y * at.x - 0.30 * at.x * at.x - at.y;
	float gap_dn = at.y - (lids.z + lids.w * at.x + lower_arc * at.x * at.x);
	float gap_side = socket.y - abs(at.x);
	float soft = smoothstep(-0.01, 0.20, gap_up) * 0.55 + 0.45;
	soft *= smoothstep(-0.005, 0.055, gap_up) * smoothstep(-0.005, 0.060, gap_dn) * smoothstep(-0.02, 0.10, gap_side);
	ALBEDO *= mix(vec3(0.05, 0.03, 0.035), vec3(1.0), soft);
	// A pixel wider than the iris also covers shaded socket. Average that
	// coverage rather than allowing an isolated sclera sample to turn white.
	float distant = smoothstep(0.28, 1.0, footprint / iris_size);
	ALBEDO *= 1.0 - 0.52 * distant;
	EMISSION = vec3(1.0, 0.95, 0.85) * shine * 0.18 + iris * (1.0 - smoothstep(0.95, 1.05, t)) * 0.12;
	EMISSION *= soft;
	// The painted reflections replace the moving needle of sun on the old
	// clear coat. Keep ambient reflections broad even in extreme close-ups.
	ROUGHNESS = mix(0.46, 0.82, smoothstep(0.002, 0.018, footprint));
	SPECULAR = 0.06;
}
