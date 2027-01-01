// Millimetres at each side of the hips, waist, upper chest and the
// front of the abdomen. A resident keeps these proportions when changing
// layers. The small variation within each row depends on their palette.
const vec4 FRAME_SHAPE[28]={
	vec4(-1., -4.,14., -4.),vec4( 1., -1.,10., -4.),vec4( 6., 16.,16., 21.),vec4( 3., -2.,23., -2.),
	vec4(-3.,  7., 6., 11.),vec4( 5.,  7.,10.,  4.),vec4(-3., 13.,14.,  4.),vec4(10., 16., 9.,  5.),
	vec4(10., 21.,16., 17.),vec4(-3., 13., 7., 12.),vec4( 5., 13., 8., 10.),vec4(-4., -7.,13., -9.),
	vec4( 3.,  3.,18.,  4.),vec4(-5.,  1.,10., -4.),vec4( 2., 16., 7., 19.),vec4(-1., -3.,12., -5.),
	vec4( 4., 11.,19., 11.),vec4( 1., 10.,10., -4.),vec4(11., 17.,18.,  9.),vec4( 2.,  6., 9.,  5.),
	vec4(-2., 12.,11.,  6.),vec4(-5.,  8., 4.,  9.),vec4( 8., 15.,15.,  7.),vec4(-2., -4., 5., -4.),
	vec4( 0.,  2., 1.,  3.),vec4( 2.,  2., 4.,  1.),vec4(-2.,  0., 2., -2.),vec4(-1., -3., 1.,  0.)
};

// Return a bell and its derivative with respect to normalized height.
vec2 section_at(float h,float center,float span_y) {
	float t=(h-center)/span_y;
	float bell=max(0.,1.-t*t);
	return vec2(bell*bell,-4.*t*bell/span_y);
}

void build_frame(inout vec3 p,inout vec3 n,vec3 bind_at,vec4 joints,vec4 weights,
		float identity,float neck,float seated) {
	if (joints.x>20. || bind_at.y<.38 || bind_at.y>neck || neck<.6) return;
	int k=clamp(int(identity/16.),0,27);
	float inv_h=(k>23?.869:.883)/neck;
	float h=bind_at.y*inv_h;
	if (h<.304 || h>.873) return;
	vec3 shape=fract((identity+3.1)*vec3(.4549,.7386,.1761))*2.-1.;
	bool woman=(k>=5 && k<=10) || (k>=17 && k<=22);
	float adult=k>22?.48:1.;
	// A person's palette also seeds their build. Vary the waist and
	// abdomen together but keep chest, shoulder and hip widths independent.
	vec4 mm=FRAME_SHAPE[k]+adult*vec4(6.6*shape.x,8.9*shape.y,6.8*shape.z,11.4*shape.y);
	// The chair fixes the back of the pelvis. A high seated knee must
	// still carry a sleeve or the hands resting on it.
	vec2 hip=section_at(h,.512,.201)*(1.-.77*seated);
	vec2 waist=section_at(h,.631,.134);
	vec2 chest=section_at(h,.751,.127);
	vec2 yoke=section_at(h,.789,.096);
	vec2 belly=section_at(h,.606,.152);
	vec4 arms=step(vec4(6.),joints)-step(vec4(9.),joints)+step(vec4(14.),joints)-step(vec4(17.),joints);
	float arm=dot(arms,weights);
	float free=1.-arm*(1.-smoothstep(.659,.787,h));
	float size=.001*clamp(.65*neck,.72,1.055);
	// Ease along each clavicle is independent of bust size. A continuous
	// curve carries the change down the deltoid to an unchanged elbow.
	// The shared rig has a man's clavicles. Bring the deltoids of the women
	// and the children in, or a T-shirt looks stuffed at both shoulders.
	vec2 shoulders=yoke*adult*(woman?-9.5+2.5*shape.x:k>22?-9.+2.6*shape.x:4.4+2.6*shape.x);
	float cap=smoothstep(.031,.102,abs(bind_at.x)*inv_h);
	vec2 breadth=size*(free*(hip*mm.x+waist*mm.y+chest*mm.z)+cap*shoulders);
	vec2 depth=size*(1.-arm)*(belly*mm.w+.58*chest*mm.z+.61*hip*mm.x);
	// Avoid displacing seams apart by using one continuous map in bind
	// space, including the straps and any visible skin under the fabric.
	float lateral=inv_h*10.15;
	float sagittal=inv_h*11.87;
	float across=clamp(bind_at.x*lateral,-1.23,1.23);
	float front=clamp((bind_at.z-.022)*sagittal,-.76,1.11);
	p.x+=across*breadth.x;
	p.z+=front*depth.x;
	n.x/=1.+breadth.x*lateral*(1.-smoothstep(1.13,1.32,abs(across)));
	n.z/=1.+depth.x*sagittal*(1.-smoothstep(.89,1.21,abs(front)));
	n.y-=inv_h*(across*breadth.y*n.x+front*depth.y*n.z);
	if (arm>.01 && h>.507 && h<.799) {
		// Shape the forearm, elbow and upper arm as a continuous volume.
		// No movement at the wrist, where a watch or held item may sit.
		bool small=woman || k>=23;
		float build=clamp(.281+.018*mm.z+.011*mm.y+.124*shape.x,.1,.79);
		float axis_x=(small?.101:.11)+.145*(.7-h);
		float axis_z=(k>=24?-.017:small?-.002:.011)+max(.0,.665-h)*.16;
		vec2 local=vec2(bind_at.x*inv_h-sign(bind_at.x)*axis_x,bind_at.z*inv_h-axis_z);
		vec2 fore=section_at(h,.599,.074);
		vec2 biceps=section_at(h,.702,.074);
		vec2 elbow=section_at(h,.653,.037);
		vec2 volume=(fore*(.033+.126*build)+biceps*(.011+.162*build)-elbow*.064)*arm*adult;
		p.xz+=local*volume.x/inv_h;
		n.xz/=1.+volume.x;
		n.y-=dot(local,n.xz)*volume.y;
	}
	n=normalize(n);
}
