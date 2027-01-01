// Centimetres, shared by the chart and the playable lawn.
vec3 outer_garden(vec2 p, vec3 lawn) {
	float u = abs(p.x);
	float crossroad = min(abs(p.y + 165.0), abs(p.y - 205.0));
	float lane = max(abs(u - 500.0), max(-310.0 - p.y, p.y - 535.0));
	lane = min(lane, max(min(crossroad, abs(p.y)), u - 500.0));
	lane = min(lane, max(abs(p.y - 535.0), u - 500.0));
	lane = min(lane, max(u, p.y - 535.0));
	float square = min(length(vec2(u - 500.0, crossroad)), length(p - vec2(0.0,535.0)));
	vec3 soil = vec3(0.52,0.36,0.19);
	if (u > 510.0 && crossroad < 74.0) {
		float rows = smoothstep(0.35,0.9,cos((u - 535.0)*0.349));
		vec3 field = mix(vec3(0.26,0.16,0.09),vec3(0.16,0.34,0.07),rows);
		if (p.x > 0.0) {
			field = p.y > 0.0 ? vec3(0.37,0.34,0.27) : vec3(0.23,0.13,0.07);
		}
		lawn = mix(lawn, field, smoothstep(510.0,535.0,u)*(1.0-smoothstep(57.0,74.0,crossroad)));
	}
	float edge = sin(p.x*0.21 + p.y*0.35)*0.46 + sin(p.x*0.63 - p.y*0.24)*0.32;
	return mix(soil, lawn, smoothstep(3.6,5.3,min(lane,square-10.0)+edge));
}
