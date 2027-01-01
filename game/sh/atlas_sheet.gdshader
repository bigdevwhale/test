shader_type canvas_item;
render_mode unshaded,blend_mul;
// Laid over the finished plan, so paper and ink age together: fibres,
// the creases of a sheet carried in a pocket, and browned edges.
uniform vec2 area=vec2(1350.,1080.);
float grain(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.0793,.1147));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.z)*v.y);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 u=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(grain(i),grain(i+vec2(1.,0.)),u.x),mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.)),u.x),u.y);
}
float crease(float d,float worn){
	return .15*exp(-abs(d)*.62)*worn+.05*exp(-abs(d+9.)*.085)-.035*exp(-abs(d-7.)*.12);
}
void fragment(){
	vec2 p=UV*area;
	float pulp=noise(p*.43)*.4+noise(p*vec2(.09,.31))*.3+noise(p*.013)*.3;
	vec3 ink=vec3(1.)-vec3(.045,.048,.052)*(1.-pulp);
	ink-=.022*(grain(floor(p))-.5);
	for(int i=1;i<3;i++){
		float x=p.x-area.x*float(i)/3.+1.3*sin(p.y*.021+float(i));
		ink-=vec3(.70,.72,.74)*crease(x,.45+.9*noise(vec2(p.y*.03,float(i)*7.)));
	}
	float y=p.y-area.y*.5+1.3*sin(p.x*.019);
	ink-=vec3(.70,.72,.74)*crease(y,.45+.9*noise(vec2(p.x*.03,3.)));
	vec2 d=min(p,area-p);
	float rim=exp(-min(d.x,d.y)/62.);
	ink-=vec3(.085,.088,.092)*rim*(.55+.6*noise(p*.012));
	COLOR=vec4(clamp(ink,0.,1.),1.);
}
