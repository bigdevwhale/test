shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Small isolated surface on the catch. UV is (x,y) in metres before
// the rig resizes the specimen. The staggered rows follow the lateral line.
uniform int species=0;
varying vec3 pigment;

void vertex() {
	pigment=pow(clamp(COLOR.rgb,vec3(.001),vec3(1.)),vec3(2.2));
}
float seed(vec2 i){
	vec3 p=fract(vec3(i.xyx)*vec3(.103,.613,.749));
	p += dot(p,p.yzx+36.727);
	return fract((p.x+p.y)*p.z);
}

void fragment() {
	vec2 g=UV;
	float x=g.x;
	float y=g.y;
	float t=species==0?.0094:(species==1?.0053:.0038);
	float taper=1.+.39*smoothstep(.052,.14,abs(x));
	vec2 tiles=vec2(x,g.y*taper+.007*cos(x*18.)-.014*x)/t;
	tiles.y*=1.24;
	vec2 row=floor(tiles);
	tiles.x+=mod(row.y,2.)*.5;
	vec2 id=floor(tiles);
	vec2 d=fract(tiles)-.5;
	float a=seed(id);
	float b=seed(id+vec2(4.2,46.6));
	float u=d.x+.201-d.y*d.y*1.05;
	u=fract(u+.5)-.5;
	float rim=1.-smoothstep(.0,.18,abs(u+.425));
	float e=smoothstep(.43,.5,abs(d.y));
	float arc=max(rim*.95,e*.62);
	float edge=smoothstep(.082,.27,u)*(1.-smoothstep(.29,.49,u));
	float hide=smoothstep(.055,.078,x);
	float narrow=1.-smoothstep(.4,.99,abs(tiles.y)*.112);
	float amplitude=(1.-hide)*(1.-smoothstep(.39,1.32,length(fwidth(tiles))));
	if(species==2)amplitude*=.495;
	vec3 ink=pigment;
	if(species==1){
		// Dark green vertical saddles on a European perch.
		float r=(x+.1+.0046*sin(93.*x+41.*y)-.097*y)*177.;
		float bands=smoothstep(.19,.62,sin(r)+y*16.)*smoothstep(-.037,.018,y+.008*sin(123.*x));
		ink*=mix(vec3(1.),vec3(.263,.298,.31),bands*(1.-hide));
	}
	float spots=seed(floor(vec2(x,y)*1095.));
	float line=1.-smoothstep(.00035,.00149,abs(y-.004*cos(31.*x)+.003));
	ink*=1.+amplitude*(.279*(a-.5)+.185*edge-.353*arc-.348*line*b)+.036*(spots-.5);
	float sheen=pow(max(1.-clamp(dot(NORMAL,VIEW),0.,1.),0.),2.);
	vec3 iridescence=mix(vec3(.937,1.,1.16),vec3(1.046,.985,.895),b);
	ALBEDO=ink*mix(vec3(1.),iridescence,amplitude)+sheen*vec3(.014,.028,.025);
	// The overlap of each scale is a little rougher than its polished centre.
	float height=.00023*amplitude*(.23*a+edge*.372-arc+.72*u+.09*spots);
	vec3 dpdx=dFdx(VERTEX),dpdy=dFdy(VERTEX);
	vec3 r1=cross(dpdy,NORMAL);
	vec3 r2=cross(NORMAL,dpdx);
	float det=dot(dpdx,r1);
	vec3 grad=(dFdx(height)*r1+dFdy(height)*r2)*sign(det)/max(1.e-10,abs(det));
	NORMAL=normalize(NORMAL-clamp(grad,vec3(-.25),vec3(.25)));
	ROUGHNESS=.257+amplitude*(.063*arc+.067*a);
	METALLIC=.218+.104*narrow*amplitude;
	SPECULAR=.46;
	BACKLIGHT=ink*.219;
}
