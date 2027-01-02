shader_type spatial;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec2 tiles=local.zy*vec2(15.,9.);
	tiles.x+=.5*mod(floor(tiles.y),2.);
	vec2 f=fract(tiles)-.5;
	float lip=smoothstep(.36,.48,length(f));
	float patch=sin(local.z*19.+sin(local.x*8.))+cos(local.y*14.-local.x*8.);
	vec3 koi=mix(vec3(.86,.107,.018),vec3(.97,.79,.52),smoothstep(.38,.67,patch));
	ALBEDO=koi*(.95-.19*lip);
	ROUGHNESS=.25+lip*.28;
	NORMAL_MAP=vec3(.5+f*.21,1.);
}
