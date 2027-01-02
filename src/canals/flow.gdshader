shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ripples : hint_normal, repeat_enable;
uniform float clock;
uniform vec2 wake;
uniform vec2 second;
uniform vec2 third;
uniform float splash;
uniform float speed;
uniform float fall;
uniform float wheel;
uniform sampler2D planar : source_color, filter_linear, repeat_disable;
uniform bool reflecting;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=.025*sin(world.z*2.-clock*5.+sin(world.x*2.));
}
void fragment(){
	vec2 p=world.xz;
	vec2 a=texture(ripples,p*.086-vec2(.08,.36)*clock).rg-.5;
	vec2 b=texture(ripples,p.yx*.17-vec2(.21,-.02)*clock).rg-.5;
	vec2 n=a+b;
	vec2 d=p-wake;
	float froth=(1.-smoothstep(.02,.19,abs(abs(d.x)-1.-d.y*.36+n.x)))*smoothstep(.2,1.6,d.y)*(1.-smoothstep(2.,7.,d.y));
	for(int i=0;i<2;i++){
		vec2 trail=p-(i==0?second:third);
		froth+=(1.-smoothstep(.05,.31,abs(abs(trail.x)-.72-trail.y*.095+n.x)))*smoothstep(1.,3.,trail.y)*(1.-smoothstep(10.,15.,trail.y));
	}
	froth+=splash*9.*(1.-smoothstep(.1,.52,abs(length(d)+n.y-3.5+splash*6.)));
	float gleam=smoothstep(.17,.42,n.y+.12*sin(p.x*2.+n.x*7.));
	float bank=smoothstep(7.,13.,abs(UV.x));
	ALBEDO=mix(mix(vec3(.005,.095,.129),vec3(.036,.13,.058),bank),vec3(.67,.97,.89),clamp(froth*.19*min(1.,speed*.1)+gleam*.067,0.,1.));
	vec2 q = p-second;
	float hull=min(length((p-third)*vec2(1.,.63)),min(length(d*vec2(1.,.63)),length(q*vec2(1.,.63))));
	float fresnel = pow(1.-abs(dot(VIEW,NORMAL)),2.);
	if(reflecting){
		vec2 coord=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+vec2(n.x*.013,n.y*.035);
		vec3 trees=texture(planar,coord).rgb;
		ALBEDO=mix(ALBEDO,trees*vec3(.19,.34,.39),clamp(.24+fresnel*.64+bank*.29,.0,.84));
	}
	ALBEDO*=mix(.32,1.,smoothstep(.55,1.42,hull));
	float line=1.-smoothstep(.0,.07,abs(hull-1.05-.08*n.x));
	EMISSION=vec3(.57,.87,.74)*(line*.058+gleam*gleam*.12+froth*.19*min(speed*.1,1.));
	float lip=p.y+fall+.43*sin(p.x*1.23)+.31*cos(p.x*1.86+clock*1.7);
	float whirl=length(vec2((p.x-wheel)*.75,p.y+3980.));
	float turbulence=texture(ripples,p*.29+vec2(.0,.88)*clock).r;
	float ripple=abs(lip+1.26*n.x+.33*sin(p.x*2.3)+.16*sin(p.x*9.+clock*5.));
	float spume=max(1.-smoothstep(.05,1.7+.87*sin(p.x*1.4),ripple),1.-smoothstep(2.6,5.,whirl));
	float bubbles=spume*smoothstep(.58,1.47,spume*.52+turbulence*.98+n.y*.97);
	ALBEDO*=1.-.46*smoothstep(-1.,.9,lip)*(1.-smoothstep(1.,8.,lip));
	ALBEDO=mix(ALBEDO,vec3(.58,.88,.86),bubbles);
	EMISSION+=bubbles*vec3(.12,.21,.22);
	NORMAL_MAP=vec3(.5+n*.43,1.);
	ROUGHNESS=.35;
	SPECULAR=.115;
}
