shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 position;
varying vec3 tint;

float noise3(vec3 p) {
	p=fract(p*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

void vertex(){
	position=VERTEX;
	tint=pow(COLOR.rgb,vec3(2.2));
}

void fragment(){
	vec3 p=position*vec3(1.,1.4,1.);
	float fine=1.-smoothstep(.0008,.004,length(fwidth(p)));
	float thread=sin(1392.*p.y+52.*sin(12.*p.z+16.*p.x)+1.2*sin(39.*p.x+50.*p.z))*.42;
	thread+=noise3(floor(p*723.))-.5;
	float wrap=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),1.81)*(1.-UV.y);
	float roll=.048*cos(111.*p.y+5.*sin(p.x*31.-p.z*17.));
	ALBEDO=mix(tint,vec3(1.,.853,.857),.163+.353*wrap+roll+thread*fine*.16);
	BACKLIGHT=ALBEDO*.31;
	ROUGHNESS=.952;
	SPECULAR=.174;
	RIM=.206*(1.-UV.y);
	RIM_TINT=.78;
}
