shader_type spatial;
render_mode cull_disabled;
#include "res://game/sh/walker_figure.gdshaderinc"

// The skin atlas has the forehead on the left and the chin on the right.
// All twenty-eight heads share this layout, including eyebrows and lip edges.
float fine_hash(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

// Skin receives the red part of a grazing light over a wider angle than
// green or blue. Carry this per-pixel response to the actual light pass.
varying float scatter;
varying float gloss;

float spot(vec2 p,vec2 centre,vec2 radius) {
	vec2 q=(p-centre)/radius;
	return exp2(-1.4427*dot(q,q));
}

float brow_strokes(vec2 q,float maturity,float coverage,float pixel) {
	float x=(abs(q.y-.49962)-.016)/.065;
	float u=clamp(x,.0,1.);
	float v=(q.x-.28)*100.;
	float mask=(1.-smoothstep(.007,.017,abs(q.x-.279)));
	float ends=smoothstep(.0,.13,x)*(1.-smoothstep(.76,1.,x));
	// Short strokes stand up at the bridge, then lie along the arch.
	float sweep=63.*u+v*(.8+9.1*u)+.68*sin(14.*u+v);
	float shaft=floor(sweep);
	float stroke=fine_hash(vec2(shaft,sign(q.y-.49962)));
	float split=smoothstep(.08,.47,abs(fract(sweep)-.5));
	float strand=(.29*split+.68*stroke-.41)*(1.-smoothstep(.00057,.00165,pixel));
	float weight=.86-.23*smoothstep(.70,.95,maturity);
	return clamp(coverage*(.96+ends*mask*(weight+strand*.81)),0.,.9);
}

float line_at(float value,float centre,float width) {
	return 1.-smoothstep(width*.50,width,abs(value-centre));
}

float stitched(float d,float centre,float radius,float pixel) {
	float half_size=max(pixel*.51,.00029);
	return (1.-smoothstep(max(.0,radius-half_size),radius+half_size,abs(d-centre)))
		*min(1.,radius*1.6/half_size);
}

vec3 raise_stitch(vec3 n,vec3 p,float h) {
	// Height gradients on the deformed cloth, in metres.
	vec3 dx=dFdx(p),dy=dFdy(p);
	vec3 u=cross(dy,n),v=cross(n,dx);
	float scale=dot(dx,u);
	vec3 tilt=(u*dFdx(h)+v*dFdy(h))*sign(scale)/max(abs(scale),1.e-9);
	return normalize(n-tilt/max(1.,length(tilt)*2.1));
}

// A raised ridge with a narrow trough on its compressed side. The two
// values are relief in millimetres and the occlusion in the valley.
vec2 crease_at(float x,float width,float strength) {
	float q=x/width;
	float crest=exp2(-1.72*q*q);
	float hollow=exp2(-2.78*(q-.97)*(q-.97));
	return vec2(crest-.53*hollow,.089*crest-.141*hollow)*strength;
}

vec2 gathered(vec3 p,float seed,bool jacket,bool shirt,float sleeve) {
	float x=p.x;
	float y=p.y;
	float z=p.z;
	float side=abs(x);
	float side_bias=x>.0?.56:-.49;
	float front=smoothstep(.02,.075,z);
	float body=1.-smoothstep(.078,.128,side);
	float upper=smoothstep(.51,.647,y)*(1.-smoothstep(.811,.865,y));
	float underarm=spot(vec2(side,y),vec2(.067,.711),vec2(.042,.072));
	float diagonal=y-.744-(side-.08)*.49+.081*z+.0038*sin(58.*x+seed);
	float shoulder=spot(vec2(side,y),vec2(.062,.783),vec2(.032,.026));
	float hips=spot(vec2(side,y),vec2(.058,.609),vec2(.053,.085));
	float arm=(shirt?sleeve:smoothstep(.098,.134,side))*(1.-smoothstep(.746,.85,y));
	float tension=sin(14.*x+7.*z+seed)+.5*sin(37.*x-11.*z);
	float bias=(.006+seed*.00088)*side_bias;
	vec2 pinch=crease_at(diagonal,.0078,1.43)+crease_at(diagonal+.016+side*.04,.0041,.54);
	pinch*=underarm*(jacket?.74:1.);
	pinch+=crease_at(side-.036-(.82-y)*.51+.009*sin(18.*y),.0042,.65)*shoulder;
	// The larger folds fan out from a hip or an elbow, leaving the central
	// chest and the upper back relatively taut.
	float low=y+.0128*tension+.054*z-bias;
	vec2 folds=crease_at(low-.586+.19*x,.0074,1.09);
	folds+=crease_at(low-.612-.245*x,.0104,.91);
	folds+=crease_at(low-.629-.10*x+.024*side,.0042,.62);
	folds+=crease_at(y-.65+.37*side-.017*tension,.0053,.65);
	folds*=hips*(1.-sleeve)*body;
	pinch+=folds;
	float elbow=shirt?.718:.647;
	float gather=y-elbow+.37*(side-.119)-.47*z+bias;
	vec2 arm_fold=crease_at(gather,.0066,1.18)+crease_at(gather-.0165+.115*z,.0047,.91);
	arm_fold+=crease_at(gather+.023+.152*z,.0088,.93);
	pinch+=arm_fold*arm;
	pinch*=.812+.185*front+.06*cos(seed+29.*z);
	return pinch*(.52+.48*upper);
}

vec3 boot_colour(float dna) {
	float variant=mod(floor(dna+.5)*7.+floor(dna/16.)*3.,6.);
	if(variant<1.) return vec3(.069,.046,.032);
	if(variant<2.) return vec3(.055,.058,.065);
	if(variant<3.) return vec3(.16,.075,.038);
	if(variant<4.) return vec3(.10,.063,.046);
	if(variant<5.) return vec3(.054,.044,.042);
	return vec3(.087,.077,.069);
}

void fragment() {
	scatter=.0;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float slot=cloth.y;
	float ao=COLOR.r;
	vec3 c=tint;
	float dist=length(VERTEX);
	float edge=1.-clamp(dot(n,VIEW),0.,1.);
	ROUGHNESS=.86;
	SPECULAR=.14;
	RADIANCE=vec4(0.,0.,0.,.86);
	bool natural=slot<.5||slot==5.||slot==9.;
	if (cloth.x<-1.5) {
		// Distant figures carry averages in their vertices.
		if (natural) {
			c*=pow(plain,vec3(2.2));
			if(cloth.x< -2.5) {
				c.b=c.g*.696;
				// Face projection fitted to all 28 high-detail heads. q is
				// measured in the same eye-centred frame used by the mesh.
				float pixel=max(fwidth(UV.y),.0004);
				vec2 q=vec2(abs(UV.x),UV.y);
				float region=(1.-smoothstep(.064,.094,q.x))*(1.-smoothstep(.093,.124,abs(q.y)));
				if(region>.001) {
					float x=q.x,y=q.y;
					float s=.301+y*(-1.257+y*(1.663-8.234*y))+x*x*(1.028-4.24*y-28.163*x);
					float t=.49962-x*(1.251-.541*y+75.912*x*x+20.172*y*y);
					float mip=clamp(log2(pixel*1010.),.65,5.75);
					vec4 head_texel=textureLod(skins,vec3(s,t,-3.-cloth.x),mip);
					vec3 face=mix(tint*head_texel.rgb,second,head_texel.a*.93);
					float detail=1.-smoothstep(.05,.15,pixel);
					c=mix(c,face,region*detail*.91);
					// Subpixel lids and lips merge into a softer band as the
					// face approaches the silhouette size on screen.
					float dx=(x-.033)/.014;
					float eyeline=y-.0023*dx+.00086;
					float lid_width=1.-smoothstep(.48,1.08,abs(dx));
					float eyelid=stitched(eyeline,.0,.0048,pixel)*lid_width;
					float iris=stitched(length(vec2(x-.033,eyeline)),.0,.0053,pixel);
					float lash=stitched(eyeline,.0042,.00115,pixel)*lid_width;
					vec3 eye=mix(vec3(.275,.258,.217),vec3(.008,.006,.004)+second*.135,iris);
					c=mix(c,eye,eyelid*region*.91);
					c*=1.-.56*lash;
					vec2 orbit=vec2((x-.033)/.017,(y-.003)/(.007+pixel*.27));
					vec2 lip=vec2(x/.021,(y+.069)/(.004+pixel*.17));
					vec2 nostril=vec2((x-.007)/.004,(y+.043)/(.002+pixel*.11));
					float eyes=.49*exp(-dot(orbit,orbit));
					float lips=.68*exp(-dot(lip,lip));
					float nose=.39*exp(-dot(nostril,nostril));
					c*=1.-region*detail*(eyes+nose+lips*vec3(.46,.79,.68));
				}
				c=mix(c,second*.926,smoothstep(.23,.71,plain.b));
			}
		} else {
			float mix_amount=slot==1.?0.:plain.g;
			if(slot==2. && plain.b>.5) {
				float person=floor(round(garment.w)/16.);
				float tailor=mod(round(garment.w)+person*3.,8.);
				float contrast=(person==11. || person==17.)?.41:(tailor==2. || tailor==6.)?.30:.0;
				mix_amount=contrast*smoothstep(.35,.65,plain.g);
			}
			c=mix(c,second,mix_amount)*plain.r*2.;
			if(slot==6. && plain.b>.5) {
				float front=smoothstep(.031,.075,garment.z);
				c*=1.-.56*front*stitched(garment.x,.0,.0057,fwidth(garment.x));
			}
		}
	} else if (slot<.5 && UV.y< -1.5) {
		// The underside of a thick winter glove can show at a bent wrist.
		c=textureLod(fabric,vec2(8.5/16.,(garment.w+.5)*dyes),0.).rgb*.82;
		ROUGHNESS=.9;
		SPECULAR=.086;
	} else if (slot<.5 && garment.y<.46 && plain.g>.5) {
		// Ribbed winter socks remain visible if the trouser hem lifts.
		float rib=sin((garment.x+garment.z)*1140.);
		c=vec3(.039,.032,.029)*(1.+.11*rib);
	} else if (slot<.5 && UV.x>1.5) {
		// The separate inner lip island stores the distance to the incisal
		// edge, measured on the neutral head before any expression or turn.
		float x=abs(garment.x);
		float y=(UV.x-2.)*.25;
		float pixel=clamp(fwidth(garment.x),.00029,.004);
		float side=smoothstep(.011,.026,x);
		float crown=abs(fract(x/.0078)-.5);
		float groove=smoothstep(.33,.51,crown)*(1.-smoothstep(.00054,.0027,pixel));
		float bite=y+.00282-.00164*side-.00054*groove;
		float edge_lit=smoothstep(-pixel*.82,pixel*.82,bite);
		float enamel=edge_lit*(1.-smoothstep(.0145,.023,x));
		enamel*=smoothstep(.036,.257,articulation);
		vec3 ivory=vec3(.48,.40,.31)*(.94-.24*groove-.42*side);
		ivory*=1.-.39*smoothstep(-.0022,.0027,y);
		vec3 inside=vec3(.037,.005,.006)+vec3(.118,.022,.023)*(1.-side)*(1.-smoothstep(-.008,-.0048,y));
		c=mix(inside,ivory,enamel);
		EMISSION=vec3(.014,.001,.001)*(.5+smoothstep(.006,.013,abs(y))*.45);
		ROUGHNESS=.615;
		SPECULAR=.028;
		RADIANCE.a=1.;
		BACKLIGHT=vec3(.0);
	} else if (slot<.5) {
		vec3 uv=vec3(UV,cloth.x);
		vec4 t=texture(skins,uv);
		float pixel=max(fwidth(UV.x),fwidth(UV.y));
		float close=1.-smoothstep(2.4,6.5,dist);
		vec3 mean=max(textureLod(skins,vec3(.88,.88,cloth.x),0.).rgb,vec3(.02));
		float lum=dot(t.rgb,vec3(.3,.55,.15));
		float scalp=smoothstep(.06,.91,plain.r+(lum-.42)*-1.1*plain.r*(1.-plain.r)*4.);
		float crown=(1.-smoothstep(.203,.229,UV.x))*(1.-smoothstep(.09,.19,abs(UV.y-.49962)));
		float maturity=plain.b;
		float symmetry=abs(UV.y-.49962);
		vec2 chart=vec2(symmetry,UV.x);
		float face=(1.-smoothstep(.505,.539,UV.x))*(1.-smoothstep(.19,.28,symmetry));
		float senior=smoothstep(.68,.92,maturity);
		float child=1.-smoothstep(.23,.41,maturity);
		float seed=fine_hash(vec2(floor(garment.w/16.),3.75));
		float brow=brow_strokes(UV,maturity,t.a,pixel);
		float hair=max(brow,max(scalp*.97,crown*.96));
		float beard=plain.g;
		float broad=max(.0,log2(max(.001,pixel*790.)));
		vec3 soft=textureLod(skins,uv,max(broad,2.52-.58*senior)).rgb;
		// The colour and the normal represent different scales. Keep pores
		// out of the paint, especially under temporal reconstruction.
		vec3 skin_colour=mix(soft,t.rgb,.22+.17*senior+.25*hair);
		float pore=.0;
		if (close>.001) {
			float px=.0009765625;
			float u=dot(texture(skins,uv+vec3(px,0.,0.)).rgb,vec3(.3,.55,.15))-lum;
			float v=dot(texture(skins,uv+vec3(0.,px,0.)).rgb,vec3(.3,.55,.15))-lum;
			pore=lum-dot(soft,vec3(.3,.55,.15));
			n=bumped(n,VERTEX,UV,vec2(-u,v)*(.54+.48*maturity)*close*(1.-hair),1.);
		}
		float moustache=.0;
		float depth=.0;
		float moisture=.0;
		float nose=.0;
		float lip=.0;
		float mouth=.0;
		float thin=.0;
		if (face>.001) {
			vec2 orbit=vec2((symmetry-.046)*51.,UV.x-.300);
			float brow_bone=spot(chart,vec2(.045,.274),vec2(.031,.011));
			float socket=spot(chart,vec2(.046,.299),vec2(.025,.017));
			float lower_eye=spot(chart,vec2(.051,.315),vec2(.022,.0077));
			float apple=spot(chart,vec2(.068,.341),vec2(.035,.024));
			float chin=spot(chart,vec2(.0,.454),vec2(.033,.023));
			nose=spot(chart,vec2(.0,.352),vec2(.016,.017));
			float nostril=spot(chart,vec2(.010,.361),vec2(.0043,.0036));
			float lids=1.-smoothstep(.76,1.14,abs(orbit.x));
			float arch=.2884+.0057*orbit.x*orbit.x-.0015*orbit.x;
			float lower=.308-.0047*orbit.x*orbit.x-.0016*orbit.x;
			float crease=stitched(UV.x,arch,.00137,pixel)*lids;
			float water=stitched(UV.x,lower,.00128,pixel)*lids;
			float lash=stitched(UV.x,arch+.0053,.00265,pixel)*lids;
			float detail=smoothstep(.34,.92,close);
			float corners=smoothstep(.005,.024,symmetry);
			float bow=.383+.008*corners+.0027*exp2(-symmetry*symmetry*38900.);
			float rim=.429-.016*corners*corners;
			float width=1.-smoothstep(.017,.027,symmetry);
			lip=smoothstep(bow-.002,bow+.004,UV.x)*(1.-smoothstep(rim-.004,rim+.002,UV.x))*width;
			float lower_lip=spot(chart,vec2(.0,.419),vec2(.014,.0074));
			float upper_lip=spot(chart,vec2(.009,.395),vec2(.013,.0076));
			mouth=line_at(UV.x,.4057,.0039)*(1.-smoothstep(.013,.023,symmetry));
			float philtrum=spot(chart,vec2(.0,.378),vec2(.0031,.0095));
			float below=spot(chart,vec2(.0,.436),vec2(.016,.0052));
			float around=smoothstep(.30,.39,UV.x)*(1.-smoothstep(.43,.50,UV.x));
			thin=spot(chart,vec2(.155,.329),vec2(.046,.057));
			float feature=clamp(nostril+lip+socket*.66+hair,.0,1.);
			skin_colour=mix(skin_colour,t.rgb,feature*.51);
			skin_colour=mix(mean,skin_colour,.828+.13*feature+.038*senior);
			float life=dot(soft-mean,vec3(.22,.62,.16));
			skin_colour+=vec3(.069,.12,.128)*clamp(life,-.082,.071)*(1.-feature);
			skin_colour*=1.-vec3(.12,.153,.127)*socket;
			float recess=spot(chart,vec2(.043,.289),vec2(.027,.0091));
			skin_colour*=1.-vec3(.141,.187,.178)*recess;
			float warmth=spot(chart,vec2(.062,.371),vec2(.052,.031));
			skin_colour*=1.+vec3(.042,-.011,-.008)*warmth;
			skin_colour*=1.+.052*brow_bone+.022*chin-.15*below-.094*philtrum;
			// A trace of cool pigment below the eye and more blood in the
			// nose, cheeks and pinna. Keep the undertone on the same head.
			skin_colour*=1.+vec3(.116,-.048,-.022)*(apple*(.78+.48*seed)+nose*.75+thin);
			skin_colour*=1.-vec3(.126,.143,.078)*lower_eye*(.58+.57*maturity);
			skin_colour*=1.-vec3(.39,.50,.44)*nostril;
			skin_colour*=1.-(.216*crease+.382*lash)*detail;
			skin_colour*=1.+vec3(.132,.065,.044)*water*detail;
			skin_colour*=1.-.078*upper_lip+.078*lower_lip;
			skin_colour*=mix(vec3(1.),vec3(1.012,.741,.746),lip*(.76+.18*seed));
			skin_colour=mix(skin_colour,vec3(.04,.008,.009),mouth*(.31+.56*articulation));
			float dimple=spot(chart,vec2(.025,.403),vec2(.0046,.0062));
			skin_colour=mix(skin_colour,mean*vec3(.62,.54,.51),.31*dimple);
			moisture=clamp(.34*nose+lower_lip+.88*water*detail,.0,1.);
			if (close>.001) {
				// Soft folds stay registered to the face during speech.
				float smile=.019+.472*(UV.x-.355)-2.15*(UV.x-.355)*(UV.x-.355);
				float fold=line_at(symmetry,smile,.0031)*around*line_at(UV.x,.388,.044);
				float temples=spot(chart,vec2(.085,.301),vec2(.023,.016));
				float fan_angle=atan(UV.x-.301,max(.0001,symmetry-.066));
				float crow=temples*smoothstep(.069,.084,symmetry)*smoothstep(.35,.91,cos(19.*fan_angle+seed*3.));
				float glabella=spot(chart,vec2(.007,.265),vec2(.0018,.011));
				float brow_line=UV.x+.0041*sin(47.*symmetry+seed)+.00085*sin(254.*symmetry);
				float wrinkle=(stitched(brow_line,.248,.002,pixel)+.65*stitched(brow_line,.237,.00159,pixel))
						*(1.-smoothstep(.027,.069,symmetry));
				float age=clamp(.17+.49*maturity+.32*senior,.0,1.)*(1.-.84*child);
				float maturity_line=age*(.73*wrinkle+.90*glabella+.72*crow)+(.29+.78*senior)*fold;
				skin_colour*=1.-.169*maturity_line*detail;
				depth=-.000089*maturity_line-.000069*crease+.000089*water-.000127*philtrum;
				// A few independent freckles on selected faces, fading
				// before the marks are smaller than a resolved pixel.
				vec2 cell=UV*vec2(237.,211.);
				vec2 id=floor(cell);
				float pigment=fine_hash(id+seed);
				vec2 dot_pos=fract(cell)-.21-.56*vec2(fine_hash(id+3.1),fine_hash(id+5.5));
				float freckle=smoothstep(.86,.99,pigment)*(1.-smoothstep(.065,.24,length(dot_pos)));
				skin_colour*=1.-vec3(.20,.29,.26)*freckle*(apple+.55*nose)*smoothstep(.26,.64,seed)
						*(1.-smoothstep(.00097,.0033,pixel));
			}
			if (beard>.012) {
				vec2 cells=UV*vec2(946.,1460.);
				float hair_id=fine_hash(floor(cells+vec2(.0,cells.x*.74)));
				float scatter_hair=(hair_id-.5)*.168*(1.-smoothstep(.00065,.0025,pixel));
				moustache=clamp(beard*(.893+.20*hair_id+scatter_hair),.0,.95);
				hair=max(hair,moustache);
			}
		}
		if(face<.998) {
			vec3 base=textureLod(skins,uv,max(3.55,broad)).rgb;
			vec3 corrected=mix(mean,base,.47)+(skin_colour-base)*.88;
			skin_colour=mix(max(corrected,mean*.38),skin_colour,face);
		}
		// The front of the neck occupies the top of the torso island.
		// Follow the clavicles in bind pose. Two slight transverse creases
		// disappear toward the nape, the jaw and the lower shirt collar.
		if(face<.01 && UV.y<.122 && close>.001) {
			float side=abs(UV.x-.770);
			float neck=(1.-smoothstep(.046,.089,side))*smoothstep(.018,.031,UV.y)*(1.-smoothstep(.095,.12,UV.y));
			float bend=UV.y+.006*sin(45.*side+seed*.8)+.00041*sin(146.*UV.x);
			float first=(bend-.053-.006*seed)/.004;
			float last=(bend-.077)/.0052;
			float fold=(exp2(-first*first)+.67*exp2(-last*last))*smoothstep(.007,.032,side);
			float muscle=line_at(side-.47*(.09-UV.y),.004,.012);
			float front=spot(vec2(side,UV.y),vec2(.0,.091),vec2(.012,.012));
			skin_colour*=1.-neck*((.028+.077*maturity)*fold+.137*front-.055*muscle);
			depth+=neck*(.00046*muscle-.000073*fold-.00126*front);
		}
		if(close>.001) n=raise_stitch(n,VERTEX,depth*close);
		float melanin=seed-.5;
		vec3 tone=vec3(1.018,1.027,1.056)+melanin*vec3(.028,.074,.104);
		skin_colour=max(skin_colour,vec3(.0005));
		c=tint*skin_colour*tone;
		vec3 hair_color=second*(.442+lum+.095*brow)+vec3(.004,.0021,.0013);
		hair_color*=1.+clamp(pore*1.6,-.19,.18)*close;
		c=mix(c,hair_color,hair*.975);
		float exposed=1.-hair;
		ROUGHNESS=.633+.17*hair-.148*moisture+.041*senior+.052*abs(pore);
		SPECULAR=(.304+.085*moisture)*(1.-.58*hair);
		scatter=(.69+.14*child+.17*thin)*exposed;
		ao+=exposed*(1.-ao)*(.233+.105*face);
		// Suppress the reflected strip at the opening of a speaking mouth.
		float rim=(1.-smoothstep(.004,.011,abs(UV.x-.4085)))*(1.-smoothstep(.022,.031,symmetry));
		float cavity=1.-smoothstep(.39,.715,COLOR.r);
		float facing=1.-smoothstep(.21,.7,abs(dot(n,VIEW)));
		float edge_shadow=smoothstep(.011,.022,symmetry)*smoothstep(.04,.44,articulation);
		float inner=rim*max(cavity,max(facing*(.72+.28*articulation),edge_shadow));
		c=mix(c,vec3(.039,.006,.005),.92*inner);
		ROUGHNESS=mix(ROUGHNESS,.94,inner);
		SPECULAR*=1.-inner;
		RADIANCE.a=max(RADIANCE.a,inner);
		scatter*=1.-inner;
	} else if (slot==9.) {
		// The iris follows the gaze while the socket chart, including the
		// tear duct and upper-lid shadow, stays registered to the eyelids.
		bool left_eye=eye_chart.x+.22*(.83-eye_chart.y)<.64;
		float side_eye=left_eye?1.:-1.;
		vec2 centre=left_eye?vec2(.5984,.8676):vec2(.6792,.7883);
		vec2 fixed_eye=(eye_chart-centre)*49.;
		vec2 socket=vec2(side_eye*fixed_eye.x-.131*fixed_eye.y,fixed_eye.y+.131*side_eye*fixed_eye.x);
		vec2 q=(UV-centre)*49.;
		q.y-=.050;
		float r=length(q)*.947;
		float pixel=clamp(fwidth(r),.014,.72);
		float inner=1.-smoothstep(.42,.88,shut);
		float limbus=1.-smoothstep(.929-pixel*.42,1.056+pixel*.42,r);
		float pupil=1.-smoothstep(.399-pixel*.36,.478+pixel*.35,r);
		float ring=smoothstep(.711,.957,r);
		vec3 pigment=pow(max(plain,vec3(.001)),vec3(2.2));
		float a=atan(q.y,q.x+.00001);
		float pattern=.6*sin(a*23.+r*3.)+.4*sin(a*61.+sin(a*17.)+r*8.);
		float streaks=(.225*pattern+.091*sin(a*97.+r*11.))*(1.-smoothstep(.044,.27,pixel));
		vec3 fibres=pigment*(.974+streaks)*(.44+.819*smoothstep(-.77,.714,q.y));
		fibres=mix(fibres,vec3(.168,.083,.028),.34*(1.-smoothstep(.471,.623+.087*pattern,r)));
		fibres=mix(fibres,vec3(.007,.005,.004),ring*.87);
		fibres=mix(fibres,vec3(.003,.002,.0016),pupil);
		float corners=smoothstep(.96,2.1,abs(socket.x));
		float duct=1.-smoothstep(-2.09,-1.23,socket.x);
		vec3 white=vec3(.466,.43,.392)*(1.-.44*corners);
		white=mix(white,vec3(.418,.172,.143),duct*.75);
		c=mix(white,fibres,limbus);
		float x=socket.x;
		float arc=socket.y+.65-.158*x*x+.103*x-shut*1.19;
		float lid_shadow=1.-smoothstep(-.063,.779,arc);
		float upper=1.-smoothstep(-.11,.16,arc);
		c*=1.-vec3(.544,.56,.52)*lid_shadow-.201*upper;
		float tear=stitched(socket.y,.69-.085*x*x-.064*x,.074,pixel)*(1.-corners);
		float sky=spot(q,vec2(.27,-.239),vec2(.114+pixel*.23,.092+pixel*.24));
		float rim=spot(q,vec2(-.37,.28),vec2(.061+pixel*.15,.073+pixel*.12));
		float arc_light=spot(q,vec2(-.2,-.437),vec2(.35,.176));
		float glint=(.755*sky+.26*rim+.053*arc_light+.033*tear)*inner*(1.-smoothstep(3.9,8.7,dist));
		glint*=1.-.7*lid_shadow;
		c+=glint*vec3(.728,.802,.922);
		EMISSION=vec3(.061,.074,.091)*glint;
		vec3 lid=textureLod(skins,vec3(.88,.88,cloth.x),0.).rgb*tint*vec3(.77,.68,.63);
		c=mix(lid,c,inner);
		ao=mix(ao,max(.81,ao),inner);
		ROUGHNESS=mix(.62,.235,inner);
		SPECULAR=.185+.079*inner;
		RADIANCE.a=.817;
	} else if (slot==5. && (plain.b>.68 || abs(plain.b-.286)<.04)) {
		// Physical laces are bound by barycentric weights to the vamp.
		// Rings and woven cord need different roughness at this scale.
		if (plain.b>.68 && plain.b<.84) {
			c=vec3(.195,.143,.081)*(.84+.23*UV.y);
			METALLIC=.77;
			SPECULAR=.405;
			ROUGHNESS=.53;
			RADIANCE.a=.52;
		} else {
			vec3 fibre=plain.b>.84?boot_colour(garment.w)*.471+vec3(.041,.032,.024):c*.421+vec3(.296,.272,.24);
			float weave=cos((UV.x*25.+UV.y*1.72)*6.2832);
			c=fibre*(.943+.081*weave*(1.-smoothstep(.007,.026,fwidth(UV.x))));
			ROUGHNESS=.819;
			SPECULAR=.116;
		}
	} else if (slot==5.) {
		vec3 leather=texture(skins,vec3(UV,cloth.x)).rgb;
		// The low trainers have a dark suede heel. Retain the perforations
		// and the heel panel even under the subdued palette of winter light.
		if (UV.y>.49) {
			float heel=1.-smoothstep(.064,.46,leather.r);
			leather+=vec3(.143,.141,.138)*heel;
		}
		c*=leather;
		if(plain.b>.36) {
			// A separate rubber outsole remains dark against snow. The
			// turned edge and toe cap stretch with the boot's own length.
			vec3 leather_tint=boot_colour(garment.w);
			float x=abs(plain.r-.5);
			float s=plain.g;
			float h=garment.y;
			float patch=dot(leather,vec3(.29,.57,.14));
			float brightness=.824+.204*smoothstep(.001,.097,patch);
			float v=garment.y;
			float tongue=spot(vec2(x,s),vec2(.0,.576),vec2(.219,.176))*smoothstep(.05,.084,v);
			float quarter=s-.423-.47*(.5-x)+.168*v;
			float panel=stitched(quarter,.0,.008,fwidth(quarter));
			float row=stitched(quarter,-.028,.004,fwidth(quarter));
			float flank=smoothstep(.21,.41,x)*smoothstep(.029,.049,v);
			brightness*=1.-.33*tongue+flank*(.19*row-.42*panel+.091*smoothstep(.0,.013,quarter));
			float edge_width=clamp(fwidth(h),.00029,.018);
			float grain=fine_hash(floor(vec2(garment.x+.39*garment.z,h-.04*garment.x)*773.))-.5;
			float detail=1.-smoothstep(2.51,7.56,dist);
			c=leather_tint*(brightness+.058*grain*detail);
			float height=h-.027-.009*pow(max(.0,(s-.762)*4.2),2.);
			float stripe=stitched(height,-.004,.0023,edge_width);
			float tread=stitched(height,-.014,.005,edge_width);
			float sole=1.-smoothstep(-.001,.001,height);
			float welt=stitched(height,.001,.0014,edge_width);
			float notch=1.-smoothstep(.15,.43,abs(fract(s*16.+.5*x)-.5));
			float print_edge=.034*tread*notch;
			vec3 rubber=vec3(.024,.022,.021)*(1.+.62*stripe-print_edge*16.);
			c=mix(c,rubber,sole);
			float cap=s-.745+.194*x*x;
			float thread=stitched(cap,.0,.0054,fwidth(cap));
			c*=1.-.19*smoothstep(.0,.04,cap)*(1.-sole);
			c*=1.-.31*thread*(1.-sole);
			float dash=.52+.43*cos((s*33.+x*14.)*6.2832);
			c+=vec3(.102,.079,.053)*welt*dash;
			float relief=.00077*welt+.00036*stripe-.00047*thread-.00073*print_edge*22.;
			relief+=(-.00057*panel+.00031*row)*flank;
			n=raise_stitch(n,VERTEX,relief*detail);
			ao=max(ao,.69);
		}
		if (UV.y>.49) {
			// A contrasting rubber sole on low trainers.
			float sole=1.-smoothstep(.025,.033,garment.y);
			float ridge=line_at(garment.y,.028,.0026);
			c=mix(c,vec3(.39,.386,.366)*(.62+.37*leather.r),sole*.88);
			c*=1.-.48*ridge;
		}
		ROUGHNESS=plain.b>.36?.675:.745;
		SPECULAR=plain.b>.36?.177:.16;
		RADIANCE.a=.943;
	} else if (slot==1.) {
		c*=.86;
		ROUGHNESS=.72;
		SPECULAR=.164;
	} else if (slot==12.) {
		// Actual lash ribbons sit on the moving eyelid.
		c=second*.32+vec3(.004,.003,.002);
		ROUGHNESS=.78;
		SPECULAR=.075;
	} else if (slot==13.) {
		// Thin tortoiseshell and brushed metal spectacle frames.
		c*=.81+.22*sin(UV.x*38.+UV.y*12.);
		ROUGHNESS=.335;
		SPECULAR=.37;
		RADIANCE.a=.53;
	} else if (slot==11.) {
		if (garment.y<.67 && plain.b>.86) {
			float h=garment.y/(1.1+plain.g);
			float pixel=fwidth(h);
			float heel=stitched(h,.058,.0013,pixel);
			float piping=stitched(h,.061,.0011,pixel);
			float fold=h-.089-.157*garment.z;
			vec2 pinch=crease_at(fold,.0051,1.)+.83*crease_at(fold+.012+.09*garment.x,.0055,.87);
			c=boot_colour(garment.w)*(.94-.31*heel+.14*piping+pinch.y);
			if(plain.r>.58) {
				// The turned cuff and seam are built along the open edge of
				// each boot. Its U direction spans the circumference.
				float edge_cord=stitched(UV.y,.24,.051,fwidth(UV.y));
				float rim=stitched(UV.y,.54,.026,fwidth(UV.y));
				float dash=.6+.4*sin(UV.x*502.65);
				float cuff=plain.r>.84?1.:smoothstep(.47,.68,UV.y);
				c*=1.+cuff*(-.22-.31*edge_cord+.39*dash*rim);
				c*=1.-.48*smoothstep(.65,.94,UV.y);
			}
			ao=max(ao,.69);
			n=raise_stitch(n,VERTEX,.0018*pinch.x+.00051*piping-.00047*heel);
		}
		ROUGHNESS=.692;
		SPECULAR=.178;
		RADIANCE.a=.935;
		RADIANCE.a=.5;
	} else if (slot==10.) {
		METALLIC=.6;
		ROUGHNESS=.3;
		SPECULAR=.44;
		RADIANCE.a=.48;
	} else {
		// All trim and fabric patterns use the undeformed garment. Stitch
		// spacing is in metres, so the same fabric works on different bodies.
		float kind=floor(plain.r*255.+.5);
		float y=garment.y/(1.1+plain.g);
		float x=garment.x;
		float side=abs(x);
		float z=garment.z;
		float near=1.-smoothstep(6.6,15.,dist);
		float tailor=mod(round(garment.w)+floor(round(garment.w)/16.)*3.,8.);
		float seam=plain.b*.06375;
		float pixel=clamp(fwidth(seam),.00024,.08);
		bool shirt=slot==2.;
		bool buttoned=shirt && (cloth.x==2. || cloth.x==6.);
		bool jersey=shirt && !buttoned;
		bool cuff_rib=slot==6. && kind==10.;
		bool coat=slot==6. && !cuff_rib;
		float person=floor(round(garment.w)/16.);
		float phase=6.28*fine_hash(vec2(person,tailor+1.));
		bool running=jersey ? person==11. || person==17. : kind==1.;
		float armhole=(plain.r-.5)*.102;
		float sleeve=jersey ? 1.-smoothstep(-.0014,.0014,armhole) : 0.;
		float sleeve_pixel=clamp(fwidth(armhole),.00024,.08);
		if (cloth.x>=0.) {
			vec3 uv=vec3(UV,cloth.x);
			vec4 tex=texture(cloths,uv);
			float interleave=tex.a;
			float lightness=tex.r;
			vec2 fold=(tex.gb-.5)*2.;
			if(jersey) {
				// Neutralise the old print on the shirt. The broad shadows of
				// the neutral pose must not move up with the raised sleeve.
				float wide=textureLod(cloths,uv,4.0).r;
				lightness=.5+(clamp(wide,.32,.645)-.5)*.49+(tex.r-wide)*.69;
				lightness=clamp(lightness,.331,.627);
				interleave=.0;
				if(cloth.x==5.) {
					float cuff=sleeve*(1.-smoothstep(.731,.772,y));
					lightness=mix(lightness,.497,cuff*.86);
					ao=mix(ao,max(.90,ao),cuff*.64);
					fold*=1.-.86*cuff;
				}
			} else if(buttoned) {
				interleave*=tailor<2.?.087:tailor<5.?.42:.74;
			} else if(coat && cloth.x==14.) {
				lightness=mix(.5,lightness,.42);
				fold*=.46;
			}
			c=mix(c,second,interleave)*lightness*2.;
			c*=1.-.144*smoothstep(.06,.68,length(fold));
			if (near>.01) n=bumped(n,VERTEX,UV,fold,1.08*near);
		}
		c=mix(c,vec3(dot(c,vec3(.27,.60,.13))),.086)*.978;
		float lift=.0;
		if(slot==8. && kind==11.){
			// Woven webbing with piping and two lines of lockstitch.
			float width=abs(fract(UV.x*4.)-.5)*.032;
			float binding=smoothstep(.0105,.0136,width);
			float cord=stitched(width,.0102,.00077,fwidth(width));
			float along=UV.y*102.;
			float stitch=.54+.42*sin(along*6.2832)*(1.-smoothstep(.24,.62,fwidth(along)));
			c*=1.-.33*binding;
			c=mix(c,second,cord*stitch*.33);
			lift=.00051*binding+.00038*cord;
		} else if(cuff_rib){
			// Knitted inner cuff, with a turned edge around the wrist.
			float rib=.5+.5*cos(UV.x*226.1947);
			float edge_rib=smoothstep(.87,.982,UV.y);
			c*=.586+.12*rib-.19*edge_rib;
			lift=.00032*rib+.00084*line_at(UV.y,.896,.051);
		} else {
			if (jersey) {
				// The opposing sleeves have their own UV islands. This keeps
				// the colour break exactly on the armhole, even during a wave.
				float collar=smoothstep(.796,.821,y)*(1.-smoothstep(.067,.098,side));
				float rim_width=mix(.006,.013,collar);
				float rib=(1.-smoothstep(rim_width-.001,rim_width+.002,seam));
				float cuff=sleeve*(1.-smoothstep(.738,.763,y));
				float band=clamp(collar+cuff,.0,1.)*rib;
				float panel=running?.46:(tailor==2. || tailor==6.)?.375:.0;
				c=mix(c,second,sleeve*panel);
				c=mix(c,c*.71+second*.19,band);
				lift+=.00096*band;
				if(running) {
					float piping=stitched(armhole,-.0048,.00147,sleeve_pixel);
					c=mix(c,second,piping*.87);
					float vent=smoothstep(.105,.142,side)*(1.-sleeve)*(1.-smoothstep(.685,.779,y));
					c*=1.-vent*.175;
					float perforation=fine_hash(floor(garment.xy*278.));
					c*=1.-vent*.12*perforation*near;
				} else if(tailor==1. || tailor==5.) {
					float line=abs(fract((garment.y+.09*z)*25.)-.5)*.04;
					float woven=stitched(line,.0,.00135,fwidth(garment.y));
					float pair=stitched(line,.0055,.00069,fwidth(garment.y));
					c=mix(c,second,(woven*.67+pair*.36)*(1.-band)*near);
				} else if(tailor==3. || tailor==7.) {
					// A small sewn pocket. All edges follow the same fabric.
					vec2 q=vec2(x-.076,garment.y*(1.-.732/max(y,.13)));
					float edge_x=abs(q.x)-.042;
					float bottom=-q.y-.048+.39*abs(q.x);
					float edge_y=max(q.y-.043,bottom);
					float border=max(edge_x,edge_y);
					float front=smoothstep(.045,.079,z)*(1.-sleeve);
					float pocket=(1.-smoothstep(-.0009,.002,border))*front;
					float welt=stitched(q.y,.036,.0012,fwidth(q.y))*pocket;
					float stitch=stitched(border,-.003,.00092,fwidth(border))*pocket;
					c*=1.-.09*pocket-.226*welt;
					c=mix(c,second,stitch*.32);
					lift+=.00134*pocket+.00062*welt;
				}
				// Variation in neck and cuff construction, attached to the front
				// and to the seam-distance field in the original bind pose.
				float front_yoke=smoothstep(.034,.083,z)*(1.-sleeve);
				float collar_edge=stitched(seam,rim_width,.00183,pixel);
				float welt=(1.-smoothstep(.0008,.0032,seam));
				c*=1.-band*.093-.162*collar_edge*clamp(collar+cuff,.0,1.)-.079*welt;
				lift+=.00069*collar_edge+.00071*band;
				if(!running && (tailor==0. || tailor==4.)) {
					// A short Henley placket, two horn buttons and a linked
					// rib binding distinguish the cut from the crew neck.
					float panel_top=smoothstep(.744,.748,y)*(1.-smoothstep(.811,.846,y))*front_yoke;
					float flap=(1.-smoothstep(.0118,.0141,side))*panel_top;
					float thread=stitched(side,.0098,.00078,fwidth(x))*panel_top;
					float hem_stitch=stitched(y,.748,.001,fwidth(y))*flap;
					c=mix(c,c*.54+second*.256,flap);
					c*=1.+thread*.29-hem_stitch*.34;
					float slot_y=min(abs(y-.764),abs(y-.791))*(1.1+plain.g);
					float radius=length(vec2(x,slot_y));
					float stud=stitched(radius,.0,.0054,fwidth(x))*front_yoke;
					float rim=stitched(radius,.0047,.001,fwidth(x))*front_yoke;
					vec3 horn=mix(vec3(.073,.046,.026),vec3(.39,.329,.26),step(.29,dot(second,vec3(.333))));
					c=mix(c,horn,stud);
					c*=1.+rim*.57;
					lift+=.00134*flap+.00221*stud-.00038*thread;
				} else if(tailor==6. || running) {
					float line=.763+.139*side-.39*x+.026*z;
					float edge_y=abs(y-line);
					float panel_edge=stitched(edge_y,.008,.00139,fwidth(y));
					float piece=(1.-smoothstep(.0,.004,y-line))*(1.-sleeve);
					c=mix(c,c*.71+second*.24,piece);
					c=mix(c,second,panel_edge*.58*(1.-sleeve));
					lift+=.00067*panel_edge;
				} else if(tailor==2.) {
					// Contrast knit with a separate shoulder yoke.
					float curve=y-.779-.097*side+.59*side*side+.003*sin(x*64.);
					float strip=stitched(curve,.0,.0021,fwidth(y));
					float band_top=1.-smoothstep(.0,.004,-curve);
					c=mix(c,second,(strip*.62+band_top*.23)*(1.-sleeve));
					lift+=.00095*strip;
				}

			} else if(buttoned) {
				if(tailor>=2. && tailor<5.) {
					float line=abs(fract(garment.y*25.+z*1.52)-.5)*.04;
					float check=stitched(line,.0,.0041,fwidth(garment.y));
					c=mix(c,second,check*.34*near);
				}
				float front=smoothstep(.048,.092,z)*(1.-smoothstep(.752,.797,y));
				float facing=front*(1.-smoothstep(.010,.014,side));
				float buttons=length(vec2(x,fract(y*20.+.2)*.083-.0415));
				float stud=stitched(buttons,.0,.0046,fwidth(garment.y))*front;
				c=mix(c,tint*.83,facing*.51);
				c=mix(c,vec3(.51,.49,.436),stud*.81);
				lift+=.0016*facing+.0013*stud;
			} else if(slot==4.) {
				if(running) {
					float offset=cloth.x<1.?.015:0.;
					float outer=.621-.039*smoothstep(.13,.5,y)+offset;
					float width=min(abs(UV.x-outer),abs(UV.x-.191-offset));
					float stripe=stitched(width,.0,.0027,fwidth(UV.x));
					c=mix(c,second,stripe*.81);
				} else if(kind==5.) {
					float pleat=cos(UV.x*34.56+.8*sin(UV.y*5.));
					c*=.98+.105*pleat+.038*cos(UV.x*78.);
					c*=1.-.25*line_at(y,.559,.015);
				} else {
					float h=1.1+plain.g;
					float side_n=side/h;
					float sheen=smoothstep(.017,.069,z);
					float knees=spot(vec2(side_n,y),vec2(.055,.289),vec2(.041,.067));
					float thigh=spot(vec2(side_n,y),vec2(.061,.423),vec2(.046,.124));
					float wash=.154*knees+.109*thigh;
					c*=.917+wash*sheen;
					// Diagonal stress from pockets, the knee and the ankle.
					float tug=y-.475+.48*side_n+.036*z-.008*sin(41.*x+phase);
					float ankle=y-.112-.33*side_n+.304*z;
					float knee=y-.266-.46*side_n+.319*z+.003*sin(x*39.+phase);
					vec2 tension=crease_at(tug,.005,1.)+.83*crease_at(tug+.018+.1*z,.007,.76);
					tension*=thigh;
					tension+=(crease_at(knee,.006,.716)+crease_at(knee-.018,.004,.817))*knees;
					tension+=crease_at(ankle,.0065,1.14)+crease_at(ankle+.024,.004,.75);
					c*=1.+tension.y*near;
					lift+=.00135*tension.x;
					float cuff=stitched(y,.070,.0017,fwidth(y));
					float hemline=stitched(y,.068,.001,fwidth(y));
					c*=1.+.21*cuff-.23*hemline;
					lift+=.00051*cuff;

				}
			}
			if(shirt || coat) {
				float body_scale=1.1+plain.g;
				vec3 relative=garment.xyz/body_scale;
				vec2 wrinkles=gathered(relative,phase,coat,jersey,sleeve);
				c*=1.+wrinkles.y*near;
				lift+=.00132*wrinkles.x;
			}
			if(slot==8. && cloth.x==15. && garment.y<.56) {
				// Soft turn-down on the taller boots.
				vec2 pile=garment.xy+vec2(.4,-.085)*garment.z;
				float fleck=fine_hash(floor(pile*537.))-.5;
				c=mix(c,boot_colour(garment.w),.47)+vec3(.029,.023,.020);
				c*=1.+.179*fleck*near;
				lift+=.000149*fleck;
			}
			if(slot==7. && cloth.x==15.) {
				// Alternating knit ribs stretch about the scarf and hat.
				float cord=x+z*.57+sin(28.*garment.y)*.0019;
				float strip=abs(fract(cord*119.)-.5)*.0084;
				float rib=stitched(strip,.0,.00197,fwidth(cord));
				float rim=stitched(seam,.013,.00252,pixel);
				c*=.949+.109*rib+.14*rim;
				lift+=.00052*rim+.00034*rib;
			}
			if(slot==8. && cloth.x<-.5 && kind!=11. && side<.018 && z>.069 && garment.y>.63) {
				// Metal teeth lie on the centre strip of the zip, present in
				// the mesh. Buttons and backpack webbing use separate slots.
				float limit=1.-smoothstep(.006,.009,side);
				float slot_line=stitched(side,.0,.0011,fwidth(x));
				float tape=stitched(side,.0019,.00131,fwidth(x));
				float pitch=abs(fract(garment.y*177.+step(.0,x)*.5)-.5)*.00565;
				float tooth=stitched(pitch,.0,.0017,fwidth(garment.y));
				c=mix(c,vec3(.243,.239,.21),.42*tooth*tape*limit);
				c*=1.-.41*slot_line*limit;
				lift+=.00069*tape;
			}
			if(coat) {
				float scale=1.1+plain.g;
				float body=smoothstep(.038,.081,z)*(1.-smoothstep(.138,.204,side));
				float torso=smoothstep(.372,.408,y)*(1.-smoothstep(.82,.886,y));
				float fabric_width=clamp(fwidth(garment.y),.00038,.043);
				bool puffer=cloth.x==14.;
				bool wool=cloth.x==15.;
				float arm=smoothstep(.113,.144,side/scale)*(1.-smoothstep(.695,.84,y));
				if(puffer) {
					// Curved baffles compress at the closure and armholes.
					float quilt=garment.y-.391*side*side+.008*sin(12.*x+phase*.47)+.009*z;
					float spacing=(tailor==2. || tailor==7.)?.124:.093;
					float row=(fract(quilt/spacing)-.5)*spacing;
					float staple=row/max(.0021,fabric_width);
					float groove=row/.0108;
					float stitch=exp2(-staple*staple)*min(1.,.0021/fabric_width);
					float trough=exp2(-groove*groove);
					float end=smoothstep(.0,.014,side);
					float puff=(1.-smoothstep(.856,.905,y))*end;
					lift+=puff*(-.00211*trough-.00039*stitch);
					c*=1.-puff*(.184*trough+.132*stitch);
				}
				// Two cut-in welt pockets with a rolled edge and dark opening.
				vec2 local=vec2(side-.107*scale/1.76,(y-.578)*scale);
				vec2 slit=mat2(vec2(.49,-.872),vec2(.872,.49))*local;
				bool patched=cloth.x<.0 && (person==1. || person==8. || person==15. || person==20.);
				float pocket=patched?.0:body*(1.-smoothstep(.062,.067,abs(slit.x)));
				float trim=stitched(slit.y,.0,.012,fabric_width)*pocket;
				float opening=stitched(slit.y,.0023,.0023,fabric_width)*pocket;
				float seam_row=stitched(abs(slit.y),.0092,.00081,fabric_width)*pocket;
				c*=1.-.25*trim-.42*opening+.32*seam_row;
				lift+=.00381*trim-.00307*opening;
				// A second colour plane follows the shoulders and upper sleeve.
				float curve=(y-.748)*scale-.284*side+.114*z+.006*sin(23.*x+phase);
				float edge_y=stitched(curve,.0,.00189,fabric_width);
				if(tailor==1. || tailor==4. || tailor==7. || running) {
					float upper=smoothstep(-.003,.003,curve);
					float inside=smoothstep(.021,.046,side);
					c=mix(c,c*.584+second*.113,upper*inside*.76);
					c*=1.+edge_y*.31;
					lift+=.00086*edge_y;
				}
				if(wool) {
					// Overlapping buttoned front and the shadow under its lip.
					float roll_edge=stitched(x,.0023,.0023,fwidth(x))*body*torso;
					float stitch=stitched(x,.026,.00096,fwidth(x))*body*torso;
					c*=1.-.24*roll_edge+.27*stitch;
					lift+=.00062*stitch- .00084*roll_edge;
				} else {
					float front=body*smoothstep(.50,.523,y)*(1.-smoothstep(.822,.869,y));
					float flap=stitched(side,.0,.017,fwidth(x))*front;
					float thread=stitched(side,.0127,.00081,fwidth(x))*front;
					c*=1.-flap*.22+thread*.29;
					lift+=.00161*flap;
				}
				if(y<.75) {
					float cuff=stitched(y,.54,.008,fwidth(y))*arm;
					c*=1.-.189*cuff;
					lift+=.00121*cuff;
				}
				if(wool && (tailor==2. || tailor==5.)) {
					float line=abs(fract((garment.y+.073*z)*14.)-.5)*.07143;
					float thread=stitched(line,.0,.00274,fabric_width);
					float warp=abs(fract((x+.41*z)*14.)-.5)*.07143;
					thread+=stitched(warp,.0,.0025,fwidth(warp));
					c*=1.-.13*thread;
				}
			}
			if(near>.005 && (shirt || slot==4. || coat || slot==7.)){
				if(jersey && abs(armhole)<seam){
					seam=abs(armhole);
					pixel=sleeve_pixel;
				}
				float trough=stitched(seam,.0,.00109,pixel);
				float ridge=stitched(seam,.0024,.00163,pixel);
				float seam_row=stitched(seam,.0052,.00078,pixel);
				float dash=dot(garment.xyz,vec3(.895,.99,.544))*224.;
				float strand=.53+.43*sin(dash*6.2832)*(1.-smoothstep(.26,.65,fwidth(dash)));
				float fine_line=seam_row*strand;
				c*=1.+near*(.089*ridge-.21*trough+.249*fine_line)*(coat?.56:.985);
				lift+=near*(.00038*ridge-.00022*trough+.00018*fine_line)*(coat?.41:.78);
			}
		}
		if(near>.005) {
			// Warp and weft are only visible before they become subpixel.
			vec2 weave=vec2(x+.39*z,garment.y-.07*z)*vec2(457.,591.);
			float fade=1.-smoothstep(.34,1.17,max(fwidth(weave.x),fwidth(weave.y)));
			float thread=sin(weave.x*6.2832)*sin(weave.y*6.2832);
			float slub=fine_hash(floor(weave))-.5;
			c*=1.+fade*(.088*thread+.136*slub);
			lift+=fade*(.000103*thread+.000072*slub);
			n=raise_stitch(n,VERTEX,lift*near);
		}
		SPECULAR=coat?.153:.086;
		ROUGHNESS=coat?.778:.91;
		c+=c*edge*edge*.18;
	}
	ao*=.62+.38*smoothstep(0.,.13,hem);
	NORMAL=n;
	ALBEDO=c*(.48+.52*ao);
	AO=ao;
	AO_LIGHT_AFFECT=.31;
	gloss=SPECULAR;
}

// A narrow red scatter profile softens the transition across the nose and
// cheeks. Evaluate it under the actual lamp or sun so it follows cast shadows.
// The specular lobe uses the same roughness and normal as the indirect light.
void light() {
	float cosine=dot(NORMAL,LIGHT);
	float nl=max(.0,cosine);
	vec3 sun=LIGHT_COLOR*(ATTENUATION/PI);
	float flex=max(.0,.236-abs(cosine));
	vec3 diffuse=vec3(nl+flex*flex*smoothstep(.58,.85,ROUGHNESS));
	if(scatter>.001) {
		vec3 width=scatter*vec3(.5,.31,.234);
		// Smooth positive part with continuous slope at the terminator.
		vec3 wrap=max(vec3(.0),width-abs(cosine));
		diffuse+=wrap*wrap/(4.*width);
		float bleed=max(.0,-cosine)*scatter;
		diffuse+=vec3(.073,.03,.019)*bleed;
	}
	DIFFUSE_LIGHT+=sun*diffuse;
	if(nl>.0) {
		vec3 h=normalize(LIGHT+VIEW);
		float nh=max(.0,dot(NORMAL,h));
		float nv=max(.012,dot(NORMAL,VIEW));
		float vh=max(.0,dot(VIEW,h));
		float r=max(.037,ROUGHNESS*ROUGHNESS);
		float rr=r*r;
		float f=nh*nh*(rr-1.)+1.;
		float visibility=.5/max(.024,nl*(nv*(1.-r)+r)+nv*(nl*(1.-r)+r));
		vec3 f0=mix(vec3(.16*gloss*gloss),ALBEDO,METALLIC);
		vec3 fresnel=mix(f0,vec3(.56),pow(1.-vh,5.));
		SPECULAR_LIGHT+=sun*(nl*visibility*rr/(f*f))*fresnel*SPECULAR_AMOUNT*min(1.,gloss*12.);
	}
}
