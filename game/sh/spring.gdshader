shader_type spatial;
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 local=(UV-.5)*vec2(1.47,1.82);
	float r=length(local);
	float wake=clamp(1.0-r*1.52,0.,1.);
	float phase=r*48.-TIME*12.;
	vec2 n=texture(ripples,UV*.76+vec2(TIME*.028,-TIME*.067)).xy-.5;
	n+=.189*wake*sin(phase)*local/max(.03,r);
	NORMAL_MAP=vec3(.5+n,.89);
	NORMAL_MAP_DEPTH=.823;
	vec3 foam=vec3(.66,.728,.795)*smoothstep(.85,1.,sin(phase))*wake*wake;
	ALBEDO=vec3(.075,.143,.151)+foam;
	ROUGHNESS=.099;
	SPECULAR=.61;
}
