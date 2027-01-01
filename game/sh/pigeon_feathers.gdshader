shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Per bird: wing extension, blink, tail spread, winter fluff, then fifteen
// affine frames. One shared skin buffer feeds all three distance levels.
uniform vec4 poses[1104];
varying vec3 rest;
varying flat vec3 colours;
varying flat float slot;
varying float individual;
varying flat float extension;
varying vec3 unfolded;

void vertex() {
	int base = int(INSTANCE_CUSTOM.r+.5)*46;
	vec4 motion = poses[base];
	colours = INSTANCE_CUSTOM.gba;
	rest = VERTEX;
	unfolded = CUSTOM1.xyz;
	extension = motion.x;
	slot = floor(255.*CUSTOM0.x+.5);
	individual = CUSTOM2.a;
	if (slot == 0.) {
		float poof = smoothstep(.042,.083,rest.y)*(1.-smoothstep(.143,.186,rest.y));
		VERTEX += NORMAL*(.0042*motion.w*poof);
	}
	if (slot >= 1. && slot < 5.) {
		VERTEX.y = mix(VERTEX.y,.2027,motion.y*(slot == 1. ? .762 : .988));
		VERTEX.x *= 1.-motion.y*.083;
	}
	if (slot >= 12.) {
		// With the elbow flexed the primaries lift off the back first.
		float open = motion.x;
		float gap = distance(CUSTOM1.xyz, VERTEX);
		VERTEX = mix(VERTEX, CUSTOM1.xyz, open);
		VERTEX.y += .507*gap*open*(1.-open);
		NORMAL = normalize(mix(NORMAL, CUSTOM2.xyz*2.-1.,open));
	} else if (slot == 11.) {
		float side = individual*2.-1.;
		float fan = motion.z*UV.x;
		VERTEX.x += side*.077*fan;
		VERTEX.z += fan*side*side*.029;
		VERTEX.y -= fan*side*side*.008;
	}
	int a = base+1+int(255.*CUSTOM0.y+.5)*3;
	vec4 r0 = poses[a];
	vec4 r1 = poses[a+1];
	vec4 r2 = poses[a+2];
	if (CUSTOM0.w>.0) {
		int b = base+1+int(255.*CUSTOM0.z+.5)*3;
		r0 = mix(r0, poses[b], CUSTOM0.w);
		r1 = mix(r1, poses[b+1], CUSTOM0.w);
		r2 = mix(r2, poses[b+2], CUSTOM0.w);
	}
	vec4 p = vec4(VERTEX,1.);
	VERTEX = vec3(dot(r0,p),dot(r1,p),dot(r2,p));
	NORMAL = normalize(vec3(dot(r0.xyz,NORMAL),dot(r1.xyz,NORMAL),dot(r2.xyz,NORMAL)));
	if (abs(PROJECTION_MATRIX[3].w) > .001) {
		vec3 ray = normalize(transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.));
		VERTEX -= ray*min(.218,max(.0,VERTEX.y-.006)*.86);
	}
}

float hash3(vec3 p) {
	p=fract(p*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}

float flecks(vec3 p) {
	vec3 i = floor(p);
	vec3 t = fract(p);
	t = t*t*(3.-2.*t);
	vec3 x = vec3(1.,0.,0.);
	float a = mix(mix(hash3(i),hash3(i+x),t.x),mix(hash3(i+x.yxz),hash3(i+x+x.yxz),t.x),t.y);
	i.z += 1.;
	float b = mix(mix(hash3(i),hash3(i+x),t.x),mix(hash3(i+x.yxz),hash3(i+x+x.yxz),t.x),t.y);
	return mix(a,b,t.z);
}

void fragment() {
	float kind = colours.x;
	float seed = colours.y;
	float fine = 1.-smoothstep(1.63,6.21,length(VERTEX));
	// When unfolded, the scapular contour turns over the leading edge.
	// Keep the appropriate side of each thin vane facing the viewer.
	if (slot >= 12. && dot(VIEW,NORMAL)<.0) NORMAL = -NORMAL;
	float face = clamp(dot(VIEW,NORMAL),0.,1.);
	float gloss = .148;
	float rough = .839;
	vec3 ink = vec3(.129,.145,.181);
	vec3 blue = vec3(.579,.614,.656);
	vec3 dark = vec3(.241,.267,.33);
	vec3 pale = vec3(.867,.854,.818);
	bool check = kind>.5 && kind<1.5;
	bool snow = kind>1.5 && kind<2.5;
	bool rust = kind>2.5 && kind<3.5;
	bool pied = kind>3.5;
	if (check) {
		blue = vec3(.416,.433,.497);
		dark = vec3(.217,.219,.268);
	}
	if (rust) {
		blue = vec3(.716,.558,.464);
		dark = vec3(.474,.263,.206);
		ink = vec3(.368,.176,.134);
	}
	if (snow) {
		blue = vec3(.868,.858,.829);
		dark = vec3(.808,.793,.772);
		ink = vec3(.706,.694,.679);
	}
	vec3 colour=ink;
	if (slot<.5 || slot>10.5) {
		// A little band-limited texture across the shaft and an irregular
		// pattern in the short contour feathers of the head and breast.
		vec3 coat=vec3(rest.x*118.,rest.y*93.-rest.z*48.,rest.z*124.);
		float fleck = fine>.0 ? (flecks(coat+seed)-.5)*fine : .0;
		float speck = 0.;
		if (fine>.0) {
			vec3 grain = rest*vec3(630.,810.,620.);
			grain.y += grain.z*.34;
			speck = (flecks(grain)-.5)*fine;
		}
		float pattern=.0;
		if (pied) {
			float blot=flecks(rest*vec3(25.,24.,32.)+seed);
			pattern=smoothstep(.448,.561,blot+fleck*.22);
		}
		// Shared mantle and breast pigment spans the overlapping scapulars.
		float cap=smoothstep(.102,.153,rest.y+rest.z*.174+fleck*.012);
		float bib=smoothstep(.058,.107,-rest.z)*(1.-smoothstep(.006,.026,abs(rest.x)));
		float mantle=smoothstep(.024,.071,-rest.z)*(1.-smoothstep(.024,.052,abs(rest.x)));
		vec3 contour=mix(blue*.92,dark,cap);
		contour=mix(contour,pale,bib*.342);
		contour=mix(contour,blue*.874,mantle*.53);
		contour+=(1.-smoothstep(.074,.131,rest.y))*vec3(.104,.086,.057);
		colour=contour;
		float shaft=abs(UV.y);
		float fold=1.-extension;
		if (slot<.5 || slot>11.5) {
			float stripe_position=-rest.z+.337*(.113-rest.y);
			float flying_position=.049+.516*(-unfolded.z)+.057*abs(unfolded.x);
			float k=mix(stripe_position,flying_position,extension)+.0018*speck;
			float bar=min(abs(k-.053)-.006,abs(k-.083)-.0077);
			float stripe=1.-smoothstep(-.0017,.0025,bar+.0034*fleck);
			if (check) {
				float chess=slot==15. ? smoothstep(.51,.68,UV.x+individual*.51-.246*shaft) : .195;
				stripe=max(stripe,chess);
			}
			vec3 covert=mix(blue,ink,stripe*(snow?.1:.895));
			float shoulder=smoothstep(-.036,.022,rest.z+.7*(rest.y-.133)+fleck*.008);
			float root=1.-smoothstep(.013,.052,abs(rest.x)+fleck*.004);
			float upper=smoothstep(.103,.14,rest.y+fleck*.006);
			float edge=max(shoulder,upper*root);
			edge=max(edge,1.-smoothstep(.071,.088,rest.y+fleck*.006));
			edge=max(edge,root*.81);
			float weight=slot<.5 ? (1.-edge)*fold : 1.-edge*fold;
			colour=mix(contour,covert,weight);
			float folded=smoothstep(.082,.119,-rest.z+.08*(.104-rest.y)+.006*fleck);
			vec3 primary=mix(blue*.698,ink,smoothstep(.093,.69,UV.x)*.847);
			if (snow || rust) primary=mix(blue,pale,.61);
			vec3 tip=mix(ink,blue*.5,.135);
			if (snow || rust) tip=primary*.93;
			colour=mix(colour,tip,folded*fold);
			if (slot==13.) colour=mix(colour,primary,extension);
		}
		if (slot<.5) {
			float neck=smoothstep(.119,.153,rest.y+fleck*.013)*(1.-smoothstep(.174,.197,rest.y+fleck*.013));
			neck*=smoothstep(.008,.047,rest.z);
			// Small scallops run around the neck. Their bronze to violet
			// transition follows the viewing angle and the bend of the neck.
			if (neck>.001) {
				float u=atan(rest.x,rest.z-.05)*4.4;
				float v=rest.y*178.+rest.z*50.;
				float ring=sin(v*6.283+sin(u*6.283)*1.79+fleck*3.);
				float phase=cos(rest.y*104.+rest.z*29.+face*4.9+seed*.04+fleck*.53);
				vec3 jewel=mix(vec3(.085,.445,.347),vec3(.401,.148,.427),smoothstep(-.77,.55,phase));
				if (rust) jewel=mix(jewel,vec3(.741,.369,.251),.54);
				float intensity=neck*(.753+.183*ring*fine)*(snow?.147:1.);
				colour=mix(colour,jewel,intensity);
				rough-=neck*.38;
				gloss+=neck*.142;
			}
			colour+=speck*.06+fleck*.055;
		} else {
			float keel=(1.-smoothstep(.018,.056,shaft))*fine;
			float fringe=smoothstep(.776,1.,shaft);
			float shade=1.;
			if (slot==11.) {
				float root=mix(.975,.0,extension);
				float band=smoothstep(.662,.708,UV.x+fleck*.039);
				vec3 tail_ink=rust ? mix(blue,pale,.407) : ink;
				colour=mix(blue*.78,tail_ink,max(band,root));
				colour=mix(colour,blue*.927,smoothstep(.958,.991,UV.x));
			} else {
				if (slot==14.)colour*=.926;
				if (slot==15.) {
					shade=.909+.153*individual+.073*UV.x;
					shade-=.061*smoothstep(.86,1.,UV.x)+.063*fringe;
				}
			}
			if (slot!=12.) {
				float vane=UV.x*(slot==15.?69.:237.)-shaft*19.;
				float barbs=sin(vane+speck*3.1)*.025*fine;
				shade+=.079*(individual-.5)+barbs+keel*.106-.098*fringe;
			}
			colour=colour*shade+speck*.038+fleck*.024;
		}
		colour=mix(colour,pale+fleck*.035,pattern);
		colour*=colours.z;
	} else if (slot<4.) {
		float depth=length(UV);
		if (slot==1.) {
			colour=(snow||rust) ? vec3(.764,.579,.507) : vec3(.574,.503,.451);
			colour*=.6+.401*smoothstep(.872,1.142,depth);
		} else {
			float spoke=sin(atan(UV.x,UV.y)*41.+depth*2.7)*.053;
			vec3 iris=mix(vec3(.927,.66,.271),vec3(.763,.202,.078),smoothstep(.46,1.,depth));
			iris+=spoke*fine;
			iris*=1.-.749*smoothstep(.829,1.,depth);
			if (snow)iris=mix(iris,vec3(.201,.145,.128),.855);
			colour=mix(vec3(.029,.013,.022),iris,smoothstep(.476,.545,depth));
			rough=.217;
			gloss=.365;
		}
	} else if (slot==4.) {
		colour=vec3(1.,.992,.951);
		EMISSION=vec3(.37);
	} else if (slot<8.) {
		colour=slot==5.?mix(vec3(.183,.143,.164),vec3(.404,.375,.327),UV.x):vec3(.066,.043,.039);
		if (slot==5. && (snow||rust))colour=mix(colour,vec3(.892,.537,.393),.712);
		if (slot==7.) colour=vec3(.834,.826,.803)*(.864+.127*UV.x);
		rough=.637;
	} else {
		colour=slot==10.?vec3(.162,.099,.063):vec3(.696,.267,.251);
		if (slot!=10.) {
			float rings=UV.x*(slot==8.?87.:62.)+sin(UV.y*6.283)*.58;
			colour*=(.949+.097*sin(rings)*fine);
		}
	}
	ALBEDO=pow(clamp(colour,vec3(.011),vec3(.987)),vec3(2.2));
	ROUGHNESS=rough;
	SPECULAR=gloss;
}

