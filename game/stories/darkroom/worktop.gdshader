shader_type canvas_item;
render_mode unshaded;

// A scratched rubber mat flanked by stained, varnished boards.
uniform vec2 extent=vec2(1920.,1080.);
uniform float red=0.;
float hash(vec2 p){
	return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}
float grain(vec2 p){
	vec2 whole=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(whole),hash(whole+vec2(1.,0.)),u.x),
		mix(hash(whole+vec2(0.,1.)),hash(whole+1.),u.x),u.y);
}
void fragment(){
	vec2 p=(UV-.5)*extent;
	vec2 n=vec2(.9996*p.x+.027*p.y,.9996*p.y-.027*p.x);
	float oxide=grain(n*.018);
	float dust=hash(floor(p*1.35));
	float knots=n.x+grain(n*vec2(.018,.006))*.29+n.y*.11+oxide*1.63;
	float surface=grain(vec2(knots*.29,n.y*.009));
	float wood=grain(vec2(knots*.036,n.y*.002))*.63+surface*.38;
	float slat=mod(knots,173.);
	float seam=1.-smoothstep(.0,3.8,slat);
	float side=log(1.+wood*2.)*.71;
	float nick=step(.994,grain(n*vec2(.38,.022)));
	vec3 table=vec3(.267,.139,.088)*(.35+side+surface*.38-seam*.91);
	table+=vec3(.051,.028,.012)*(1.-smoothstep(.0,2.,abs(slat-6.)))+nick*.068;
	float edge=637.-abs(n.x-.8*oxide);
	float stipple=grain(n*.43);
	float border=1.-smoothstep(.0,2.,abs(edge-31.));
	float stitch=1.-smoothstep(.0,1.43,abs(edge-13.));
	vec3 mat=vec3(.102,.183,.171)*(.68+.19*oxide+.211*stipple+.12*grain(n*.004));
	mat+=vec3(.19,.132,.069)*stitch*step(4.,mod(n.y,14.))+.03*border;
	mat*=.51+.49*smoothstep(.0,9.,edge);
	vec3 c=mix(table*(1.-.61*exp(-abs(edge-1.)*.053)),mat,smoothstep(.0,2.,edge));
	float pool=1.-smoothstep(.05,.81,length((UV-vec2(.32,.44))*vec2(.84,1.)));
	c*=.46+.87*pool;
	c*=1.-.46*smoothstep(340.,560.,abs(p.y));
	c+=vec3(.051,.034,.018)*pool*pow(stipple,6.);
	c=mix(c,c*vec3(1.,.28,.21)+vec3(.104,.012,.0)*pool,red);
	c+=.035*(dust-.5);
	COLOR=vec4(c,1.);
}
