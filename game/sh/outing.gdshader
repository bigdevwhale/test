shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 local_p;
varying vec3 object_n;
varying vec3 paint;
// Middle and far joint of a bent sleeve or trouser leg, in node space.
instance uniform vec3 joint=vec3(0.);
instance uniform vec3 tip=vec3(0.);

void vertex() {
	local_p=VERTEX;
	object_n=NORMAL;
	if(dot(tip,tip)>.0001){
		// Y counts bones. The axis turns on a short arc around the joint, so
		// one continuous cloth surface follows every pose of the rider.
		const float ARC=.31;
		float s=VERTEX.y;
		vec3 lower=tip-joint;
		vec3 a=joint*(1.-ARC);
		vec3 b=joint+lower*ARC;
		float k=clamp((s-1.+ARC)/(2.*ARC),0.,1.);
		vec3 axis=normalize(mix(joint-a,b-joint,k));
		vec3 centre=mix(mix(a,joint,k),mix(joint,b,k),k);
		centre+=joint*min(0.,s-1.+ARC)+lower*max(0.,s-1.-ARC);
		vec3 hinge=normalize(cross(joint,lower));
		mat3 frame=mat3(hinge,axis,cross(hinge,axis));
		VERTEX=centre+frame*vec3(VERTEX.x,0.,VERTEX.z);
		NORMAL=normalize(frame*NORMAL);
		local_p.y*=.345;
	}
	paint=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2));
}

void fragment() {
	vec3 axis=normalize(abs(object_n)+vec3(0.001));
	vec2 coords=local_p.xy*axis.z+local_p.yz*axis.x+local_p.zx*axis.y;
	float cloth=smoothstep(.72,.86,UV.x);
	// Drop each thread before it aliases, and where the blended projection
	// folds back and would draw large rings instead of a weave.
	vec2 thread=vec2(1870.*(coords.x+.126*coords.y),1825.*(coords.y-.45*coords.x));
	vec2 step_=fwidth(thread);
	float whole=1870.*length(fwidth(local_p));
	vec2 clean=(1.-smoothstep(vec2(.6),vec2(1.7),step_))*smoothstep(vec2(.45),vec2(.8),step_/max(whole,.0001));
	float fabric=dot(sin(thread)*clean,vec2(.42,.36));
	float grain=1.-smoothstep(.35,2.4,length(VERTEX));
	ALBEDO=paint*(1.+fabric*grain*(.034+cloth*.135));
	METALLIC=clamp(UV.y,0.,.97);
	ROUGHNESS=clamp(UV.x+.082*fabric*grain,.21,.97);
	SPECULAR=.245+.21*METALLIC;
	RADIANCE=vec4(vec3(.0),.78*(1.-METALLIC)*smoothstep(.31,.88,UV.x));
}
