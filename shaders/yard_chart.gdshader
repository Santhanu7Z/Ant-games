shader_type canvas_item;
render_mode unshaded;

uniform sampler2D local_chart : source_color, filter_linear_mipmap;
uniform sampler2D meadow : source_color, filter_linear_mipmap;
uniform vec2 origin;
uniform vec2 span;
uniform float yaw;
uniform bool radar;

void fragment() {
	vec2 delta = (UV - 0.5) * span;
	float c = cos(yaw);
	float s = sin(yaw);
	vec2 p = origin + vec2(c * delta.x + s * delta.y, c * delta.y - s * delta.x);
	float extent = max(abs(p.x), abs(p.y));
	vec3 outer = texture(meadow, p / 820.0 + 0.5).rgb;
	vec3 inner = texture(local_chart, p / 160.0 + 0.5).rgb;
	vec3 map = mix(inner, outer, smoothstep(70.0, 80.0, extent));
	map = mix(map, vec3(0.11, 0.19, 0.16), smoothstep(380.0, 395.0, extent));
	float alpha = 1.0;
	if (radar) {
		alpha = 1.0 - smoothstep(0.486, 0.495, length(UV - 0.5));
	}
	COLOR = vec4(map, alpha);
}
