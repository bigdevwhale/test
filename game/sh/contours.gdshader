shader_type canvas_item;
render_mode unshaded;
uniform sampler2D elevation : filter_linear, repeat_disable;

void fragment() {
	vec2 p=vec2(.51,.396)+(UV-.5)*vec2(.886,.625);
	float h=texture(elevation,p).r;
	vec2 d=vec2(dFdx(h),dFdy(h));
	float slope=clamp(dot(d,vec2(.75,.56))*.38,-.16,.16);
	float width=clamp(fwidth(h),.04,1.);
	float contours=abs(fract(h*.173+.5)-.5);
	float ridge=1.-smoothstep(.0,width*.23,contours);
	float shade=1.-.44*smoothstep(.35,.76,length(UV-.5));
	vec3 paper=mix(vec3(0.088,0.094,0.104),vec3(0.159,0.171,0.188),.51+.486*sin(h*.083));
	paper+=vec3(.032)*ridge+vec3(slope*.24);
	float fibre=fract(52.9829*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
	COLOR=vec4((paper+fibre*.015)*shade,1.);
}
