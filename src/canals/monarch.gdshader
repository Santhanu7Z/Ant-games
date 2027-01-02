shader_type spatial;
render_mode cull_disabled;
uniform sampler2D dust : repeat_enable;
void fragment(){
	float radius=UV.x;
	float t=UV.y;
	float grain=texture(dust,UV*vec2(21.,16.)).r;
	float fan=t*8.0+.16*sin(t*10.+radius*3.)+.08*sin(18.*t);
	float rib=abs(fract(fan)-.5);
	float vein=smoothstep(.034,.07,rib);
	float edge=1.-smoothstep(.755,.785,radius+.021*cos(6.283*fan));
	float branch=abs(t-.52)-.218*sin(radius*5.);
	float ink=1.-smoothstep(.003,.019,abs(branch));
	float border=smoothstep(0.,.07,min(t,1.-t));
	vec3 amber=mix(vec3(.88,.126,.009),vec3(1.,.49,.04),radius);
	vec3 colour=mix(vec3(.027,.013,.019),amber,vein*edge*border*(1.-ink));
	vec2 dots=vec2((radius-.857)*14.,(fract(t*15.)-.5)*2.6);
	float pearl=1.-smoothstep(.39,.52,length(dots));
	pearl+=1.-smoothstep(.27,.4,length(vec2((radius-.946)*20.,(fract(t*23.)-.5)*2.5)));
	colour=mix(colour,vec3(1.,.93,.73),min(1.,pearl));
	ALBEDO=colour*(.83+.32*grain);
	EMISSION=colour*.32;
	ROUGHNESS=.68;
}
