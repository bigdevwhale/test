shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying float mode;
varying float tint;
varying float large;

mat2 turn(float a) {
	return mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
}
void vertex() {
	large=INSTANCE_CUSTOM.x;
	float seed=INSTANCE_CUSTOM.y;
	float look=INSTANCE_CUSTOM.z;
	float dip=smoothstep(.842,.993,.59*sin(.528*TIME+seed)+.43*sin(.842*TIME+.12*seed));
	float lean=UV2.x*(.052*sin(TIME*1.963+seed)-.647*dip);
	vec3 pivot=mix(vec3(0.,.11,.106),vec3(.0,.211,.271),large);
	vec3 v=VERTEX-pivot;
	p=VERTEX;
	v.yz=turn(lean)*v.yz;
	v.xz=turn(look*UV2.y*.429)*v.xz;
	NORMAL.yz=turn(lean)*NORMAL.yz;
	NORMAL.xz=turn(look*UV2.y*.429)*NORMAL.xz;
	VERTEX=pivot+v;
	mode=floor(COLOR.a*16.);
	tint=INSTANCE_CUSTOM.w;
}
void fragment() {
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 c=pow(clamp(COLOR.rgb,vec3(.001),vec3(1.)),vec3(2.2))*clamp(tint,.71,1.);
	float sheen=.025;
	ROUGHNESS=.755;
	SPECULAR=.215;
	float f=max(0.,dot(NORMAL,VIEW));
	BACKLIGHT=vec3(0.);
	if (mode<5.5) {
		float detail=1.-smoothstep(2.94,9.,length(VERTEX));
		float fringe=sin((p.z+.128*p.x+.012*cos(p.y*99.))*1164.);
		c*=1.+.037*fringe*detail;
		if (mode==2.) {
			vec2 cells=vec2(p.z*48.-p.y*12.,p.y*62.);
			cells.x+=mod(floor(cells.y),2.)*.5+.116*sin(p.z*273.);
			vec2 unit=fract(cells)-.5;
			float feather=1.-smoothstep(.068,.328,length(unit*vec2(.849,1.126)));
			c*=1.-feather*.629*detail;
		}
		if (mode==4. || mode==5.) {
			float h=pow(max(0.,1.-f),1.231);
			c+=mix(vec3(.006,.026,.008),vec3(.019,.028,.072),h);
			SPECULAR=.352;
			ROUGHNESS=.457;
		}
		BACKLIGHT=c*.098;
	} else {
		ROUGHNESS=mode==6.?.189:.437;
		SPECULAR=.45;
		sheen=.0;
	}
	c*=.474+.526*smoothstep(.0,.053+.041*large,p.y);
	ALBEDO=clamp(c,vec3(.0),vec3(1.))+pow(1.-clamp(f,0.,1.),4.)*sheen;
}
