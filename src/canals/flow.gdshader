shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ripples : hint_normal, repeat_enable;
uniform float clock;
uniform vec2 wake;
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
	float froth=(1.-smoothstep(.05,.34,abs(abs(d.x)-1.-d.y*.36+n.x)))*smoothstep(.2,1.6,d.y)*(1.-smoothstep(2.,7.,d.y));
	float gleam=smoothstep(.17,.42,n.y+.12*sin(p.x*2.+n.x*7.));
	float bank=smoothstep(8.,12.,abs(UV.x));
	ALBEDO=mix(mix(vec3(.016,.12,.15),vec3(.16,.39,.21),bank),vec3(.67,.97,.89),clamp(froth+gleam*.27,0.,1.));
	NORMAL_MAP=vec3(.5+n*.43,1.);
	ROUGHNESS=.26;
	SPECULAR=.42;
}
