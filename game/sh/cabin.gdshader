shader_type spatial;
render_mode cull_disabled;
global uniform float night;
varying flat float trim;
varying flat float move;
varying flat float bus;
varying vec3 local;

void vertex() {
	trim=floor(COLOR.a*32.);
	move=step(.12,fract(INSTANCE_CUSTOM.a));
	bus=step(2.999,floor(fract(INSTANCE_CUSTOM.a)*8.));
	local=VERTEX;
	if (UV2.y>.25 && move>.5) {
		// The driver and the rim share the steering value in the axle state.
		float steer=(floor(mod(fract(INSTANCE_CUSTOM.a)*512.,64.))-32.)/63.;
		float turn=-1.35*steer;
		vec3 shaft=normalize(vec3(.0,-.304,1.));
		vec3 origin=vec3(UV2.y>2. ? .598 : .378,UV2);
		vec3 v=VERTEX-origin;
		float c=cos(turn);
		float s=sin(turn);
		VERTEX=origin+v*c+cross(shaft,v)*s+shaft*dot(shaft,v)*(1.-c);
		NORMAL=NORMAL*c+cross(shaft,NORMAL)*s+shaft*dot(shaft,NORMAL)*(1.-c);
	}
}

void fragment() {
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 c=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	float height=local.y*(1.-.286*bus);
	float light=.325+.502*smoothstep(.57,1.3,height);
	ROUGHNESS=.786;
	SPECULAR=.172;
	if (trim==1.) {
		float weave=sin(local.y*659.)*sin(local.x*539.+local.z*409.);
		c*=1.+weave*.048*(1.-smoothstep(1.,4.7,length(VERTEX)));
	} else if (trim==2.) {
		METALLIC=.673;
		ROUGHNESS=.306;
	} else if (trim==3. || trim==6.) {
		EMISSION=c*(.015+night*1.987)*move;
	} else if (trim==4.) {
		vec2 px=fract(UV*vec2(4.,6.71))-.5;
		float value=1.-smoothstep(.17,.21,length(px));
		c*=value*.63+.36;
		EMISSION=c*move*(.25+night*1.9);
		ROUGHNESS=.167;
	} else if (trim==5.) {
		ROUGHNESS=.25;
	}
	ALBEDO=c*light;
	AO=light;
	if(trim<3.) EMISSION=c*(.056+night*.148)*move;
}
