shader_type spatial;
render_mode cull_disabled;
global uniform float night;
uniform sampler2D faces_m : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D faces_f : source_color,filter_linear_mipmap,repeat_disable;
varying flat float trim;
varying flat float move;
varying flat float bus;
varying vec3 local;
varying vec3 accent;
varying vec2 head_pos;

void vertex() {
	trim=floor(COLOR.a*32.);
	move=step(.12,fract(INSTANCE_CUSTOM.a));
	bus=step(2.999,floor(fract(INSTANCE_CUSTOM.a)*8.));
	local=VERTEX;
	head_pos=UV2;
	accent=INSTANCE_CUSTOM.rgb;
	if (trim>=8. && move<.5) {
		// Collapse occupants for parked vehicles before rasterisation.
		VERTEX=vec3(.0,.47,.0);
	} else if (trim>=16.) {
		float beat=TIME*.751+INSTANCE_CUSTOM.b*8.514+mod(trim,8.)*3.86;
		float turn=.125*sin(beat)*cos(.746*beat)+.035*sin(.426*beat);
		mat2 glance=mat2(vec2(cos(turn),-sin(turn)),vec2(sin(turn),cos(turn)));
		VERTEX.xz=UV2+glance*(VERTEX.xz-UV2);
		NORMAL.xz=glance*NORMAL.xz;
		VERTEX.y+=.003*sin(4.713*beat);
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
	} else if (trim>=24.) {
		float shade=smoothstep(.031,.076,local.z-head_pos.y);
		vec3 portrait=trim>27.5?texture(faces_f,UV).rgb:texture(faces_m,UV).rgb;
		c*=mix(vec3(1.),portrait/vec3(.665,.384,.277),shade);
		ROUGHNESS=.59;
		light+=.234;
	} else if (trim>=8. && trim<16.) {
		c=mix(c,c*min(accent*2.+vec3(.788),vec3(1.33)),.52);
	}
	ALBEDO=c*light;
	AO=light;
	if(trim>=8.) EMISSION=c*vec3(.172,.168,.143)*(.343+night*.367);
	else if(trim<3.) EMISSION=c*(.056+night*.148)*move;
}
