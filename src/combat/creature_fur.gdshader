shader_type spatial;
render_mode cull_back, shadows_disabled;
// One layer of a stacked coat. Each strand is a small disc that narrows with
// height; colour comes from the painted skin below. COLOR.r sets fur length.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap;
uniform float layer = 0.5;       // 0 at the skin, 1 at the tips
uniform float fur_length = 0.055;    // game units
uniform float density = 500.0;   // strands across the atlas
uniform float flash : hint_range(0.0, 1.0) = 0.0;
varying float amount;

vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }

void vertex() {
	amount = COLOR.r;
	vec3 lie = normalize(NORMAL + vec3(0.0, -0.45, 0.55) * layer);  // combed back and down
	VERTEX += lie * fur_length * layer * amount;
}

void fragment() {
	if (amount < 0.05) discard;
	vec2 g = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * UV * density;
	vec2 cell = floor(g);
	vec2 rnd = hash2(cell);
	vec2 clump = hash2(floor(g / 7.0) + 31.0);
	float tall = 0.45 + 0.55 * rnd.x * (0.6 + 0.4 * clump.x);
	// Strands lean into shared tufts and draw out to a fine point.
	vec2 tuft = (fract(g / 7.0) - 0.5) * 0.45;
	float gap = length(g - cell - 0.5 - (rnd - 0.5) * 0.7 - (clump - 0.5) * 0.9 * layer + tuft * layer * layer);
	float width = 0.64 * pow(max(0.0, 1.0 - layer / tall), 1.05);
	// Seen edge-on the layers part, so strands there end lower and thicker.
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	if (gap > width || layer > mix(1.0, 0.62, rim * rim)) discard;
	vec3 paint = texture(albedo_map, UV).rgb;
	ALBEDO = mix(paint * mix(0.45, 1.75, layer) * (0.75 + 0.5 * rnd.y), vec3(1.0, 0.86, 0.7), flash * 0.7);
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
	AO = mix(0.35, 1.0, layer);
	AO_LIGHT_AFFECT = 0.5;
	BACKLIGHT = paint * 0.9 * layer;
}
