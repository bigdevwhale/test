shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_prepass_alpha;

varying flat float part;
varying flat float kind;
varying float radius;
varying float sheen;

void vertex(){
	part=COLOR.r;
	kind=INSTANCE_CUSTOM.y;
	radius=COLOR.g;
	sheen=0.;
	if(part>.56){
		// The hind pair leads through a short counter-stroke while hovering.
		float side=sign(VERTEX.x);
		float hind=step(.73,part);
		float phase=6.283185*(INSTANCE_CUSTOM.x+(.36-.23*INSTANCE_CUSTOM.w)*hind-.043*radius);
		float angle=.079+(.315+.151*INSTANCE_CUSTOM.z)*sin(phase);
		float x=abs(VERTEX.x)-.0015;
		VERTEX.x=side*(.0015+x*cos(angle));
		VERTEX.y+=x*sin(angle);
		VERTEX.z+=.0036*radius*cos(phase);
		NORMAL=vec3(-side*sin(angle),cos(angle),-.13);
		sheen=abs(dot(MODEL_NORMAL_MATRIX*NORMAL,normalize(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)));
	}
}

void fragment(){
	vec3 ink=vec3(.007,.012,.014);
	vec3 blue=kind<.5?vec3(.017,.609,.95):vec3(.991,.2,.028);
	vec3 c=ink;
	ALPHA=1.;
	if(part<.16){
		float rings=smoothstep(.034,.12,fract(.23*UV.y))*(1.-smoothstep(.8,.911,fract(.23*UV.y)));
		if(UV.y<1.)rings=.68+.28*cos(UV.y*2.7);
		c=mix(ink,blue,rings);
	} else if(part<.27){
		c=kind<.5?vec3(.015,.257,.16):vec3(.469,.036,.012);
	} else if(part>.56){
		float dark=step(.81,radius)*step(radius,.922)*step(UV.y,part<.7?-12.1:4.7);
		float edge=smoothstep(.92,.983,radius);
		float skeleton=1.-smoothstep(.02,.076,abs(fract(.69*UV.y+.065*UV.x+.22*sin(.45*UV.x))-.5));
		c=mix(vec3(.425,.607,.538),vec3(.874,.827,.631),sheen);
		c=mix(c,ink,max(dark,.64*edge));
		ALPHA=.149+.109*skeleton+.311*edge+.41*dark+.303*pow(1.-sheen,2.);
		BACKLIGHT=c*.67;
	}
	ALBEDO=c;
	EMISSION=c*.088;
	ROUGHNESS=part<.27?.325:.256;
	SPECULAR=.347;
}
