shader_type spatial;

uniform vec3 lacquer : source_color = vec3(.12,.25,.24);
uniform float steel = .25;
uniform float worn = .08;
varying vec3 local;
void vertex(){local=VERTEX;}
float grain(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.zyx+31.32);
	return fract((p.x+p.y)*p.z);
}
float fibre(vec3 p) {
	vec3 i=floor(p);
	vec3 u=smoothstep(vec3(.0),vec3(1.),fract(p));
	vec3 a=vec3(1.,.0,.0), b=a.yxy, c=a.yyx;
	return mix(mix(mix(grain(i),grain(i+a),u.x),mix(grain(i+b),grain(i+a+b),u.x),u.y),
		mix(mix(grain(i+c),grain(i+a+c),u.x),mix(grain(i+b+c),grain(i+a+b+c),u.x),u.y),u.z);
}
void fragment() {
	float pigment=fibre(local*372.);
	float fine=fibre(local*1260.);
	float age=mix(.93,1.08,pigment);
	float p=smoothstep(.72,.93,pigment*.57+fine*.43)*worn;
	ALBEDO=mix(lacquer*age,vec3(.39,.26,.115),p);
	ROUGHNESS=.42+fine*.16-steel*.25;
	METALLIC=steel;
	SPECULAR=.48;
}
