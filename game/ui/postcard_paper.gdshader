shader_type canvas_item;
render_mode unshaded;

// A cloth case around two separate signatures. All distances are canvas points.
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float fibre(vec2 p){
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	p=floor(p);
	return mix(mix(hash(p),hash(p+vec2(1.,0.)),t.x),
		mix(hash(p+vec2(0.,1.)),hash(p+1.),t.x),t.y);
}
float rect(vec2 p, vec2 h,float r) {
	vec2 d=abs(p)-h+r;
	return min(max(d.x,d.y),0.)+length(max(d,vec2(0.)))-r;
}
float line(float d,float centre,float width) {
	return 1.-smoothstep(.0,width,abs(d-centre));
}
void fragment(){
	vec2 p=(UV-.5)*vec2(1920.,1080.);
	vec2 a=abs(p);
	float grain=hash(floor(UV*vec2(1920.,1080.)))-.5;
	float wear=fibre(p*.027)-.5;
	float cloth=rect(p,vec2(762.,431.),24.);
	float shadow=rect(p-vec2(6.,18.),vec2(762.,431.),21.);
	vec4 col=vec4(.019,.046,.039,.71*(1.-smoothstep(-2.,43.,shadow)));
	if(cloth<=.0){
		float thread=sin(p.x*3.1)*sin(p.y*2.7);
		float edge=line(cloth,-4.,3.)*.45+line(cloth,-13.,1.4)*.26;
		vec3 cover=vec3(.136,.225,.21)+grain*.066+thread*.025+wear*.08;
		cover+=vec3(.52,.38,.184)*edge;
		float seam=1.-smoothstep(1.,1.75,abs(cloth+9.));
		float path=a.x>a.y+331.?a.y:a.x;
		cover+=seam*vec3(.47,.32,.151)*step(2.1,mod(path,9.7));
		cover=mix(cover,vec3(.48,.26,.115)+grain*.09,line(a.x,24.,.89));
		float brass=smoothstep(1131.,1133.,a.x+a.y);
		float lip=line(cloth,-3.,2.)*.315+line(a.x+a.y,1137.,2.8)*.127;
		cover=mix(cover,vec3(.64,.421,.192)*(.94+wear*.29+grain*.23)+lip,brass);
		cover*=1.-.33*smoothstep(-3.,.0,cloth);
		col=vec4(cover,1.);
	}
	float x=a.x;
	// Staggered pages cast slender shadows on the ones below.
	float edge=rect(p-vec2(.0,6.),vec2(737.,412.),12.);
	if(edge<.0){
		float stripe=.49+.51*cos(edge*2.66+wear*.56);
		col=vec4(vec3(.64,.523,.34)*(.86+.24*stripe)+grain*.081,1.);
	}
	float leaf=rect(p+vec2(.0,4.),vec2(726.,405.),10.);
	leaf+=sin(x*.012)*1.23+wear*.43+grain*.51;
	if(leaf<.0){
		float light=.982+.025*cos((x-121.)*.0062)+.014*(.5-UV.y);
		float speck=fibre(p*.532)-.5;
		float patch=fibre(p*.007)-.5;
		vec3 paper=vec3(.928,.854,.715)+grain*.037+wear*.019+speck*.039+patch*.026;
		float border=smoothstep(-42.,0.,leaf);
		paper-=vec3(.036,.054,.084)*border;
		paper-=vec3(.26,.26,.22)*smoothstep(-3.,-1.,leaf);
		// Concavity of the hinge, slightly lifted adjacent paper and flyleaf.
		float valley=exp(-x*.024)*.232+exp(-x*.25)*.425;
		light+=.058*exp(-abs(x-85.)*.014);
		paper*=light-valley;
		paper*=1.-.11*line(x,20.,2.1);
		paper+=line(x,23.,2.3)*.039;
		paper-=vec3(.082,.069,.061)*line(leaf,-17.,1.1);
		col=vec4(paper,1.);
	}
	COLOR=col;
}
