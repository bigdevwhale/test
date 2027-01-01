// Match tools/folk_footwear.cut. The same profile is applied to the shoe
// shell, laces, straps and sole before the foot and toe bones rotate them.
float shoe_cut(float kind, float season) {
	if (season==2.) return kind==.0 || kind==11. || kind==16. || kind==23. || kind==24. || kind==26.?6.:5.;
	if (kind>=24.) return 4.;
	if (kind==11. || kind==16. || kind==17. || kind==23.) return 1.;
	if (season==.0 && (kind==6. || kind==7. || kind==9. || kind==18. || kind==19. || kind==21.)) return 2.;
	if ((kind>=2. && kind<=4.) || kind==10. || (kind>=12. && kind<=14.)
		|| (season==1. && ((kind>=6. && kind<=9.) || (kind>=18. && kind<=21.)))) return 3.;
	return .0;
}

float shoe_fit(inout vec3 point, inout vec3 normal, float id, float season) {
	float kind=floor(id/16.);
	float style=shoe_cut(kind,season);
	float size=kind>=24.?.774:kind>=17. || (kind>=5. && kind<=10.)?.909:1.;
	float s=(point.z/size+.078)/.27;
	float toe=smoothstep(.58,.988,s);
	float upper=smoothstep(.011,.058,point.y/size);
	bool formal=style==2. || style==3.;
	bool runner=style==1. || style==6.;
	float waist=smoothstep(.237,.426,s)*(1.-smoothstep(.483,.717,s));
	float width=1.+(formal?-.142:runner?.084:.031)*toe;
	width-=waist*(formal?.062:.023);
	float lift=1.+upper*(style==2.?-.16:formal?-.073:style>=5.?.063:.0);
	if (style==2.) {
		// Draw the leather in behind the heel. The front stays wide
		// enough for the tongue to cover the start of the ankle.
		float counter=smoothstep(.047,.094,point.y/size)*(1.-smoothstep(.306,.585,s));
		width-=.16*counter;
		point.z+=counter*size*.012;
		lift+=counter*.071;
	}
	float centre=sign(point.x)*(.091-.004*toe)*size;
	point.x=centre+(point.x-centre)*width;
	// The underside must keep its measured ground-contact positions.
	point.z+=size*(formal?.014:runner?.008:.003)*toe*smoothstep(.024,.077,point.y/size);
	point.y*=lift;
	normal=normalize(normal/vec3(width,lift,1.));
	return style;
}

// Both the silhouette and the stitch use the same curved sewing line.
// The first value counts complete rows with a seam at each integer.
vec2 baffle(vec3 p, float id) {
	float style=mod(id+floor(id/16.)*3.,8.);
	float spacing=(style==2. || style==7.)?.124:.093;
	float along=p.y-.391*p.x*p.x+.008*sin(12.*p.x+id*.43)+.009*p.z;
	return vec2(along/spacing-.5,spacing);
}

// The narrow shirt and the wide sweatshirt use the same animated skeleton.
// The pattern is determined by the resident and the colourway at every LOD.
bool summer_skirt(float kind) {
	return kind==6. || kind==7. || kind==9. || kind==18. || kind==19.;
}

bool shirt_dress(float id,float season) {
	int k=int(id/16.);
	int swatch=int(id)-16*k;
	return season==.0 && summer_skirt(float(k)) && (swatch*5+k*3+6)%13<5;
}

// Linear cotton, denim, twill and skirt swatches. Keep a little of the
// source dye in each to retain the differences between households.
const vec3 COTTON_SWATCH[24]={
	vec3(.030,.037,.063),vec3(.095,.130,.105),vec3(.730,.680,.558),vec3(.198,.098,.082),
	vec3(.275,.342,.356),vec3(.397,.238,.127),vec3(.153,.212,.270),vec3(.314,.061,.040),
	vec3(.479,.205,.141),vec3(.133,.246,.250),vec3(.250,.120,.100),vec3(.036,.040,.037),
	vec3(.337,.309,.205),vec3(.175,.047,.074),vec3(.604,.571,.509),vec3(.254,.242,.162),
	vec3(.181,.098,.060),vec3(.051,.091,.144),vec3(.314,.138,.026),vec3(.067,.089,.105),
	vec3(.242,.347,.323),vec3(.019,.102,.100),vec3(.037,.084,.175),vec3(.456,.205,.216)
};
const vec3 TWILL_SWATCH[14]={
	vec3(.040,.065,.102),vec3(.022,.028,.037),vec3(.038,.060,.080),vec3(.044,.048,.042),
	vec3(.063,.091,.127),vec3(.246,.178,.109),vec3(.093,.127,.168),vec3(.539,.392,.235),
	vec3(.051,.082,.112),vec3(.056,.072,.087),vec3(.063,.074,.053),vec3(.065,.051,.042),
	vec3(.033,.033,.040),vec3(.198,.188,.162)
};
const vec3 SKIRT_SWATCH[12]={
	vec3(.036,.050,.087),vec3(.156,.068,.070),vec3(.107,.136,.181),vec3(.093,.056,.060),
	vec3(.127,.162,.122),vec3(.095,.087,.084),vec3(.067,.109,.117),vec3(.125,.089,.082),
	vec3(.063,.100,.120),vec3(.130,.058,.074),vec3(.209,.122,.093),vec3(.042,.053,.056)
};

void outfit(inout vec3 primary,inout vec3 trim,float fabric_slot,float id,float season) {
	int k=clamp(int(id/16.),0,27);
	int j=int(id)-16*k;
	int index=(k*7+j*5+j/3)%24;
	if (shirt_dress(id,season)) {
		// The front, back, sleeves and lower panels come from one bolt.
		primary=mix(SKIRT_SWATCH[index%12],COTTON_SWATCH[index],.42);
		trim=mix(vec3(.58,.526,.414),primary,.653);
		return;
	}
	if (fabric_slot==2. || fabric_slot==6.) {
		bool shell=fabric_slot==6.;
		if (shell) index=(j*7+k*11+int(season)*5)%24;
		bool youth=k>=23;
		vec3 dye=COTTON_SWATCH[index];
		float source=youth?.49:shell?.31:.247;
		vec3 neutral=vec3(dot(primary,vec3(.27,.57,.16)));
		primary=mix(dye,mix(primary,neutral,youth?.052:.127),source);
		trim=mix(trim,primary,shell?.641:.522);
	} else if (fabric_slot==4.) {
		int tone=(k*5+j*11+3)%14;
		bool skirt=season==.0 && summer_skirt(float(k));
		vec3 dye=skirt?SKIRT_SWATCH[index%12]:TWILL_SWATCH[tone];
		bool track=(k==11 || k==17) && season==.0;
		primary=mix(dye,primary,track?.804:skirt?.37:season>.0?.69:.345);
		trim=mix(trim,primary,skirt?.513:.383);
	}
}

bool short_sleeve(float kind) {
	return kind<=1. || kind==5. || kind==6. || kind==8. || kind==11.
		|| (kind>=15. && kind<=18.) || kind==20. || kind==22.
		|| kind==23. || kind==25. || kind==27.;
}

// 1 overshirt, 2 cardigan, 3 dropped hood, 4 polo, 6 dress. A resident
// keeps their cut and colour across every detail and shadow level.
const int SUMMER_CUT[28]={
	4,1,2,3,2,4,4,2,1,2,2,0,3,2,2,1,4,0,4,2,1,2,0,0,3,0,3,0
};
float summer_cut(float id, float season) {
	if (season>.0) return .0;
	int kind=clamp(int(id/16.),0,27);
	if (shirt_dress(id,season)) return 6.;
	int cut=SUMMER_CUT[kind];
	int roll=(int(id)*4+kind*6+2)%13;
	int limit=cut==2?5:cut==3?9:8;
	return roll<limit?float(cut):.0;
}

// Folding the long shirt exposes the new forearm mesh. With only PED4
// installed, or at the last detail level, leave the original cuffs down.
uniform sampler2D shirt_ink : hint_default_black,filter_linear_mipmap,repeat_disable;
bool rolled_shirt(float id,float season) {
	int k=clamp(int(id/16.),0,27);
	return season==.0 && SUMMER_CUT[k]==2 && summer_cut(id,season)!=2.
		&& (int(id)*7+3*k+6)%11<7 && textureSize(shirt_ink,0).x>512;
}
float cuff_height(float id) {
	float k=floor(id/16.);
	bool blouse=(k>=5. && k<=10.) || (k>=17. && k<23.);
	return (blouse?.520:.511)+.077+.022*fract(.382*id+.16);
}

bool cargo_cut(float id, float season) {
	if (season>.0) return false;
	int k=int(id/16.);
	bool pockets=k==0 || k==1 || k==3 || k==8 || k==12 || k==15 || k==20 || k>=22;
	int tone=(int(id)-16*k)*5+2*k+9;
	return pockets && (tone%13)<4;
}

vec3 cargo_dye(float id, vec3 base) {
	int tone=(int(id)+3*int(id/16.))%5;
	vec3 dye=tone==0?vec3(.113,.097,.069):tone==1?vec3(.066,.077,.061):
		tone==2?vec3(.082,.091,.092):tone==3?vec3(.136,.117,.086):vec3(.051,.054,.052);
	return mix(dye,base,.12);
}

// Thigh skinning carries the front panel upwards when sitting. Let its last
// few rows roll over the knees and hang down under their own weight, while
// the back remains on the bench. Short and long skirts have different hems.
void seated_skirt(inout vec3 point, inout vec3 normal, vec3 rest, float kind, float height, float seated) {
	bool long_skirt=kind==9.;
	float end=long_skirt?.245:kind==7. || kind==19.?.304:.294;
	vec3 p=rest/height;
	float u=(end+.078-p.y)/.078;
	float front=smoothstep(-.064,.049,p.z)*seated;
	float over=smoothstep(-.11,1.134,u)*front;
	float bend=smoothstep(.379,1.111,u)*front;
	float pleat=.003*cos(p.x*86.)+.002*sin(p.x*137.);
	point.z+=height*over*(long_skirt?.031:.076)+pleat*bend;
	point.y+=height*(.004*over-.071*bend);
	float angle=1.05*bend;
	normal.yz=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*normal.yz;
}

bool crossbody_bag(float kind, float season) {
	return (season<2. && (kind==5. || kind==7. || kind==19.))
		|| (season==.0 && (kind==10. || kind==16. || kind==21.));
}

// Keep the fabric under the webbing. The messenger bag crosses the shirt
// diagonally, while the two shoulder straps of a rucksack run vertically.
float strap_pressure(vec3 p, float kind, float season) {
	bool sling=crossbody_bag(kind,season);
	bool pack=season>.0?kind>=23.:kind==22. || kind==23.;
	if (!sling && !pack) return .0;
	float front=smoothstep(.018,.056,p.z);
	float rear=season>.0?1.-smoothstep(-.044,-.006,p.z):.0;
	float across=.0;
	if (sling) {
		// The longer diagonal between the hip and the shoulder bends
		// inward on the back. Do not inflate the coat through this run.
		float y=p.y-.69;
		float bias=min(.827*y-.027,.485*y-.019);
		across=1.-smoothstep(.020,.056,abs(p.x-bias));
	} else {
		// Both shoulder loops run behind the pack. At the bottom the
		// shorter return straps curve around the sides of the waist.
		float loop=1.-smoothstep(.011,.041,abs(abs(p.x)-.062));
		float back=1.-smoothstep(.081,.116,abs(p.x));
		across=mix(loop,back,rear);
	}
	return across*(front+rear)*smoothstep(.51,.57,p.y);
}

// Round the bend over the shoulder, then carry each end around the
// outer cloth to meet the upper and lower seams of the pack.
void strap_fit(inout vec3 point, float h, float kind, float season) {
	vec3 p=point/h;
	float turn=smoothstep(.767,.835,p.y)*(1.-smoothstep(.849,.881,p.y));
	if (kind<23.) {
		// The larger bag already has a taller arc on the shoulder.
		float rise=kind==16.?.002:season>.0?.023:.012;
		point.y+=turn*rise;
		point.z-=turn*(1.-smoothstep(-.037,.018,p.z))*(season>.0?.022:.011);
		return;
	}
	if (season==2.) {
		turn*=1.-smoothstep(-.028,.0,p.z);
		point.y+=turn*.012;
		point.z-=turn*.014;
	}
	float end=smoothstep(.031,.076,-p.z)*(1.-smoothstep(.086,.113,abs(p.x)));
	float low=smoothstep(.534,.561,p.y)*(1.-smoothstep(.581,.627,p.y));
	float high=smoothstep(.697,.734,p.y)*(1.-smoothstep(.753,.815,p.y));
	// On the taller children's puffer the last row of the shortened
	// shoulder strap sits higher than the rounded top of the rucksack.
	bool puffer=season==2. && (kind==24. || kind==26.);
	if (puffer) {
		point.x-=sign(p.x)*end*(.005*low+.013*high);
		point.y-=end*.011*high;
		point.z-=end*(.009*low+.006*high);
	}
	point.z-=end*(.019*low+.014*high);
	point.x-=sign(p.x)*end*(.017*low+.005*high);
	point.y+=end*(.014*low-.016*high);
}

// Bind-space drape is applied before skinning. The pattern and the hem share
// the same rest coordinates even at split UV edges. On panels CUSTOM2.b stores
// body height. On the two drawcords it stores distance from the eyelet.
// Return the changing tension and the amount of compression for the finer
// creases in the pixel shader. Those can move while the weave stays fixed.
vec2 drape(inout vec3 point, inout vec3 normal, inout float shade, vec2 panel, vec4 data, vec4 walk, vec4 state, float arm) {
	if (panel.y==8.) {
		// The cord lags the shoulder and swings forward at foot contact.
		// A shared curve keeps each metal tip on the last row of its braid.
		float loose=data.b*data.b;
		float phase=6.283185*walk.z-.94*data.b-.29*sign(point.x);
		float sway=.0019*sin(6.283185*state.x+.64*walk.x);
		point.x+=loose*(sway+.013*sin(phase)*walk.w);
		point.y+=loose*.0025*walk.w*(.5+.5*cos(2.*phase));
		point.z+=loose*.009*walk.w*(.52+.48*sin(2.*phase-.92));
		return vec2(.0);
	}
	bool top=panel.y==2.;
	bool coat=panel.y==6. && data.b>.015;
	bool legs=panel.y==4.;
	if (!top && !coat && !legs) return vec2(.0);
	bool distant=panel.x< -1.5;
	float h=1.1+data.b;
	vec3 p=point/h;
	float side=abs(p.x);
	float sign_x=sign(p.x);
	float kind=floor(walk.x/16.);
	if (coat && walk.y==1. && (kind==1. || kind==15.)) {
		// On the open field jacket slot 6 is the shirt underneath,
		// while slot 3 carries the shell and its four flap pockets.
		// Let the shirt follow the torso without adding coat volume.
		if (distant) {
			// The simplified chest spans the shoulder with one long face.
			// Recess the hidden sides, keeping the open collar centred.
			float overlap=smoothstep(.011,.037,side)*smoothstep(.698,.736,p.y);
			point.z-=.024*overlap*smoothstep(.006,.041,p.z);
		}
		return distant?vec2(p.y,arm):vec2(.0);
	}
	float style=mod(walk.x+kind*3.,8.);
	float seed=fract(.618034*walk.x+.347);
	float cut=fract(.382*walk.x+.16);
	float roomy=style==3. || style==6.?.95:style==.0 || style==5.?.51:.11;
	float ease=mix(roomy,seed,.21);
	float step_phase=6.283185*walk.z;
	float step_wave=sin(step_phase-.54)*walk.w;
	float weight=sign_x*step_wave;
	float panel_size=1.;
	float push=.0;
	float incline=.0;
	vec2 stress=vec2(.0);
	vec3 direction=vec3(.0);
	if (legs) {
		if (walk.y==.0 && summer_skirt(kind)) {
			// A gored skirt and a straighter office skirt use the same
			// waistband. Put added length below the fullest part of the hip.
			float waistline=kind==9.?.244:kind==7. || kind==19.?.303:.295;
			float loose=1.-smoothstep(waistline,.526,p.y);
			float swing=sin(step_phase-1.28)*walk.w;
			float relax=loose*(1.-state.y);
			bool dress=shirt_dress(walk.x,walk.y);
			bool full=kind==6. || kind==18. || style==4. || dress;
			float lengthen=kind==9.?.009+.052*seed:style==.0 || style==4.?.099:
				kind==7. || kind==19.?.013+.068*cut:.026+.052*cut;
			float fullness=full?.021+.036*cut:-.004+.028*seed;
			if (dress) {
				lengthen=kind==9.?.048:.081+.034*cut;
				fullness=.038+.029*seed;
			}
			point.y-=lengthen*relax;
			point.x+=relax*loose*.027*swing;
			direction=vec3(p.x,.0,p.z-.012);
			push=fullness*loose*(1.-.55*state.y);
			if (!distant) {
				// Keep the rolled facing turned inwards.
				vec3 outwards=normalize(vec3(.69*p.x,-.008,p.z-.012));
				if (dot(normal,outwards)<-.17) outwards=-outwards;
				normal=normalize(mix(normal,outwards,.636*loose));
				float angle=atan(p.x,p.z-.012);
				float fold=angle*(full?12.:8.)+p.y*3.1+seed*3.5;
				fold+=swing*.61*loose;
				float flute=loose*(full?.0104:.0059);
				point.y+=loose*.0075*sin(fold)*(.4+.6*walk.w);
				float pull_side=clamp(p.x*19.,-1.,1.)*step_wave;
				push+=flute*(.55+sin(fold))+.006*relax*max(.0,pull_side);
				normal.xz-=flute*cos(fold)*vec2(direction.z,-direction.x)*(full?378.:230.);
				if (state.y>.0 && p.y<.51 && p.z>.032 && textureSize(shirt_ink,0).x>512) {
					// When the front panel rotates onto the thighs it lies
					// under the resting palms. Ease the flare out to the sides.
					float lap=smoothstep(.031,.063,p.z)*(1.-smoothstep(.428,.51,p.y))*state.y;
					float under=kind==9.?.081:kind==7. || kind==19.?.071:.069;
					float level=under+.012*smoothstep(.29,.434,p.y)-.0023*smoothstep(.074,.10,side);
					point.z+=h*lap*(min(level,p.z)-p.z);
					push*=1.-lap;
					normal=normalize(mix(normal,vec3(.0,.0,1.),.81*lap));
				}
			}
		} else {
			// A fitted trouser follows the measured knee and ankle centre
			// of each block. This taper acts on the front and back as well
			// as the two seams. At the end it opens above the shoe tongue.
			bool slim=(kind>=5. && kind<=10.) || (kind>=17. && kind<23.);
			bool jog=kind==11. || kind==17.;
			bool utility=cargo_cut(walk.x,walk.y);
			bool youth=kind>=23.;
			bool straight=style==2. || style==6. || kind==14. || kind==4.;
			float falloff=1.-smoothstep(.372,.489,p.y);
			float to_hip=smoothstep(.204,.438,p.y);
			float calf=smoothstep(.071,.151,p.y)*(1.-smoothstep(.203,.284,p.y));
			float ankle=1.-smoothstep(.087,.235,p.y);
			float shin=smoothstep(.041,.107,p.y)*(1.-smoothstep(.203,.346,p.y));
			float knees=smoothstep(.178,.255,p.y)*(1.-smoothstep(.275,.358,p.y));
			float centre=mix(.055+.004*calf,.051,to_hip);
			if (kind==2. || kind==4. || kind==14.) centre+=.005;
			float behind=mix(slim?-.006:-.004,.016,smoothstep(.208,.404,p.y));
			direction=vec3(p.x-sign_x*centre,.0,p.z-behind-.002*to_hip+.005*calf);
			float free_ankle=smoothstep(walk.y==.0?.038:.074,walk.y==.0?.064:.145,p.y);
			float inseam=smoothstep(.002,.047,side);
			// Men's straight and children's jeans are wide through the calf
			// in the base cut. The women's slim block needs ankle clearance.
			float opening=straight?-.0035:-.010-.006*cut;
			float lower=straight?-.0045:-.0098;
			if (utility) {
				opening=-.002;
				lower=.0008;
			}
			if (kind==15.) {
				opening+=.004;
				lower+=.005;
			}
			if (slim) {
				opening=straight || utility?.017+.006*cut:.004+.009*seed;
				lower=straight || utility?.0075:.0006+.002*cut;
			}
			if (jog) {
				opening=slim?.009:.0;
				lower=slim?.011:.003;
			}
			if (youth) {
				opening=-.011;
				lower=-.006;
			}
			float room=mix(lower,opening,ankle)+calf*(straight?.0006:.0035);
			room+=mix(.0,.004,seed)-knees*(slim?.0009:.0017);
			float thigh=utility?.009:slim?.0028+.009*ease:-.004+.008*ease;
			push=falloff*mix(room,thigh,smoothstep(.246,.383,p.y));
			panel_size=mix(.15,1.,inseam)*mix(walk.y==.0?.43:.0,1.,free_ankle);
			if (!distant) {
				float stack=shin*(1.-smoothstep(.105,.181,p.y));
				float stride=sin(step_phase+.53)*sign_x*walk.w;
				float bend=.17+.65*max(.0,stride)+.68*state.y;
				float loose=stack*(.0024+.0038*cut)+knees*bend*.0049;
				float gather=(p.y+(.27*sign_x-.65*p.y)*p.z+.23*side)*139.+seed*6.1+weight*.93;
				push+=loose*(.12+.84*sin(gather));
				incline=72.*loose*cos(gather);
				stress=vec2(stride,bend);
			}
			// Jeans tucked into a boot share its volume and flicker through
			// the leather. Gather them round the shin below the rim.
			bool boots=(walk.y==1. && (kind==8. || kind==10. || kind==20. || kind==21.)) ||
				(walk.y==2. && (kind==5. || kind==8. || kind==17. || kind==20. || kind==22.));
			if (boots) {
				float tucked=1.-smoothstep(.146,.172,p.y);
				point.xz-=direction.xz*h*.36*tucked;
				push*=1.-tucked;
			}
		}
	} else {
		// Draw the fabric into the side seams. The centre of a coat stays
		// flush with its zip and the tops of the sleeves follow the yoke.
		float strap=strap_pressure(p,kind,walk.y)*(1.-arm);
		float front=smoothstep(.009,.051,p.z);
		bool tucked=!coat && summer_skirt(kind);
		bool short_arm=!coat && short_sleeve(kind);
		float lift=sign_x>.0?state.z:state.w;
		float pull=sin(step_phase-.72)*walk.w*sign_x+.85*lift;
		float sleeve_centre=kind>=24.?-.011:kind==5. || kind==6.
			|| kind==8. || kind==17. || kind==18. || kind==20. || kind==22.?.001:.012;
		bool woman=(kind>=5. && kind<=10.) || (kind>=17. && kind<23.);
		float pattern=summer_cut(walk.x,walk.y);
		float arm_x=short_arm?(woman?.098:.105):(woman?.108:.119)+.098*(.657-p.y);
		float arm_z=short_arm?sleeve_centre:.018+.17*max(.0,.671-p.y);
		direction=vec3(p.x-sign_x*arm_x*arm,.0,p.z-mix(.012,arm_z,arm));
		float shoulder_end=1.-smoothstep(.721,.824,p.y);
		float barrel=smoothstep(.48,.593,p.y)*(1.-smoothstep(.643,.757,p.y));
		float underarm=1.-.79*smoothstep(.656,.752,p.y)*smoothstep(.068,.103,side);
		float hang=(1.-arm)*(1.-smoothstep(.541,.643,p.y));
		float width=(.002+.010*ease)*barrel*underarm;
		float cuff=smoothstep(.503,.601,p.y)*shoulder_end;
		float arm_fit=(-.002+.005*ease)*cuff;
		if (coat) {
			panel_size=mix(1.,smoothstep(.014,.049,side),front)*.82;
			width+=.003*shoulder_end+.005*ease*hang;
			arm_fit-=.005*cuff;
			// Leave space for a relaxed hand at hip level. The forearm
			// and the front zipper stay on their original trajectories.
			float hip=smoothstep(.058,.118,side)*(1.-arm)*smoothstep(.337,.439,p.y);
			hip*=1.-smoothstep(.472,.584,p.y);
			panel_size*=1.-.889*hip;
			point.x-=sign_x*hip*(kind>=24.?.0095:.0047);
			if (kind==25. || kind==27.) {
				// The longer children's cut meets the mittens lower down.
				// Under the thumb the compressed shell curves inwards.
				float contact=hip*smoothstep(-.011,.036,p.z);
				point.x-=sign_x*.015*contact;
				point.z-=.012*contact;
			}
			if (walk.y==2. && (kind==5. || kind==17. || kind==22.)) {
				// Turn the stiff stand collar down inside the scarf below
				// the jaw so its corners do not meet the cheek in a nod.
				float rise=max(.0,p.y-.818);
				point.y-=h*.596*rise;
			}
		} else {
			if (tucked) panel_size=mix(smoothstep(.582,.638,p.y),1.,arm);
			// A curved shirttail is longer at the back. A jersey hem rests
			// at the upper hip and a sweatshirt draws in below its rib.
			bool sweater=pattern==3. || pattern==2. || kind==3. || kind==12. || kind==24. || kind==26.;
			bool shirttail=pattern==1. || (!short_arm && !sweater);
			float tail=(1.-smoothstep(.043,.106,side))*(.017+.017*(1.-front));
			float lengthen=sweater?-.008+.013*ease:shirttail?.003+tail+.019*ease:.002+.022*ease;
			float hem_drop=lengthen*hang*panel_size*(1.-.77*state.y);
			point.y-=hem_drop*(1.-.27*lift);
			width+=(sweater?-.0034:shirttail?.005:.0019)*hang;
			if (sweater) {
				width+=(.006-.008*smoothstep(.625,.711,p.y))*barrel;
				arm_fit-=.0051*cuff;
			}
			if (short_arm) {
				// Extend each opening down the upper arm. Its original
				// binding and hem weights remain locked to that sleeve.
				bool rolled=kind==1. || kind==15.;
				bool high=kind==8. || kind==20.;
				float end_y=rolled?.753:high?.714:sleeve_centre<.01?.719:.729;
				float tilt=rolled?.63:kind>=24.?.54:high?.29:.174;
				float y=p.y-tilt*(side-arm_x);
				float end=1.-smoothstep(end_y+.004,end_y+.072,y);
				float fall=mix(.007,.070,ease)+(rolled?.027:.0);
				if (pattern==1.) fall=rolled?.104+.018*seed:.032+.046*seed;
				// Turn the angled opening into a soft cylinder round the
				// actual bicep. Its rolled lip follows the same slope.
				float drop=(fall+(tilt-.134)*h*(side-arm_x))*end*(1.-.22*lift);
				float smooth_end=1.-smoothstep(.006,.021,abs(y-end_y));
				point.y+=.36*arm*h*smooth_end*(end_y-y);
				point.y-=drop*arm;
				point.x+=sign_x*.166*fall*end*arm;
				arm_fit+=end*(pattern==1.?.0038:-.0017+.0046*ease);
			} else if (!distant && arm>.012 && rolled_shirt(walk.x,walk.y)) {
				// Slide the existing sleeve up its own forearm. Keep the
				// elbow fixed and gather cloth just ahead of its bend.
				float y0=woman?.52:.511;
				float t=1.-clamp((p.y-y0)/(.756-y0),-.043,1.);
				float lift_y=(cuff_height(walk.x)-y0)*t*t*arm;
				float axis=woman?(kind==7. || kind==19.?.202:.239):.192;
				point.y+=h*lift_y;
				point.z-=h*axis*lift_y;
				point.x-=sign_x*h*(woman?.102:.056)*lift_y;
				float turn=smoothstep(y0-.004,y0+.018,p.y)*(1.-smoothstep(y0+.038,y0+.079,p.y))*arm;
				float rim_tuck=(1.-smoothstep(y0-.004,y0+.015,p.y))*arm;
				arm_fit+=turn*((woman?.0095:.0055)+.0014*sin((p.y-y0)*246.))-rim_tuck*(woman?.002:.0038);
			}
		}
		panel_size*=1.-.962*strap;
		push=mix(width,arm_fit,arm);
		if (!distant) {
			float waist=smoothstep(.496,.59,p.y)*(1.-smoothstep(.641,.754,p.y));
			float shoulder=smoothstep(.653,.716,p.y)*(1.-smoothstep(.739,.817,p.y));
			float gather=waist+.56*shoulder;
			float t=(p.y+.28*p.x-.116*p.z+.011*sin(38.*p.x+seed*5.2))*109.+1.03*pull;
			float elbow=smoothstep(.529,.604,p.y)*(1.-smoothstep(.652,.744,p.y));
			float diagonal=(p.y-.31*p.z+.22*side)*156.+seed*6.+.8*pull;
			float blouse=mix(.0033,.0069,cut)*gather*(1.+.32*state.y);
			float sleeve=(.0026+.0032*seed)*(.48*shoulder+elbow*(.81+.57*lift));
			if (short_arm) sleeve*=.28+.72*smoothstep(.727,.804,p.y);
			push+=mix(blouse*(1.+.7*sin(t)),sleeve*(1.+.81*sin(diagonal)),arm);
			incline=mix(.040*1000.*blouse*cos(t),.056*1000.*sleeve*cos(diagonal),arm);
			stress=vec2(pull,mix(state.y,elbow*lift,arm)+strap);
			if (coat) {
				if (panel.x==14.) {
					// Air between the stitched rows expands the front, back
					// and sleeves. Keep the collar and wrist openings fitted.
					vec2 row=baffle(point,walk.x);
					float sleeve_end=mix(1.,smoothstep(.524,.59,p.y),arm);
					float air=.0076*sleeve_end*(1.-smoothstep(.705,.835,p.y));
					float curve=row.x*6.283185;
					push+=air*(.64-.45*cos(curve));
					incline+=air*1.92*sin(curve)/row.y;
				}
				float lower=(1.-smoothstep(.43,.58,p.y))*(1.-arm)*(1.-state.y);
				float lag=sin(step_phase-1.41)*walk.w;
				push+=lower*(.0038+.003*seed+.0026*weight);
				// Ease the rear hem of short jackets inward slightly so it
				// drapes rather than flaring stiffly away from the hips.
				float rear_hem=(1.-smoothstep(.45,.55,p.y))*(1.-smoothstep(-.05,.02,p.z))*(1.-arm)*(1.-state.y);
				bool long_coat=(kind==6. || kind==18.) && walk.y>0.;
				if (long_coat) {
					float hang_back=smoothstep(.54,.36,p.y)*(1.-smoothstep(-.04,.02,p.z))*(1.-arm)*(1.-state.y);
					point.z-=h*.014*hang_back;
				} else {
					point.z+=h*.009*rear_hem;
				}
				point.x+=panel_size*lower*.0087*lag;
				// Turn the lining inside the lower lip and gather the back
				// of the coat just above the bench when the wearer sits.
				bool youth=kind==25. || kind==27.;
				bool winter_parka=youth && walk.y==2.;
				if (winter_parka && p.y<.436 && p.z>.136 && p.x>.0 && data.a>.35) {
					// The rounded right corner shares the lining's normal
					// at the two ends of the last row of the outer panel.
					normal=normalize(vec3(p.x*3.4,.073,1.));
				}
				float lower_edge=(1.-smoothstep(.485,.548,p.y))*(1.-arm);
				float inner=1.-smoothstep(-.73,.02,normal.z);
				float facing=lower_edge*smoothstep(.058,.096,p.z)*inner;
				point.z-=.009*facing;
				point.y+=.004*facing;
				point.z-=sign(p.z)*.005*strap;
				// Turn the two sides of the short parka towards one shared
				// hem. The split charts include both lining and outer cloth.
				bool shell=walk.y==1. && (kind==8. || kind==20.);
				if (youth || shell) {
					float end_y=walk.y==2.?.407:.44;
					float lip=(1.-arm)*(1.-smoothstep(end_y+.016,end_y+.054,p.y));
					float target=end_y+.004*sin(p.x*35.+seed)-.006*smoothstep(.04,.129,p.z);
					point.y+=.76*h*lip*(target-p.y);
					if (winter_parka) {
						// Let only the outside billow. The facing turns back
						// into the coat and stops before the raised stitching.
						panel_size*=1.-.94*facing;
						point.z-=.006*facing;
					}
				}
				// The turned edge of a long coat is cut from a few large triangles
				// at uneven heights. Bring its last centimetres to one level line.
				float level=walk.y==2.?(kind==6.?.334:kind==13.?.371:kind==19.?.350:.0):
					walk.y==1. && kind==18.?.342:.0;
				if (level>.0) {
					float lip=(1.-arm)*(1.-state.y)*(1.-smoothstep(level+.017,level+.060,p.y));
					point.y+=.94*h*lip*(level+.0025*sin(p.x*23.+seed)-p.y);
				}
				// Turn the simplified facing back inside short jackets.
				// Both sides of the zip follow the same edge even where
				// a single inner triangle spans the whole lower panel.
				if (walk.y==1. && p.y<.542 && (kind==2. || kind==13. || kind>=23.)) {
					float base=kind==23.?.502:(youth?.453:(kind>=24.?.494:.487));
					float curve=base-.017*smoothstep(.062,.127,side);
					float fold=(1.-arm)*smoothstep(-.012,.059,p.z);
					float inside=1.-smoothstep(.0,.36,normal.z);
					inside=max(inside,1.-smoothstep(.075,.106,p.z));
					float loose=smoothstep(.011,.042,curve-p.y);
					float inset=kind==23.?.0:max(inside,loose)*(1.-smoothstep(.066,.123,side));
					if (youth) inset=1.-smoothstep(.084,.121,p.z);
					point.y+=fold*.968*max(.0,h*(curve+.023*inset)-point.y);
					point.z-=h*fold*.019*inset*(1.-smoothstep(curve,curve+.021,p.y));
				}
				// The coarser padded jackets retain a very low lining
				// where the close mesh already folds it under the shell.
				if (walk.y==2. && (kind==3. || kind==12. || kind==24. || kind==26.)) {
					float edge_y=kind<23.?.476:.479;
					point.y+=h*.87*max(.0,edge_y-p.y);
					float lower_front=lower_edge*smoothstep(.04,.087,p.z)*(1.-smoothstep(edge_y+.015,edge_y+.065,p.y));
					float under=lower_front*(1.-smoothstep(-.33,.16,normal.z));
					point.y+=h*.012*under;
					point.z-=h*.010*under;
					normal=normalize(mix(normal,vec3(3.21*p.x,-.093,1.),.78*lower_front));
				}
				// Face the inner side of the vent towards the body.
				float vent=(1.-arm)*(1.-smoothstep(.502,.576,p.y))*(1.-smoothstep(.034,.091,side));
				vent*=1.-smoothstep(-.061,-.028,p.z);
				float lining=vent*smoothstep(-.48,.46,normal.z);
				point.z+=lining*h*.023;
				panel_size*=1.-.94*lining;
				point.y+=lining*h*.009;
				if (vent>.01) {
					vec3 rear=normalize(vec3(p.x*3.,-.075,-1.));
					normal=normalize(mix(normal,rear,.88*vent));
				}
				float back=lower_edge*(1.-smoothstep(-.049,.039,p.z))*state.y;
				point.y+=back*clamp(.555-p.y,.0,.052)*h;
				point.z+=back*.018;
			} else {
				// Short jersey hems sit at different heights from the tucked
				// skirts. The latter must not pierce their fitted waistband.
				float panel_hem=hang*panel_size;
				point.y+=panel_hem*(.0063*sin(p.x*46.+seed*7.4)+.005*pull);
				point.z+=panel_hem*.0041*step_wave;
			}
		}
	}
	direction*=inversesqrt(max(.00017,dot(direction,direction)));
	if (coat && !distant) {
		// The turned hem allowance faces the body. The shell billows away
		// from it, so hold the lining back or it breaks through the cloth.
		float inwards=1.-smoothstep(-.42,.12,dot(normal,direction));
		float hem_band=(1.-smoothstep(.50,.56,p.y))*(1.-arm);
		float cuff_edge=(1.-smoothstep(.555,.60,p.y))*smoothstep(.5,.9,arm);
		panel_size*=1.-.95*inwards*(hem_band+cuff_edge);
		point-=direction*h*inwards*(.0045*hem_band+.0025*cuff_edge);
		// On the simplified back panel the outer edge has open notches. The
		// cloth behind them is the same coat and should not read as a tear.
		shade=mix(shade,max(shade,.93),inwards*max(cuff_edge,hem_band*(1.-smoothstep(-.01,.05,p.z))));
	}
	point+=direction*(push*panel_size);
	normal.y-=dot(normal,direction)*incline*panel_size;
	normal=normalize(normal);
	return distant?vec2(p.y,arm):stress;
}
