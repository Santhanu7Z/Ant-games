shader_type spatial;
render_mode cull_disabled;
uniform sampler2D dirt:source_color,repeat_enable;
uniform sampler2D moss:source_color,repeat_enable;
uniform sampler2D relief:hint_normal,repeat_enable;
uniform sampler2D noise_tex:repeat_enable;
void fragment(){
	float fleck=texture(noise_tex,UV*2.).r;
	float moisture=smoothstep(2.1,2.48,UV.x+.16*fleck);
	float mat=smoothstep(.38,.78,texture(noise_tex,UV*.74).g+.32*fleck);
	vec3 ground=texture(dirt,UV*1.9).rgb*vec3(.4,.35,.25);
	vec3 cover=texture(moss,UV*1.21).rgb*vec3(.29,.4,.14);
	ALBEDO=mix(ground,cover,mat*moisture)*mix(.37,1.,moisture);
	NORMAL_MAP=texture(relief,UV*2.2).rgb;
	ROUGHNESS=mix(.3,.95,moisture);
}
