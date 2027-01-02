shader_type spatial;
render_mode cull_disabled;
uniform sampler2D timber : source_color, repeat_enable;
uniform sampler2D relief : hint_normal,repeat_enable;
uniform float water_y;
varying vec3 local;
varying float height;
void vertex(){
	local=VERTEX;
	height=(MODEL_MATRIX*vec4(VERTEX,1.)).y-water_y;
}
void fragment(){
	vec2 grain=vec2(UV.y*1.32,UV.x*1.86);
	float variation=texture(timber,grain).g;
	float wet=1.-smoothstep(.12,1.6,height+variation*.68);
	vec3 wood=texture(timber,grain).rgb;
	float end=min(UV.y,1.-UV.y);
	float radial=end*6.;
	float rings=sin(radial*(42.+6.*sin(MODEL_MATRIX[3].z*9.))+variation*4.+sin(UV.x*12.56));
	float split=step(.988,sin(UV.x*18.85+local.z*4.+variation*.6))*smoothstep(.28,.94,radial);
	vec3 cut=vec3(.74,.39,.14)*(.72+.2*rings+.19*variation)*(1.-split*.77);
	ALBEDO=mix(cut,wood*vec3(1.18,.89,.68),smoothstep(.151,.18,end))*(1.-wet*.42);
	ROUGHNESS=mix(.57,.15,wet);
	RIM=.48;
	RIM_TINT=.65;
	SPECULAR=.38+wet*.3;
	NORMAL_MAP=texture(relief,grain).xyz;
	NORMAL_MAP_DEPTH=.76;
}
