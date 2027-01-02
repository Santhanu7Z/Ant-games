shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable;
void fragment(){
	float r=UV.y;
	float cells=12.*UV.x+.075*sin(r*12.);
	float width=max(.001,fwidth(cells));
	float ridge=abs(fract(cells+.5)-.5);
	float vein=(1.-smoothstep(.0,.024+width,ridge))*.022/(.022+width);
	float rib=abs(fract(r*8.+ridge*.8)-.5);
	float network=1.-smoothstep(.0,.03+fwidth(rib),rib);
	float dots=texture(grain,UV*vec2(7.,2.)).r;
	vec3 leaf=mix(vec3(.078,.24,.036),vec3(.016,.09,.024),r*.8);
	leaf*=.74+dots*.52;
	leaf+=vec3(.21,.28,.032)*vein+vec3(.012,.02,.003)*network;
	ALBEDO=mix(leaf,vec3(.23,.079,.027),smoothstep(.91,1.,r));
	ROUGHNESS=.35+.35*dots;
	SPECULAR=.19;
}
