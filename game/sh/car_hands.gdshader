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
// Thumb release, straight door handle, free transfer, wrist roll.
uniform vec4 contact = vec4(0.);
varying vec3 rest;
varying flat float part;
varying flat vec3 column;

void vertex() {
	rest=VERTEX;
	column=normalize(cos(contact.w)*MODEL_MATRIX[2].xyz-sin(contact.w)*MODEL_MATRIX[0].xyz);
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
		float spoke_y=cos(grip.x*1.335+grip.y);
		float on_rim=(1.-contact.y)*(1.-contact.z);
		float lift=max(1.-smoothstep(.082,.295,abs(spoke_y)),
			1.-smoothstep(-.969,-.902,spoke_y))*on_rim;
		// Solve the curved rim and the flat face of its spokes in rim
		// space. Undo wrist roll at the end, before posing the arm.
		float move=finger*(grip.z*.344+.021*grip.w+.56*contact.z);
		move-=thumb*(.56*lift+.155*contact.x)+contact.w;
		float c=cos(move),s=sin(move);
		mat2 turn=mat2(vec2(c,s),vec2(-s,c));
		p.xz=turn*p.xz;
		n.xz=turn*n.xz;
		p.y+=thumb*(.0011*grip.z-.0004*grip.w+.0012*grip.x+.006*contact.x-.008*contact.y);
		p.z+=thumb*(.012*lift+.003*contact.x);
		p.x+=thumb*.002*contact.y;
		// tools/car_interior.py uses precisely this section for the grip.
		// The relative angle identifies the actual piece under each digit.
		float arc=asin(clamp(p.y/(.172+p.x),-.82,.82));
		float theta=grip.x*(1.57079633-arc)+grip.y;
		float y=cos(theta);
		float centring=(y-.24)/.208;
		float bump=sin(theta*12.);
		float radius=.0182+.0054*exp(-centring*centring)+.0015*bump*bump;
		radius=mix(radius,.018,contact.y);
		float distance_from_rim=length(p.xz);
		float curve=1.-smoothstep(.030,.059,distance_from_rim);
		float swell=(radius-.020)*curve;
		float gap=(.0031*grip.z+.011*contact.z)*finger;
		float press=max(radius-.00072,distance_from_rim+swell+gap);
		p.xz*=press/max(.0001,distance_from_rim);
		// Leave room for the inset spoke controls as the driver's thumb
		// passes across them and for the trim at the rear of the spoke.
		float spoke=1.-smoothstep(.10,.266,abs(y));
		spoke=max(spoke,1.-smoothstep(-.973,-.916,y));
		float inner=smoothstep(.002,.021,-p.x)*spoke*(1.-.55*thumb)*on_rim;
		if (p.z>0.) {
			p.z+=max(.0,.0286-p.z)*inner;
		} else {
			p.z-=max(.0,.0238+p.z)*inner;
		}
		float along=(1.-smoothstep(.042,.093,p.z))*(1.-max(contact.y,contact.z));
		p.x+=along*(sqrt(max(.0,(.172+p.x)*(.172+p.x)-p.y*p.y))-.172-p.x);
		n.y+=along*sin(arc)*n.x;
		n.x*=mix(1.,cos(arc),along);
		c=cos(contact.w);
		s=sin(contact.w);
		mat2 unroll=mat2(vec2(c,s),vec2(-s,c));
		p.xz=unroll*p.xz;
		n.xz=unroll*n.xz;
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

// Interpolate noise in three rest-space dimensions, so neither the
// knuckles nor the sides of the forearms show stretched texture streaks.
vec4 hashes(vec4 p) {
	p=fract(p*vec4(.1031));
	p*=p+33.33;
	return fract(p*(p+p));
}

float dermis(vec3 p) {
	vec3 v=fract(p);
	v=v*v*(3.-2.*v);
	float id=dot(floor(p),vec3(1.,61.,173.));
	vec4 cells=vec4(id)+vec4(.0,1.,61.,62.);
	vec4 values=mix(hashes(cells),hashes(cells+173.),v.z);
	return mix(mix(values.x,values.y,v.x),mix(values.z,values.w,v.x),v.y);
}

float wrinkle(float offset,float width) {
	float d=offset/width;
	return exp(-d*d);
}

float stitching(float distance_,float along,float detail) {
	float ridge=wrinkle(abs(distance_)-1.4,.43);
	float thread=smoothstep(.0,.44,cos(along*1.72+.57*distance_));
	return ridge*thread*detail;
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
		// Relative to the anatomical wrist in both patches. Millimetre
		// coordinates stay attached during pronation and steering.
		vec3 skin=part<.5?rest-wrist:rest;
		vec3 local=skin*1000.;
		local.x+=23.4*grip.x;
		float join=1.-smoothstep(.007,.023,abs(skin.z-.007));
		colour=mix(colour,vec3(.547,.278,.183),join);
		ao=mix(ao,1.,join);
		float fine=dermis(local*.93);
		float pore=dermis(local*2.71);
		float mottling=dermis(local*.191);
		float bloom=dermis(local*.068);
		float grain=.148*(fine-.5)+.113*(pore-.5);
		float lines=.0;
		float hair=.0;
		float under_skin=.0;
		float blush=.0;
		float pixel=clamp(length(fwidth(rest))*1000.,.11,4.);
		if (part==.0) {
			vec3 p=rest*1000.;
			// Transverse folds on the opposing thumb, the saddle and IP
			// joint. The two sides of each skin fold catch different light.
			float saddle=smoothstep(12.,28.,p.y)*(1.-smoothstep(8.,18.,p.x));
			float ip=p.z-29.1+.61*(p.x+9.)-.263*(p.y-33.)+.91*(mottling-.5);
			float tendon=smoothstep(-3.,8.,-p.x)*saddle;
			float fold=.267*wrinkle(ip,.62)+.179*wrinkle(ip-2.37,.84)+.092*wrinkle(ip+1.68,.64);
			lines+=fold*tendon;
			float base=p.z-40.8+.84*(p.x-1.)-.31*(p.y-28.)+.62*(mottling-.5);
			lines+=(.161*wrinkle(base,.77)+.069*wrinkle(base+2.35,.86))*saddle;
			float joint=atan(-p.z,p.x);
			float digit=clamp((30.-p.y)/20.3,.0,3.);
			float dy=20.3*(digit-round(digit));
			float bend=joint-.688+.057*digit+.0011*dy*dy+.022*(mottling-.5);
			float tips=smoothstep(2.,11.,-p.z);
			lines+=tips*(.184*wrinkle(bend,.029)+.123*wrinkle(bend-.078,.024)
				+.171*wrinkle(joint-1.48-.038*sin(p.y*.6),.037));
			float knuckle=p.z-12.5-1.08*digit-.028*dy*dy+.49*(mottling-.5);
			lines+=smoothstep(36.,44.,p.x)*(.169*wrinkle(knuckle,.777)+.126*wrinkle(knuckle-2.17,.758));
			float wristline=p.z-74.+.38*(p.y+16.)+.016*(p.x-13.)*(p.x-13.);
			lines+=smoothstep(-24.,-13.,-p.x)*smoothstep(-16.,6.,-p.y)*(.105*wrinkle(wristline,1.)+.061*wrinkle(wristline-3.1,.86));
			float pressure_line=knuckle-2.7+.047*dy*dy+.23*(fine-.5);
			lines+=.092*wrinkle(pressure_line,.46)*smoothstep(41.,45.,p.x);
			float pressed=1.-smoothstep(.0,.63,UV.y);
			colour*=mix(vec3(.661,.593,.542),vec3(1.),UV.y);
			colour+=vec3(.021,.017,.013)*pressed*(1.-grip.z);
			colour*=1.-(outfit>.5?.34:.0)*smoothstep(.075,.099,rest.z);
			blush=UV.x;
		} else {
			// The fine taper and the varying root angle keep the forearm
			// hairs sparse and short even when the arm is fully extended.
			vec2 uv=vec2(UV.x*64.,local.z*.149);
			vec2 cell=floor(uv);
			float seed=fibre(cell+vec2(grip.x*23.,.0));
			vec2 strand=fract(uv)-.5;
			strand.x+=.125*(seed-.5)+strand.y*(.15+.433*seed)+.059*sin(4.2*strand.y+seed*3.);
			float strand_width=.031+.022*seed;
			float taper=1.-smoothstep(.09,.49,abs(strand.y));
			float softness=.026+.069*pixel;
			hair=(1.-smoothstep(.0,strand_width+softness,abs(strand.x)))*taper;
			hair*=smoothstep(.24,.91,seed)*smoothstep(.016,.099,rest.z);
			float a=UV.x*6.2832;
			float d=a-1.68-.086*sin(local.z*.06);
			float vein=wrinkle(d,.072)+.66*wrinkle(d+.28*smoothstep(44.,137.,local.z)-.023*cos(local.z*.107),.05);
			under_skin=vein*smoothstep(28.,62.,local.z)*(1.-smoothstep(167.,211.,local.z));
			float inner=wrinkle(a-1.96,.666);
			float elbow=local.z-256.-11.*cos(a+.38);
			lines+=.257*wrinkle(elbow,2.1)*inner+.121*wrinkle(elbow+5.9,1.66)*inner;
			colour+=vec3(.021,.003,.001)*smoothstep(.08,.27,rest.z);
			if (grip.x<.0) colour*=.71+.29*smoothstep(.007,.015,abs(rest.z-.030));
		}
		float speckle=smoothstep(.804,.958,fine)*smoothstep(.675,.853,mottling);
		colour*=1.+grain*far_edge+(mottling-.5)*.117-.139*speckle;
		colour+=vec3(.053,-.013,-.009)*(bloom-.5)+under_skin*vec3(-.012,-.003,.002);
		colour*=1.-(.353*hair+lines)*far_edge;
		colour*=.67+.33*ao;
		ao*=1.-.39*lines;
		float relief=grain-.41*lines+.053*mottling+.048*under_skin+.043*hair;
		n=normalize(n+vec3(dFdx(relief),dFdy(relief),.0)*far_edge*.487);
		rough=.566+.112*fine+.037*hair;
		spec=.234+.041*pore;
		scatter=colour*vec3(.239,.081,.047)*(.81+.57*blush);
		colour*=.73+.207*sky;
	} else if (part==.0) {
		// A separate thumb gusset, reinforced palm and rolled finger seams
		// on the lined winter glove. The cuff remains under the coat.
		vec3 p=rest*1000.;
		float grain=dermis(p*.88);
		float hide=dermis(p*.154);
		float panel=p.y-18.-.48*p.z+.003*p.z*p.z;
		float web=p.x-1.2-.84*(p.z-37.)-.19*(p.y-24.);
		float thumb_panel=smoothstep(9.,23.,p.y)*(1.-smoothstep(14.,21.,p.x));
		float thumb_base=wrinkle(web,1.08)*thumb_panel;
		float seam=wrinkle(panel,.96)*smoothstep(4.,17.,p.x);
		float fold=p.z-30.7+.61*(p.x+9.)-.263*(p.y-33.);
		float crease=(wrinkle(fold,1.)+.57*wrinkle(fold+3.1,.83))*smoothstep(-1.,10.,-p.x)*thumb_panel;
		float flap=p.x-.78*p.y+.58*p.z-5.3;
		float facing_pad=smoothstep(12.,32.,p.y)*(1.-smoothstep(10.,23.,p.x));
		float seam_tip=wrinkle(flap,.83)*facing_pad;
		float welt=wrinkle(p.z-74.-.17*p.y,1.17);
		float stitches=stitching(web,p.y+.53*p.z,far_edge)*thumb_panel;
		stitches+=stitching(panel,p.z+.61*p.x,far_edge)*smoothstep(4.,17.,p.x);
		stitches+=stitching(p.z-74.-.17*p.y,p.y+.63*p.x,far_edge);
		float pads=smoothstep(32.,41.,p.x)*smoothstep(8.,19.,p.z)*(1.-smoothstep(56.,69.,p.z));
		float rib=cos(.49*p.z+.059*p.y+.4*hide);
		float finger=smoothstep(6.,19.,-p.z);
		float gusset=smoothstep(.865,.997,cos((p.y+.13*p.z)*.308))*finger;
		float ridge=seam+thumb_base+welt+gusset+.56*crease+seam_tip;
		stitches+=stitching(flap,p.y+.32*p.z,far_edge)*facing_pad;
		float back_panel=smoothstep(.0,4.,panel)*smoothstep(4.,17.,p.x);
		colour=mix(vec3(.034,.031,.034),vec3(.053,.046,.039),smoothstep(.0,3.,web)*thumb_panel);
		colour*=.77+.259*grain+.214*hide+.172*pads*rib+.14*back_panel;
		colour*=.74+.28*UV.y+.693*edge*edge;
		colour*=1.-.47*ridge;
		colour+=vec3(.154,.117,.086)*stitches;
		float bump=.157*grain-.251*ridge+.078*stitches+.117*pads*rib;
		n=normalize(n+vec3(dFdx(bump),dFdy(bump),.0)*far_edge*.57);
		float leather=pow(1.-clamp(dot(n,VIEW),.0,1.),2.);
		radiance_tint=vec3(.019,.024,.032)*(.129+1.51*leather+.54*sky)*mix(1.,.51,night);
		rough=.456+.157*grain+.083*ridge;
		spec=.29;
	} else if (part==1.) {
		float x=2.*(UV.x-.5);
		float cuticle=(1.-smoothstep(.0,.119,UV.y))+.53*smoothstep(.782,.991,abs(x));
		float tip=smoothstep(.919,.983,UV.y+.026*x*x);
		float moon=1.-smoothstep(.347,.46,length(vec2(x*.55,1.48*(UV.y+.123))));
		float striation=fabric_noise(vec2(44.*UV.x,2.81*UV.y));
		colour=mix(colour,vec3(.824,.649,.569),tip*.451+moon*.269);
		colour*=1.-.226*cuticle+.048*(striation-.5);
		colour+=vec3(.021,-.006,.0)*wrinkle(UV.y-.139,.05);
		rough=.364+.043*striation+.119*cuticle+.071*tip;
		spec=.364;
	} else if (part==10.) {
		float edge_band=abs(rest.z-.030);
		float thread=smoothstep(.0037,.00445,edge_band)*(1.-smoothstep(.00512,.0059,edge_band));
		colour*=.84+.291*fabric_noise(UV*vec2(160.,704.));
		colour+=vec3(.167,.129,.087)*thread*smoothstep(-.39,.18,sin(UV.x*326.726));
		rough=.532;
		spec=.28;
	} else if (part==11.) {
		steel=.869;
		rough=.247;
		spec=.476;
		float bevel=smoothstep(.63,.82,UV.y);
		float grooves=smoothstep(.928,.996,cos(UV.x*628.319));
		colour*=.89+.31*bevel-.17*grooves*far_edge;
		float sheen=pow(max(.0,dot(n,normalize(vec3(-.25,.84,.42)))),6.);
		sheen+=.363*pow(max(.0,dot(n,normalize(vec3(.71,.58,.77)))),12.);
		radiance_tint=colour*(.05+.122*edge+.145*sky+.737*sheen)*(1.-.89*night);
	} else if (part==12.) {
		float radius=length(UV);
		float a=atan(UV.x,-UV.y);
		float fine=smoothstep(.617,.929,cos(a*60.))*smoothstep(.840,.899,radius);
		float bold=smoothstep(.784,.947,cos(a*12.))*smoothstep(.648,.757,radius);
		float ink=max(fine*.68,bold)*(1.-smoothstep(.924,.965,radius));
		vec2 marked=vec2(UV.x,-UV.y);
		float pixel=clamp(length(fwidth(UV)),.012,.192);
		float hours=segment(marked,dial.x,.539,.046,pixel);
		float minutes=segment(marked,dial.y,.794,.03,pixel);
		float pivot=1.-smoothstep(.051,.108,radius);
		float marks=max(max(hours,minutes),max(ink,pivot));
		float ring=1.-smoothstep(.0,.035,abs(radius-.604));
		colour=vec3(.012,.018,.023)*(.79+.17*cos(a*89.)+.66*ring);
		colour=mix(colour,vec3(.671,.635,.547),marks);
		float inner=segment(marked,dial.x,.409,.014,pixel);
		inner=max(inner,segment(marked,dial.y,.663,.011,pixel));
		colour=mix(colour,vec3(.164,.225,.182),inner*.79);
		colour=mix(colour,vec3(.889,.446,.173),1.-smoothstep(.042,.077,radius));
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
		float strength=part==2.?wool*.164:twill*.087;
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
			colour*=.91+.19*sky;
			float binding=wrinkle(1000.*hem-4.1,.73);
			colour+=vec3(.09,.112,.13)*binding*smoothstep(-.22,.29,cos(UV.x*620.77))*far_edge;
		} else if (part<=4.) {
			float seam=smoothstep(.968,.995,cos((UV.x-.067)*6.2832));
			float turnup=exp(-(UV.y-.036)*(UV.y-.036)*13012.);
			colour*=1.-.20*turnup-.22*seam;
			float run=sin((UV.x-.056)*3.141592);
			float tack=wrinkle(abs(run)-.032,.006);
			colour+=vec3(.081,.037,.029)*tack*smoothstep(-.4,.28,sin(rest.z*1963.49))*far_edge;
			if (part==3. && outfit>1.5) {
				float quilting=1.-smoothstep(.0,.029,abs(fract(rest.z/.081+.08*sin(UV.x*6.283))-.5));
				colour*=1.-.34*quilting;
				colour+=vec3(.119,.044,.043)*quilting*smoothstep(-.1,.38,cos(UV.x*521.5))*far_edge;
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
	if (bare || part<=1.) {
		// Broad light from the windshield and the near side window. These
		// directions are fixed to the car rather than the driver's gaze.
		vec3 zenith=vec3(.0,1.,.0);
		vec3 side=normalize(cross(zenith,column));
		vec3 source=normalize(zenith*1.13-column-side*.857);
		float key=clamp(.17+.85*dot(facing,source),.0,1.);
		float bounce=clamp(.36+.74*dot(facing,normalize(column+zenith*.47)),.0,1.);
		float fresnel=edge*edge;
		vec3 sheen=vec3(.626,.748,.901)*(.019+.051*fresnel)*key;
		window=(.027+.42*key+.115*bounce)*(1.-.93*cloud);
		reflected=vec3(.716,.83,.928)*(.019+.107*sky);
		radiance_tint+=sheen*(1.-.924*cloud)*ao;
		if (bare) {
			radiance_tint+=colour*vec3(.146,.049,.033)*fresnel*(1.-.931*cloud)*ao;
			colour*=.83+.224*key+.084*bounce;
		}
	}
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

