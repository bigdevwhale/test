shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;

// One lacquered body, including inlaid rings, steel strings and nickel
// hardware. UV.x stores the finish. Negative UV.y marks individual woods.
instance uniform float stain=0.;
instance uniform float pluck=0.;
instance uniform vec3 neck_shift=vec3(0.);
instance uniform vec3 tail_shift=vec3(0.);
varying vec3 local;
varying vec3 pigment;

void vertex() {
	local=VERTEX;
	float pin=COLOR.a*2.-1.;
	VERTEX+=neck_shift*max(0.,pin)+tail_shift*max(0.,-pin);
	pigment=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	if(UV.y>1.5) {
		float span=clamp((VERTEX.x+.129)/.643,.0,1.);
		VERTEX.y+=pluck*.00065*sin(span*3.14159)*sin(TIME*113.+VERTEX.y*338.);
	}
}

void fragment() {
	vec3 colour=pigment;
	float kind=UV.y;
	float shine=.0;
	float metal=clamp(kind,.0,.91);
	if(kind<-.5) {
		// Subtle longitudinal pores disappear before they alias at distance.
		float knot=local.y*18.-local.x*7.7;
		float grain=local.y*1511.+.6*sin(local.y*77.+.4*sin(knot))+sin(knot)*1.3;
		if(kind< -1.5) grain=local.z*1521.+local.x*27.+.7*sin(local.z*261.+knot);
		if(kind< -2.5) grain=local.y*1239.+1.16*sin(knot*.78+.6*sin(164.*local.y));
		float pores=.63*sin(grain)+.24*sin(grain*1.783)+.13*sin(grain*4.143);
		pores*=1.-smoothstep(.85,4.6,fwidth(grain));
		colour*=1.+pores*.086;
		if(kind> -1.5) {
			vec3 tint=mix(vec3(1.06,1.15,1.29),vec3(.833,.52,.36),stain);
			colour*=tint;
			colour*=.977+.023*sin(local.y*70.);
			// Cast contact shadows below the bridge and around the rosette.
			colour*=.69+.31*smoothstep(.046,.054,length(local.xy));
			colour*=.78+.22*smoothstep(.012,.029,abs(local.x+.13)+max(.0,abs(local.y)-.077));
		}
		if(kind< -3.5) {
			float mottling=sin(local.x*249.+2.8*sin(local.y*168.)+sin(knot))
				+sin(local.y*149.+1.5*sin(local.x*181.));
			colour*=1.+.278*mottling*(1.-smoothstep(.25,2.,fwidth(mottling)));
		}
		shine=.32;
	}
	if(kind>1.5) colour*=.74+.26*smoothstep(.08,.92,abs(dot(VIEW,NORMAL)));
	ALBEDO=colour;
	METALLIC=metal;
	ROUGHNESS=UV.x;
	SPECULAR=.267+.23*metal;
	CLEARCOAT=shine;
	CLEARCOAT_ROUGHNESS=.23;
	RADIANCE=vec4(vec3(.0),.48*(1.-metal));
}
