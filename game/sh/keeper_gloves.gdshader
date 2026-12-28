shader_type spatial;
render_mode cull_disabled;
// Same row, wrist and palm as the underlying figure. Both grips arrive
// in the person's local space after the elbow solve, before scene scaling.
uniform sampler2D resident_state : filter_nearest, repeat_disable;
instance uniform vec3 grip_high : instance_index(0);
instance uniform vec3 grip_low : instance_index(1);
varying vec3 pattern;
varying float cuff;
varying float winter;

mat4 arm_frame(int column,int row) {
	return mat4(texelFetch(resident_state,ivec2(column,row),0),
		texelFetch(resident_state,ivec2(column+1,row),0),
		texelFetch(resident_state,ivec2(column+2,row),0),vec4(0.,0.,0.,1.));
}

mat2 rotate(float a) {
	return mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
}

void vertex() {
	int row=int(floor(INSTANCE_CUSTOM.x));
	float side=UV2.y;
	vec3 knuckle=vec3(UV,UV2.x);
	float size=clamp(knuckle.y/.78,.68,1.18);
	vec3 local=vec3(-side*VERTEX.x,VERTEX.yz)-knuckle;
	pattern=local/size;
	cuff=pattern.y;
	winter=step(1024.,INSTANCE_CUSTOM.y);
	vec4 weights=CUSTOM1;
	vec4 bones=floor(CUSTOM0*255.+.5);
	float hand=side>.0?8.:16.;
	float influence=dot(weights,vec4(equal(bones,vec4(hand))));
	vec4 curled=texelFetch(resident_state,ivec2(2,row),0);
	float grip=side>.0?curled.x:curled.y;
	float d=max(.0,-local.y);
	if (bones.x==hand && weights.x>.5 && d>.0 && grip>.0) {
		float r=.023*size/grip;
		float bend=min(3.64,d/r);
		float relaxed=.24+.175*smoothstep(-.012,.025,-pattern.z);
		vec2 curve=rotate(-bend)*vec2(local.x-relaxed*d*grip-r,.0);
		VERTEX.xy=vec2(-side*(knuckle.x+r+curve.x),knuckle.y+curve.y);
		NORMAL.xy=rotate(bend*side)*NORMAL.xy;
	}
	int column=side>.0?9:18;
	mat4 bone=arm_frame(column,row)*influence+arm_frame(column-3,row)*(1.-influence);
	VERTEX=(vec4(VERTEX,1.)*bone).xyz;
	NORMAL=normalize((vec4(NORMAL,.0)*bone).xyz);
	vec3 torso=texelFetch(resident_state,ivec2(21,row),0).xyz;
	mat2 dip=rotate(-torso.x),turn=rotate(torso.y);
	VERTEX.y-=torso.z;
	VERTEX.yz=dip*VERTEX.yz;
	VERTEX.xz=turn*VERTEX.xz;
	NORMAL.yz=dip*NORMAL.yz;
	NORMAL.xz=turn*NORMAL.xz;
	VERTEX.y+=torso.z;
	float band=smoothstep(.061,.079,cuff)*(1.-smoothstep(.102,.117,cuff));
	VERTEX+=NORMAL*size*(mix(.0036,.0041,winter)+.0039*band);
	// A smooth hard stop where the padded fingers curl onto the pole.
	vec3 axis=normalize(grip_high-grip_low+vec3(.0,.0001,.0));
	vec3 delta=VERTEX-(side>.0?grip_high:grip_low);
	vec3 off=delta-axis*dot(delta,axis);
	float len=max(.00001,length(off));
	vec3 outward=off/len;
	float hard=side>.0?.0181:.0163;
	float pad=.0054*smoothstep(-.51,.49,dot(NORMAL,outward));
	float bound=(hard+pad)*size;
	float expand=max(.0,bound-len)*(1.-smoothstep(.027,.069,cuff));
	VERTEX+=outward*expand;
	NORMAL=normalize(NORMAL+.24*outward*smoothstep(.0,.006,expand));
}

void fragment() {
	if (cuff>.103)discard;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float outside=smoothstep(-.005,.014,-pattern.x);
	float knit=smoothstep(-.018,.007,pattern.y);
	float hem=smoothstep(.066,.077,cuff);
	float tape=smoothstep(.0,.001,min(.086-cuff,cuff-.081));
	vec3 rubber=mix(vec3(.021,.036,.043),vec3(.022,.019,.016),winter);
	vec3 canvas=mix(vec3(.084,.145,.151),vec3(.174,.228,.201),outside);
	canvas=mix(canvas,canvas*vec3(.48,.36,.33),winter);
	vec3 colour=mix(rubber,canvas,knit);
	colour=mix(colour,vec3(.025,.038,.045),hem);
	colour=mix(colour,vec3(.756,.217,.022),tape);
	float weave=sin(pattern.z*1640.)*sin(pattern.y*2143.);
	float ribs=sin(pattern.z*1013.+pattern.x*891.);
	float near=1.-smoothstep(1.6,4.2,length(VERTEX));
	float light=.754+.245*clamp(dot(n,VIEW),.0,1.);
	NORMAL=n;
	ALBEDO=colour*light*(1.+near*(weave*.077+hem*ribs*.139));
	ROUGHNESS=.655+.204*knit;
	SPECULAR=.241-.096*knit;
	RADIANCE=vec4(vec3(.0),.78);
}

