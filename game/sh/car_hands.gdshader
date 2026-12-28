shader_type spatial;
render_mode cull_disabled;
global uniform float night;
global uniform vec4 weather_state;
global uniform vec4 season_mix;
uniform vec2 dial = vec2(.831,3.664);
// Throttle pressure, braking, heel transit, breathing phase.
uniform vec4 support;
varying flat float outfit;

uniform vec3 wrist;
uniform vec2 lengths;
uniform mat3 forearm;
uniform mat3 bicep;
// Side, angular position on the rotating rim, handover, finger pressure.
uniform vec4 grip;
varying vec3 rest;
varying flat float part;

void vertex() {
	rest=VERTEX;
	part=UV2.x;
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	// Match the thresholds of Citizens.draw for resident #0, dye 4.
	float bias=fract(4.*.8873+.157);
	float snow=max(season_mix.w,.938*weather_state.z);
	float wrapped=max(max(1.-season_mix.y,.85*weather_state.y),snow);
	bool winter=snow>.16+.65*bias;
	bool summer=!winter && wrapped<=.115+.728*bias;
	outfit=winter?2.:summer?0.:1.;
	bool watch=part>=10. && part<13.;
	bool bare=part==8. || part==9. || part==13. || watch;
	bool outer=part>=2. && part<5.;
	bool hide=(winter && part==1.) || (outer && summer) ||
		(!summer && bare) || (watch && grip.x>0.);
	if (hide) {
		// Collapse each hidden closed patch before rasterisation. No
		// translucent layers, draw switches or summer cuffs in the coat.
		p=vec3(0.);
	} else if (part<1.5) {
		// During a handover the fingertips loosen while the palm keeps
		// sliding over the side of the wheel. The thumb moves independently.
		float finger=max(.0,UV2.y);
		float thumb=max(.0,-UV2.y);
		float move=finger*(grip.z*.382+.023*grip.w);
		float c=cos(move),s=sin(move);
		mat2 turn=mat2(vec2(c,s),vec2(-s,c));
		p.xz=turn*p.xz;
		n.xz=turn*n.xz;
		// Curl at the distal thumb joint. Lift the whole pad, including
		// its nail, as a spoke passes below it. A flat depth clamp would
		// collapse the nail plate into the skin.
		float spoke_y=cos(grip.x*1.275+grip.y);
		float lift=max(1.-smoothstep(.082,.295,abs(spoke_y)),
			1.-smoothstep(-.969,-.902,spoke_y));
		p.y+=thumb*(.0028*grip.z+.00061*grip.w+grip.x*.00167);
		p.z+=thumb*(.0028*grip.z+.00021*grip.w+.025*lift);
		p.x+=thumb*(.00032*grip.x+.003*lift);
		// tools/car_interior.py uses precisely this section for the grip.
		// The relative angle identifies the actual piece under each digit.
		float arc=asin(clamp(p.y/(.172+p.x),-.82,.82));
		float theta=grip.x*(1.57079633-arc)+grip.y;
		float y=cos(theta);
		float centring=(y-.24)/.208;
		float bump=sin(theta*12.);
		float radius=.0182+.0054*exp(-centring*centring)+.0015*bump*bump;
		float distance_from_rim=length(p.xz);
		float curve=1.-smoothstep(.030,.059,distance_from_rim);
		float swell=(radius-.020)*curve;
		float gap=.0029*grip.z*finger;
		float press=max(radius-.00072,distance_from_rim+swell+gap);
		p.xz*=press/max(.0001,distance_from_rim);
		// Leave room for the inset spoke controls as the driver's thumb
		// passes across them and for the trim at the rear of the spoke.
		float spoke=1.-smoothstep(.10,.266,abs(y));
		spoke=max(spoke,1.-smoothstep(-.973,-.916,y));
		float inner=smoothstep(.002,.021,-p.x)*spoke*(1.-thumb);
		if (p.z>0.) {
			p.z+=max(.0,.0286-p.z)*inner;
		} else {
			p.z-=max(.0,.0238+p.z)*inner;
		}
		float along=1.-smoothstep(.042,.093,p.z);
		p.x+=along*(sqrt(max(.0,(.172+p.x)*(.172+p.x)-p.y*p.y))-.172-p.x);
		n.y+=along*sin(arc)*n.x;
		// The same wrist pivot drives the skin and the knitted cuff.
		float joint=smoothstep(.044,.093,rest.z);
		if (winter) p+=n*(.00035+.00165*UV.y);
		if (part==.0 && summer) {
			vec2 radius=(rest.xy-wrist.xy)*vec2(1.38,.722);
			vec3 taper=normalize(vec3(radius,-.0031));
			n=mix(n,taper,smoothstep(.072,.090,rest.z));
		}
		p=mix(p,wrist+forearm*(p-wrist),joint);
		n=mix(n,forearm*n,joint);
	} else if (outer || (part>=8. && part<13.)) {
		if (part==8.) {
			vec3 taper=normalize(vec3(rest.xy*vec2(1.38,.722),-.0031));
			n=mix(taper,n,smoothstep(.018,.049,rest.z));
		}
		if (winter && part==3.) {
			float quilting=1.-smoothstep(.0,.105,abs(fract(p.z/.081+.08*sin(UV.x*6.283))-.5));
			float bulk=smoothstep(.036,.117,p.z)*(.108-.065*quilting);
			p.xy*=1.+bulk;
		}
		// Blend across the elbow, using a common centreline and restoring
		// cross-section volume as the angle between the two bones closes.
		float q=p.z-lengths.x;
		float k=smoothstep(-.038,.038,q);
		vec3 arm=forearm*vec3(.0,.0,lengths.x);
		vec3 a=forearm*vec3(p.xy,.0);
		vec3 b=bicep*vec3(p.xy,.0);
		vec3 section=mix(a,b,k);
		section*=mix(1.,length(p.xy)/max(.0001,length(section)),.85);
		vec3 axis=mix(forearm[2],bicep[2],k);
		p=wrist+arm+q*axis+section;
		n=mix(forearm*n,bicep*n,k);
	} else if (part==5. || part>=14.) {
		// The right heel pivots on the carpet. Roll the knee inward and
		// lift the toe on the transfer. Rest the other leg against the seat.
		float lower=smoothstep(.052,.47,-p.z);
		float foot=smoothstep(.303,.488,-p.z);
		float knee=smoothstep(.027,.237,-p.z)*(1.-foot);
		if (UV2.y>0.) {
			float rocking=clamp((-p.z-.439)*4.34,.0,1.);
			p.x-=support.y*(.030*knee+.089*foot);
			p.x+=.006*knee*support.x;
			p.z+=lower*(.006*support.y-.011*support.x+.005*support.z);
			p.y+=rocking*(.017*support.z-.0011*support.x)+knee*(.009*support.z+.006*support.y-.003*support.x);
		}
	} else {
		// The belt, upper placket and buttons rise with the same breath.
		float rib=smoothstep(.782,.997,p.y)*smoothstep(.0,.07,.07-p.z);
		p.z-=.0029*rib*sin(support.w*1.6);
	}
	VERTEX=p;
	NORMAL=normalize(n);
}

float fibre(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.10319,.1031,.09739));
	v+=dot(v,v.zxy+33.33);
	return fract((v.x+v.z)*v.y);
}

float fabric_noise(vec2 p) {
	vec2 cell=floor(p);
	vec2 blend=fract(p);
	blend=blend*blend*(3.-2.*blend);
	return mix(mix(fibre(cell),fibre(cell+vec2(1.,.0)),blend.x),
		mix(fibre(cell+vec2(.0,1.)),fibre(cell+1.),blend.x),blend.y);
}

float segment(vec2 q,float angle,float length_,float width,float pixel) {
	vec2 u=vec2(sin(angle),cos(angle));
	vec2 d=q-u*clamp(dot(q,u),-.064,length_);
	return 1.-smoothstep(width-.47*pixel,width+.47*pixel,length(d));
}

void fragment() {
	vec3 n=normalize(NORMAL);
	vec3 colour=pow(max(COLOR.rgb,vec3(.0)),vec3(2.2));
	float edge=1.-clamp(dot(n,VIEW),.0,1.);
	float ao=COLOR.a;
	float rough=.715;
	float spec=.217;
	float steel=.0;
	vec3 radiance_tint=vec3(.0);
	vec3 scatter=vec3(.0);
	vec3 facing=(INV_VIEW_MATRIX*vec4(n,0.)).xyz;
	float sky=clamp(.46+.54*facing.y,.0,1.);
	float far_edge=1.-smoothstep(.0008,.0043,length(fwidth(rest)));
	bool bare=part==8. || (part==.0 && outfit<1.5);
	if (bare) {
		// Pores, flushed knuckles, sparse hair and crease pairs are in
		// unbent skin coordinates. Their contrast fades below a pixel.
		vec3 skin=part<.5?rest-wrist:rest;
		float join=1.-smoothstep(.013,.031,abs(skin.z-.007));
		vec2 q=skin.xy+skin.z*vec2(.483,.762);
		colour=mix(colour,vec3(.558,.296,.194),join);
		ao=mix(ao,1.,join);
		vec2 mm=q*1000.;
		float grain=fabric_noise(mm*.718);
		float pores=fibre(floor(mm*1.704));
		float under=fabric_noise(mm*.155);
		float tint=fabric_noise(mm*.0604);
		float high=(grain-.5)*.136+(pores-.5)*.097;
		colour*=1.+high*far_edge+(under-.5)*.071;
		colour+=vec3(.027,-.004,-.008)*(tint-.5);
		float creases=.0;
		float cuff=smoothstep(.074,.10,rest.z);
		if (part==.0) {
			float line=(rest.z-.024)-.58*(rest.y-.045)-.33*(rest.x+.02)+.00085*(under-.5);
			float crease=exp(-line*line*1280000.);
			float parallel=exp(-(line-.0023)*(line-.0023)*1910000.);
			float fold=smoothstep(-.002,.015,-rest.x)*smoothstep(.028,.044,rest.y);
			creases=(.213*crease+.129*parallel)*fold;
			float knuckle=(rest.z-.036)-.24*(rest.x+.006)-.39*(rest.y-.043);
			float base=exp(-knuckle*knuckle*681000.)+.58*exp(-(knuckle-.0026)*(knuckle-.0026)*843000.);
			creases+=.119*base*fold;
			colour+=vec3(.009,.002,.001)*fold*parallel;
			colour*=mix(vec3(.713,.65,.597),vec3(1.),UV.y);
			float contact=1.-smoothstep(.0,.56,UV.y);
			colour+=vec3(.013,.009,.006)*contact*(1.-grip.z);
			colour*=1.-(outfit>.5?.24:.0)*cuff;
		} else {
			vec2 local=vec2(UV.x*241.,rest.z*1000.);
			vec2 cell=local*vec2(.533,.25);
			vec2 strand=fract(cell)-.5;
			float bias=fibre(floor(cell));
			float tilt=-.36+1.153*bias;
			float width=abs(strand.x+strand.y*tilt+.098*sin(4.*strand.y-bias));
			float hair=(1.-smoothstep(.0,.129,width))*(1.-smoothstep(.0,.48,abs(strand.y)));
			hair*=smoothstep(.39,.89,bias)*smoothstep(.025,.109,rest.z);
			float vein=sin(local.x*.36+sin(local.y*.057));
			colour*=1.-.328*hair*far_edge+.022*vein*(1.-join);
			colour+=vec3(.018,.004,.0)*smoothstep(.08,.27,rest.z);
			if (grip.x<.0) colour*=.78+.22*smoothstep(.007,.014,abs(rest.z-.030));
		}
		colour*=1.-creases*far_edge;
		ao*=1.-.37*creases;
		float relief=high-creases*.386+.023*under;
		n=normalize(n+vec3(dFdx(relief),dFdy(relief),.0)*far_edge*.448);
		rough=.603+.132*grain;
		spec=.212+.061*pores;
		scatter=colour*vec3(.149,.061,.041);
		colour*=.88+.149*sky;
	} else if (part==.0) {
		// Thin winter leather fits over the same knuckles and rim.
		vec2 uv=(rest.xy+rest.z*vec2(.45,.87))*1000.;
		float grain=fabric_noise(uv*.782);
		float seam=1.-smoothstep(.0004,.0014,abs(rest.y-.026-.146*rest.z));
		float thread=.5+.5*cos(dot(rest.xz,vec2(833.,1817.)));
		colour=vec3(.019,.0179,.0186)*(.87+.25*grain+.70*thread*seam);
		colour*=.81+.24*UV.y+.48*edge*edge;
		n=normalize(n+vec3(dFdx(grain),dFdy(grain),.0)*far_edge*.17);
		float leather=pow(1.-clamp(dot(n,VIEW),.0,1.),2.);
		radiance_tint=vec3(.012,.017,.024)*(.12+1.6*leather+.377*sky)*mix(1.,.51,night);
		rough=.53+.137*grain;
		spec=.231;
	} else if (part==1.) {
		float cuticle=(1.-smoothstep(.0,.15,UV.y))+.45*smoothstep(.38,.5,abs(UV.x-.5));
		float end=smoothstep(.875,.945,UV.y);
		float moon=1.-smoothstep(.337,.396,length(vec2(UV.x-.5,1.1*(UV.y+.114))));
		colour=mix(colour,vec3(.816,.679,.573),end*.714+moon*.201);
		colour*=1.-.164*cuticle;
		rough=.361;
		spec=.313;
	} else if (part==10.) {
		float edge_band=abs(rest.z-.030);
		float thread=smoothstep(.0045,.0052,edge_band)*(1.-smoothstep(.00555,.0063,edge_band));
		colour*=.79+.249*fabric_noise(UV*vec2(160.,704.))+.85*thread*(.5+.5*sin(UV.x*402.124));
		rough=.532;
		spec=.28;
	} else if (part==11.) {
		steel=.869;
		rough=.247;
		spec=.476;
		float sheen=pow(max(.0,dot(n,normalize(vec3(-.25,.84,.42)))),6.);
		radiance_tint=colour*(.05+.122*edge+.145*sky+.737*sheen)*(1.-.89*night);
	} else if (part==12.) {
		float radius=length(UV);
		float a=atan(UV.x,-UV.y);
		float fine=smoothstep(.791,.927,cos(a*60.)) * smoothstep(.836,.891,radius);
		float bold=smoothstep(.748,.938,cos(a*12.)) * smoothstep(.65,.756,radius);
		float ink=max(fine*.68,bold);
		vec2 marked=vec2(UV.x,-UV.y);
		float pixel=clamp(length(fwidth(UV)),.012,.192);
		float hours=segment(marked,dial.x,.539,.046,pixel);
		float minutes=segment(marked,dial.y,.794,.03,pixel);
		float pivot=1.-smoothstep(.051,.108,radius);
		float marks=max(max(hours,minutes),max(ink,pivot));
		float ring=1.-smoothstep(.0,.035,abs(radius-.604));
		colour=colour*(.43+.139*cos(a*89.)+.34*ring);
		colour=mix(colour,vec3(.671,.635,.547),marks);
		float streak=smoothstep(.45,.79,UV.x+.43*UV.y);
		radiance_tint=vec3(.094,.131,.173)*(.12+streak*(.7+edge))*(1.-.914*night);
		radiance_tint+=marks*vec3(.032,.039,.037);
		rough=.173;
		spec=.423;
	} else if (part==13.) {
		vec2 holes=vec2(abs(UV.x)-.227,UV.y);
		colour*=.24+.76*smoothstep(.077,.229,length(holes));
		rough=.371;
		spec=.31;
	} else {
		// Cloth is lit inside the broad shadow of the roof. Large folds
		// come from the mesh, the weave follows the garment's own UVs.
		vec2 thread=UV*vec2(201.,712.);
		float stitch=fabric_noise(thread*.627);
		float pattern=.64*fibre(floor(thread))+.36*stitch;
		float twill=cos((UV.x*114.+UV.y*440.)*6.2832);
		float wool=sin(UV.x*64.*6.2832);
		float strength=part==2.?wool*.126:twill*.073;
		float relief=far_edge*(.201*(pattern-.5)+strength);
		colour*=1.+relief;
		n=normalize(n+vec3(dFdx(relief),dFdy(relief),.0)*.417);
		rough=.84;
		spec=.155;
		if (part==7.) {
			float hem=smoothstep(.387,.423,abs(UV.x-.5))*(1.-smoothstep(.428,.468,abs(UV.x-.5)));
			colour*=.88+.143*cos(UV.x*238.76)+.304*hem;
			rough=.68;
			spec=.208;
		} else if (part==6.) {
			float zip=abs(rest.x+.378);
			if (outfit>.5) {
				float backing=1.-smoothstep(.0064,.0076,zip);
				float teeth=smoothstep(.0011,.0019,zip)*(1.-smoothstep(.0029,.0038,zip));
				float row=cos(2440.*rest.y+step(.0,rest.x+.378)*3.1416);
				colour=vec3(.204,.027,.046)*(1.+relief);
				colour*=1.-.61*backing;
				colour+=vec3(.092,.095,.105)*teeth*(.735+.265*row);
				rough-=.26*teeth;
				spec+=.15*teeth;
			} else {
				float placket=smoothstep(.979,.987,rest.y)*(1.-smoothstep(.012,.0143,zip));
				colour=mix(colour,vec3(.333,.363,.421)*(1.+relief),placket);
				colour*=1.-.39*(1.-smoothstep(.0,.0012,abs(zip-.011)))*placket;
			}
			colour*=.85+.15*smoothstep(.768,.797,rest.y);
		} else if (part==5.) {
			float fade=clamp(dot(n,VIEW),.0,1.);
			float stripe=cos((UV.x*182.+UV.y*376.)*6.2832);
			float streak=fabric_noise(UV*vec2(63.,571.));
			float worn=smoothstep(.12,.38,UV.y)*(1.-smoothstep(.416,.52,UV.y));
			colour*=.87+.28*fade+.076*stripe*far_edge+.239*streak+.17*worn;
			float seam=1.-smoothstep(.026,.054,abs(sin(UV.x*6.2832-.38)));
			colour*=1.-.23*seam;
			colour*=1.-.456*smoothstep(-.759,-.57,-rest.y);
			colour+=vec3(.003,.004,.007)*worn;
		} else if (part==9.) {
			float hem=abs(rest.z-.342);
			float mark=1.-smoothstep(.0,.0013,abs(hem-.0058));
			colour*=1.-.143*(1.-smoothstep(.0,.019,hem))+.44*mark;
			colour*=.92+.19*sky;
		} else if (part<=4.) {
			float seam=smoothstep(.968,.995,cos((UV.x-.067)*6.2832));
			float turnup=exp(-(UV.y-.036)*(UV.y-.036)*13012.);
			colour*=1.-.20*turnup-.22*seam;
			if (part==3. && outfit>1.5) {
				float quilting=1.-smoothstep(.0,.029,abs(fract(rest.z/.081+.08*sin(UV.x*6.283))-.5));
				colour*=1.-.34*quilting;
				rough=.728;
			}
		} else if (part==14. || part==15.) {
			spec=.27;
			rough=.618;
			ao*=.59;
		}
	}
	float cloud=max(night,.32*weather_state.y);
	float window=(.055+.291*max(.0,facing.y))*(1.-.939*cloud);
	vec3 panel=vec3(.017,.041,.067)*night*(.23+.77*edge);
	vec3 reflected=vec3(.717,.827,.98)*(.033+.097*sky);
	RADIANCE=vec4(.0,.0,.0,.917);
	EMISSION=radiance_tint+colour*(vec3(window)+reflected*(1.-.95*cloud)+panel)*ao;
	ALBEDO=colour;
	NORMAL=n;
	METALLIC=steel;
	ROUGHNESS=rough;
	SPECULAR=spec;
	BACKLIGHT=scatter;
	AO=ao;
	AO_LIGHT_AFFECT=.62;
}

