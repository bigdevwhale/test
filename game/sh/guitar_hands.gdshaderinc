// The original hand's longitudinal coordinate parameterises each finger.
// The four fingertip islands move along their own three-joint curves. All
// measurements are in metres in a 1.748 m tall performer's palm frame.
void fret_hand(inout vec3 vertex,inout vec3 normal,vec2 atlas_uv,vec3 knuckle,int slot) {
	vec4 fit=texelFetch(resident_state,ivec2(22,slot),0);
	knuckle.x=-knuckle.x;
	vec3 local=(vertex-knuckle)/fit.x;
	bool thumb=(atlas_uv.x<.118 && atlas_uv.y>.907 && atlas_uv.y<.973) ||
		(atlas_uv.x>.765 && atlas_uv.x<.831 && atlas_uv.y>.611 && atlas_uv.y<.683);
	float depth=-local.y;
	if (thumb) {
		// The supporting thumb is on the other side of the fingerboard.
		vec3 anchor=texelFetch(resident_state,ivec2(35,slot),0).xyz;
		vertex+=fit.x*anchor*smoothstep(-.018,.021,depth);
	} else if (depth>.009) {
		int finger=local.z>.016?0:(local.z>-.011?1:(local.z>-.035?2:3));
		int row=23+finger*3;
		vec3 tip=texelFetch(resident_state,ivec2(row,slot),0).xyz;
		vec3 end=texelFetch(resident_state,ivec2(row+1,slot),0).xyz;
		vec3 outer=texelFetch(resident_state,ivec2(row+2,slot),0).xyz;
		float t=clamp((depth-.009)/(tip.y-.009),0.,1.09);
		float u=1.-t;
		float press=smoothstep(.009,.026,depth);
		vec3 root=vec3(-fit.y,-.009,tip.z);
		vec3 first=root+vec3(.003,-.024,0.);
		vec3 curve=(root*u+3.*first*t)*u*u+(3.*outer*u+end*t)*t*t;
		vec3 slope=(first-root)*u*u+2.*(outer-first)*u*t+(end-outer)*t*t;
		vec2 axis=normalize(slope.xy+vec2(.000001,0.));
		mat2 basis=mat2(vec2(-axis.y,axis.x),-axis);
		vec2 delta=vec2(local.x-mix(root.x,tip.x,t),local.z-tip.z);
		curve.xy+=basis[0]*delta.x*.924;
		curve.z+=delta.y*.892;
		vertex=knuckle+mix(local,curve,press)*fit.x;
		normal.xy=mix(normal.xy,basis*normal.xy,press);
	}
}

void pick_hand(inout vec3 vertex,vec3 original,vec2 atlas_uv,vec3 knuckle,int slot) {
	vec4 fit=texelFetch(resident_state,ivec2(22,slot),0);
	vec3 palm=(original-knuckle)/fit.x;
	bool thumb=(atlas_uv.x>.598 && atlas_uv.y<.549) || (atlas_uv.x>.721 && atlas_uv.y<.688);
	float contact=smoothstep(-.008,.022,-palm.y)*smoothstep(.006,.024,palm.z);
	if (thumb) vertex+=vec3(.028-fit.z,-.002,.013+fit.z*.34)*contact*fit.x;
	else if (palm.z>.016) vertex.z-=(.008-fit.z*.35)*fit.x*smoothstep(.018,.056,-palm.y);
}
