shader_type canvas_item;
render_mode unshaded;

uniform float ripple = 0.0;
float grain(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.0793,.1147));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.z)*v.y);
}
float noise(vec2 p) {
	vec2 i=floor(p);
	vec2 u=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(grain(i),grain(i+vec2(1.,.0)),u.x),
		mix(grain(i+vec2(.0,1.)),grain(i+vec2(1.)),u.x),u.y);
}
void fragment() {
	vec2 p=UV*vec2(1512.,862.);
	float side=abs(UV.x-.5)*2.;
	float crease=exp(-side*40.);
	float edge=min(min(UV.y,1.-UV.y),min(UV.x,1.-UV.x)*1.6);
	float age=exp(-edge*78.)+exp(-edge*12.)*.18;
	float pulp=noise(p*.51)*.34+noise(p*vec2(.11,.35))*.32+noise(p*.018)*.34;
	float speck=grain(floor(p));
	vec3 paper=mix(vec3(.948,.881,.744),vec3(.993,.958,.858),pulp);
	paper+=.026*(speck-.5);
	paper-=.073*step(.986,speck)*noise(p*.3);
	paper-=vec3(.092,.119,.135)*age;
	paper-=vec3(.082,.091,.092)*exp(-side*11.);
	paper-=vec3(.182,.206,.206)*crease;
	paper-=.128*exp(-side*318.);
	paper+=.034*exp(-pow((side-.104)*19.,2.));
	paper-=.028*smoothstep(.71,.99,side);
	paper-=.019*UV.y;
	float u=UV.x+.069*UV.y;
	paper-=.096*sin(3.14159*ripple)*exp(-pow((u-(1.-ripple)*1.18)*7.4,2.));
	COLOR=vec4(paper,1.);
}
