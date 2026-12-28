shader_type spatial;
render_mode cull_disabled;
uniform float stroke;
uniform float settled;
varying vec3 patch;
varying float brushed;

float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.113,.173,.181));
	v+=dot(v,v.yzx+31.1);
	return fract((v.x+v.z)*v.y);
}

float drift(vec2 p) {
	vec2 a=floor(p);
	vec2 b=fract(p);
	b=b*b*(3.-2.*b);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),b.x),
		mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.,1.)),b.x),b.y);
}

// Keep the cleared strip as the worker returns for the next pass. Irregular
// edges and the windrow merge into the ground beyond the ends of the blade.
vec3 depth_at(vec2 p) {
	float grain=drift(p*12.);
	float lumps=drift(p*5.91);
	float clean=.0;
	for(int i=0;i<5;i++){
		float u=max(settled,clamp(stroke-float(i),.0,1.));
		float pole=-.287+.143*float(i)-.067*u;
		float wide=1.-smoothstep(.162,.221,abs(p.x-pole));
		float depth=smoothstep(.457,.535,p.y)*(1.-smoothstep(.491+.522*u,.556+.522*u,p.y));
		clean=max(clean,wide*depth*smoothstep(.0,.077,u));
	}
	float front=p.y-1.238+.074*(lumps-.5)-.023*sin(14.*p.x);
	float pile=exp(-front*front*65.)*smoothstep(.012,.212,.62-abs(p.x+.044));
	vec2 radial=abs((p-vec2(-.017,.937))/vec2(.565,.578));
	float boundary=dot(radial*radial,radial*radial)+.23*(grain-.5)+.57*(lumps-.5);
	float edge=1.-smoothstep(.452,1.057,boundary);
	float level=mix(.029+.007*grain+.018*lumps,.009+.003*grain,clean);
	float height=level+pile*(.037+.103*max(settled,stroke*.2))*(.695+.137*grain+.358*lumps);
	return vec3(mix(-.037,height,edge),edge,clean);
}

void vertex() {
	vec2 p=VERTEX.xz+vec2(.0,.945);
	vec3 sample_p=depth_at(p);
	vec2 d=vec2(.024,.0);
	float dx=depth_at(p-d.xy).x-depth_at(p+d.xy).x;
	float dz=depth_at(p-d.yx).x-depth_at(p+d.yx).x;
	NORMAL=normalize(vec3(dx,.055,dz));
	VERTEX.y+=sample_p.x;
	brushed=sample_p.z;
	patch=vec3(p.x,sample_p.y,p.y);
}

void fragment() {
	float grain=hash(floor(patch.xz*528.));
	if(patch.y<.34+.085*grain)discard;
	float grit=drift(patch.xz*71.);
	vec3 compact=vec3(.241,.304,.35);
	vec3 powder=vec3(.583,.683,.757);
	NORMAL=normalize(NORMAL+.124*vec3(grain-.5,.0,grit-.5));
	ALBEDO=mix(powder,compact,brushed*.776)*(.864+.131*grain+.14*grit);
	ROUGHNESS=mix(.794,.642,brushed);
	SPECULAR=.192;
}

