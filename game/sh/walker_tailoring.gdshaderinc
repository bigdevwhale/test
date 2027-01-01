// Cloth response in the just-posed figure. This stage sees both the measured
// walk and the final foot placement on slopes and steps. The torso, hands,
// skin, shoes and soles are never displaced here.
void bench_contact(inout vec3 p,inout vec3 n,float seat,float scale) {
	// Park seat slats top out at 437.5 mm. The trailing coat panels turn
	// underneath the pelvis as the wearer lowers onto the wood. Their
	// outermost rows can hang freely in front of the edge.
	float plane=.4369/max(scale,.75);
	if (p.y>plane+.071 || p.y<plane-.208 || abs(p.z)>.284) return;
	float pad=smoothstep(.57,.987,seat)*(1.-smoothstep(.187,.284,abs(p.z)));
	float height=p.y-plane;
	float settle=min(.012,max(.0,height))*(1.-smoothstep(.01,.064,height));
	float squeeze=max(.0,-height);
	p.y+=pad*(squeeze-settle);
	float gather=squeeze*pad;
	p.z+=gather*clamp(2.84*p.z,-.39,.51);
	p.x+=gather*clamp(1.37*p.x,-.16,.16);
	n=normalize(mix(n,vec3(.0,-1.,.0),.55*smoothstep(.0,.049,gather)));
}

void lap_padding(inout vec3 p,inout vec3 n,float seat,float season,float kind) {
	// Thick quilt and the doubled front of a long coat settle under
	// the forearms. Leave the centre fastening and the free hem loose.
	if (p.y<.51 || p.y>.719 || p.z<.095 || p.z>.307) return;
	bool quilt=kind==7. || kind==19.;
	bool wool=kind==6. || kind==18.;
	float depth=season==1.?(wool?.011:(quilt?.006:0.)):
		((quilt || kind==4.)?.015:((kind==6. || kind==10. || kind==21.)?.009:0.));
	if (depth<=.0) return;
	float u=abs(p.x)-.111;
	float v=p.z-.194;
	float press=depth*smoothstep(.72,.989,seat)*smoothstep(.51,.588,p.y)*(1.-smoothstep(.654,.719,p.y));
	press*=1.-smoothstep(.029,.092,abs(u));
	press*=1.-smoothstep(.028,.099,abs(v));
	p.y-=press;
	n=normalize(n-press*vec3(sign(p.x)*u*288.,.0,v*275.));
}

void trouser_knee(inout vec3 p,inout vec3 n,inout vec2 tension,
		vec3 rest,mat4 frame,float height,float pace) {
	vec3 q=rest/height;
	if (q.y<.078 || q.y>.371) return;
	float side=abs(q.x);
	vec3 axis=vec3(frame[0].y,frame[1].y,frame[2].y);
	// In the blend between two rigid rotations, the axis shortens in
	// proportion to the difference between thigh and shin angles.
	float compression=sqrt(max(.0,1.-dot(axis,axis)));
	float bend=clamp(2.87*compression+.39*max(.0,axis.z),.0,1.);
	float roll=clamp(-axis.z*2.08,-1.,1.);
	float knee=smoothstep(.193,.249,q.y)*(1.-smoothstep(.275,.366,q.y));
	float calf=smoothstep(.079,.119,q.y)*(1.-smoothstep(.152,.208,q.y));
	float front=smoothstep(-.032,.023,q.z);
	float bias=(q.y-.266)+.24*(side-.056)+.201*q.z+.006*roll;
	float line=bias*163.;
	float fold=sin(line)+.26*sin(2.*line+.3);
	float pinch=knee*bend*(1.-front)*.0097;
	float stack=calf*max(.0,axis.z)*.0063;
	float pressure=pace*(pinch+stack);
	float slide=smoothstep(.012,.036,side);
	float depth=pressure*slide;
	vec3 rest_axis=vec3(q.x-sign(q.x)*.055,.0,q.z+.004);
	vec3 direction=(vec4(rest_axis,0.)*frame).xyz;
	direction*=inversesqrt(max(.000053,dot(direction,direction)));
	p+=direction*(depth*fold);
	p+=axis*(.0048*knee*front*bend*pace-.0023*depth*sin(line));
	n=normalize(n-axis*depth*(66.*cos(line)+27.*cos(2.*line+.3)));
	tension=mix(tension,vec2(roll,.24+.88*bend),.71*pace);
}

// Horizontal section of the moving calf. These are the ankle and knee
// centres in stature units for all five summer skirts. Sample at the
// height of the actual hem, including any extra length of this dress.
vec2 calf_contact(vec3 q,mat4 shin,float height,float side) {
	vec3 a=(vec4(height*vec3(side*.052,.287,.0027),1.)*shin).xyz/height;
	vec3 b=(vec4(height*vec3(side*.051,.052,-.0055),1.)*shin).xyz/height;
	float drop=max(.068,a.y-b.y);
	float t=clamp((a.y-q.y)/drop,.0,.76);
	vec3 at=mix(a,b,t);
	// A slice across an inclined shin is elliptical. Allow enough depth
	// when the ankle lifts behind the knee and the leg crosses the seam.
	float slope=clamp((a.z-b.z)/drop,.0,1.54);
	float depth=(.048+smoothstep(.0,.24,t)*.008)*sqrt(1.+slope*slope);
	// A slack fold beside the supporting calf runs almost to the side
	// seam. Taper the force between the legs and above the knee.
	float width=abs(q.x-at.x);
	float influence=1.-smoothstep(.063,.153,width);
	influence*=1.-smoothstep(.008,.094,q.y-a.y);
	float pressure=q.z-at.z+depth+.011-.83*width*width;
	// Let the cloth glide upwards along the slope of the shin. Pushing
	// only horizontally would stretch one long point out of the hem.
	float lift=.54*slope;
	float outward=.5*(pressure+sqrt(pressure*pressure+.00058));
	return vec2(lift,1.)*(outward*influence/(1.+lift*slope));
}

// Advance the cloth over the leading knee, drag the opposite side back and
// let its weight carry it across the centre line. The first moving row is
// below the hips. Both leaves, their lining and the zip share the same bend.
void loose_hem(inout vec3 p,inout vec3 n,vec3 rest,vec4 rows,vec4 act,
		float height,float phase,bool skirt) {
	vec3 q=rest/height;
	float free=1.-smoothstep(skirt?.299:.382,skirt?.496:.518,q.y);
	if (free<.001 || q.y<.201) return;
	mat4 left=bone_at(9.,rows,act);
	mat4 right=bone_at(17.,rows,act);
	float l=dot(vec4(vec3(.053,.277,.0)*height,1.),left[2]);
	float r=dot(vec4(vec3(-.053,.277,.0)*height,1.),right[2]);
	float stride=clamp((l-r)*3.78/height,-1.,1.);
	float side=smoothstep(-.083,.083,q.x)*2.-1.;
	float outer=smoothstep(.021,.116,abs(q.x));
	float front=smoothstep(-.053,.067,q.z)*2.-1.;
	float foot=stride*side;
	float flex=free*(skirt?1.:.56)*rows.z;
	float flutter=sin(phase*6.283185-1.42+.93*free);
	float sweep=(.74*stride+.26*flutter);
	// Height rises over the knee while the unladen side hangs deeper.
	// Soft contact at the front stretches into long diagonal folds.
	float over=max(.0,foot*front);
	float seam=1.-.63*outer;
	float bow=front*(.014+.011*seam)*abs(stride);
	float twist=.021*foot+.009*sweep*side*outer;
	p.z+=flex*(skirt?.62:1.)*(bow+twist);
	// Each side follows its own leg, which folds a skirt into two trouser
	// legs. Cloth spans the stride instead: the front of both sides is
	// carried by the leading leg, the back by the trailing one.
	float ahead=.5*(1.-front*side*clamp(stride*4.,-1.,1.));
	float lever=clamp((.505-q.y)*4.4,.0,1.2);
	p.z+=front*abs(l-r)*lever*ahead*(skirt?.70:.42)*smoothstep(.0,.5,rows.z);
	p.y+=flex*(over*(skirt?.012:.026)+.007*flutter*side-.006*outer);
	p.x+=flex*(.021*sweep+.017*front*stride);
	if (skirt && q.z<.047 && q.y<.402) {
		vec3 sample_at=p/height;
		vec2 clearance=max(calf_contact(sample_at,bone_at(10.,rows,act),height,1.),
			calf_contact(sample_at,bone_at(18.,rows,act),height,-1.));
		float contact=1.-smoothstep(-.025,.047,q.z);
		p.yz+=height*contact*min(vec2(.092,.21),clearance)*vec2(.943,-.967)*smoothstep(.0,.441,rows.z);
		n.y-=contact*clearance.y*1.23;
	}
	n.x-=n.z*.193*sweep*flex*(1.-outer);
	n.y+=n.z*(.086*foot+.071*front*abs(stride))*flex;
	n=normalize(n);
}
