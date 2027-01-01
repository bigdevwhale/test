// The narrow parts of each shoe use the same opaque draw as the shell.
// The first UV coordinate runs along the perimeter in metres for a welt,
// across the instep for a closure and along the raised cord on a loafer.
void shoe_detail(inout vec3 dye, inout vec3 n, vec3 view_pos, vec2 uv, vec3 data, float style, float id) {
	float tag=round(data.b*255.);
	vec3 hide=boot_colour(id);
	float height=.0;
	float detail=1.-smoothstep(2.4,6.8,length(view_pos));
	float seed=fract(id*.6178+.21);
	if (tag<100.) {
		vec3 cord=style==2.?hide*1.14+vec3(.034,.024,.016):dye*.58+vec3(.18,.17,.15);
		dye=cord*(.89+.084*sin(257.*uv.x)*detail);
	} else if (tag==154.) {
		float row=stitched(uv.y,.31,.043,fwidth(uv.y));
		float dash=.49+.46*cos(uv.x*345.58);
		dye=hide*(.79-.38*smoothstep(.57,.84,uv.y)+.41*row*dash);
		height=.00041*row;
	} else if (tag>150.) {
		vec2 side=abs(uv-.5);
		float row=stitched(side.y,.313,.044,fwidth(uv.y));
		float turn=stitched(side.x,.356,.018,fwidth(uv.x));
		float dash=.52+.43*cos(uv.x*142.);
		float border=smoothstep(.366,.496,side.y);
		if (tag==151.) {
			// A cut-out in the leather saddle exposes the darker tongue.
			float slot=length(vec2(max(.0,side.x-.084),side.y*.34));
			float bridge=1.-smoothstep(.026,.049,slot);
			dye=hide*(.74-.21*border-.49*bridge+.66*row*dash);
			height=.00067*row-.00133*bridge-.00083*border;
		} else {
			// Overlapping tabs with a small box stitch on the opening end.
			float tab=smoothstep(.19,.27,uv.x)*(1.-smoothstep(.401,.43,side.x));
			float tip=step(.73,uv.x)*tab;
			dye=mix(dye*.66,vec3(.36,.338,.294),.17+.59*step(.5,seed));
			dye*=.93-.21*border-.36*tip+.42*(row+turn)*dash;
			height=.0012*tab-.00118*border+.00039*row;
		}
	} else {
		float t=uv.y;
		float edge=fwidth(t);
		float s=data.g;
		bool sport=style==1. || style==6.;
		bool boot=style>=5.;
		bool dress=style==2. || style==3.;
		float bottom=1.-smoothstep(.208,.319,t);
		float roll=stitched(t,.846,.045,edge);
		float ledge=stitched(t,.35,.042,edge);
		float teeth=abs(fract(uv.x*(boot?51.:84.))-.5);
		float notch=(1.-smoothstep(.052,.231,teeth))*bottom;
		float tread=stitched(t,.126,.044,edge);
		vec3 rubber=mix(vec3(.026,.022,.019),vec3(.044,.037,.031),seed);
		vec3 foam=mix(vec3(.319,.286,.216),vec3(.542,.525,.467),seed);
		if (dress || boot) {
			float dash=.5+.46*cos(uv.x*1257.);
			vec3 leather=mix(hide*.57,vec3(.115,.061,.031),.26);
			dye=mix(leather,rubber,smoothstep(.26,.39,1.-t));
			dye=mix(dye,vec3(.521,.391,.226),roll*dash*.215*detail);
			dye*=1.-.38*bottom-.25*ledge-.33*notch;
		} else {
			float gum=step(.736,seed);
			vec3 band=mix(foam,vec3(.226,.126,.058),gum);
			dye=band;
			if (sport) {
				float wedge=smoothstep(.169,.243,.64-s-.38*t);
				float insert=stitched(t+.27*s,.758,.082,edge)*wedge;
				dye=mix(dye,rubber,wedge*.74);
				dye=mix(dye,vec3(.548,.234,.073),insert*.84);
				height+=wedge*.00182-insert*.00124;
			}
			dye=mix(dye,rubber,bottom*(sport?.93:.67));
			dye*=1.-.36*roll+.13*ledge-.45*notch;
		}
		height+=.00086*roll+.00041*ledge-.00183*notch+.00054*tread;
	}
	n=raise_stitch(n,view_pos,height*detail);
}

void shoe_upper(inout vec3 dye, inout vec3 n, vec3 p, vec2 local, vec3 view_pos, float style, float id) {
	float side=abs(local.x-.5);
	float s=local.y;
	float h=p.y;
	float px=max(fwidth(s),.00089);
	float detail=1.-smoothstep(2.4,7.6,length(view_pos));
	float edge=smoothstep(.028,.044,h);
	float lift=.0;
	float seed=fract(id*.618034+.28);
	if (style==2. || style==3.) {
		// Burnished toe and a curved cap with a row of punched brogue holes.
		vec3 hide=boot_colour(id)*mix(.82,1.32,seed);
		float toe=smoothstep(.684,.962,s);
		float seam=s-.743+.238*side*side+.012*cos(local.x*16.);
		float row=stitched(seam,.0,.007,px);
		float holes=fract(local.x*17.+s*2.)-.5;
		float hole=length(vec2(holes*.026,seam-.029));
		float punch=stitched(hole,.0,.0054,px);
		float grain=texture(cloths,vec3(local*.42,15.)).r-.5;
		float wear=.87-.22*toe+.18*smoothstep(.039,.08,h)+grain*2.7;
		float crease=exp2(-576.*(s-.721)*(s-.721))*sin(s*137.+side*5.);
		hide*=wear+.036*crease;
		if (style==3.) hide*=1.-.33*row-.56*punch*detail;
		dye=mix(dye,hide,smoothstep(.011,.026,h)*.965);
		dye=mix(vec3(.027,.022,.018),dye,smoothstep(.004,.019,h));
		lift+=edge*(.00036*crease+(style==3.?-.00071*row-.00096*punch:.0));
	} else {
		float heel=1.-smoothstep(.136,.22,s+.35*(h-.059));
		float panel=smoothstep(.157,.306,side)*edge;
		float instep=spot(vec2(side,s),vec2(.0,.609),vec2(.219,.129))*edge;
		dye*=1.-.169*instep;
		if (style==1. || style==6.) {
			// Mesh under a scalloped support panel on the outer quarter.
			float arc=h-.043-.028*exp2(-70.56*(s-.465)*(s-.465))+.009*cos(16.*s);
			float rim=stitched(arc,.0,.0022,fwidth(arc))*panel;
			float overlap=panel*(1.-smoothstep(-.002,.002,arc));
			float mesh=sin(s*407.)*cos(h*1207.);
			float woven=1.-smoothstep(.003,.011,px);
			vec3 accent=mix(vec3(.104,.179,.162),vec3(.568,.275,.127),step(.655,seed));
			dye=mix(dye,dye*.49+accent*.23,overlap);
			dye*=1.+.179*woven*mesh*(panel-overlap);
			dye=mix(dye,vec3(.42,.397,.328),.51*rim);
			lift+=.00216*overlap+.00074*rim+.00018*mesh*woven;
		}
		if (style==4.) dye=mix(dye,vec3(.248,.209,.159),.33*panel*heel);
	}
	n=raise_stitch(n,view_pos,lift*detail);
}

// Work in the undeformed garment's metres. The tile is the seamless,
// uncoloured wool layer, reused at different scales and orientations.
vec2 fabric_finish(inout vec3 dye, vec3 p, float seed, float fleece, float twill) {
	vec2 woven=vec2(p.x+.62*p.z,p.y-.17*p.z);
	vec2 bias=vec2(woven.x-.73*woven.y,woven.y+.21*woven.x);
	vec2 grain=mix(woven,bias,twill);
	vec2 warp=grain*mix(vec2(1.47,5.9),vec2(2.07,2.38),fleece)+seed;
	vec3 pattern=texture(cloths,vec3(warp,15.)).rgb-.5;
	float run=(texture(cloths,vec3(woven*.772+seed,15.)).r-.5);
	float slub=pattern.r*(2.85+1.39*fleece)+run*1.1;
	dye*=1.+slub;
	// Narrow wale for jersey, a diagonal white weft in denim, softer
	// fibres in felted wool. Suppress unresolved thread frequencies.
	float repeat_rate=mix(461.,338.,twill);
	float row=(grain.x-.09*grain.y)*repeat_rate+pattern.g;
	float yarn=cos(row*6.283185)*(1.-smoothstep(.158,.46,fwidth(row)));
	dye*=1.+(.053+.049*twill)*yarn;
	return vec2(slub*.00078+yarn*.000064,slub);
}

// Edge profiles from folk_bindings.py. The outer row of a turned hem and
// the upper and lower ribs of a collar have different contact shadows.
void bound_edge(inout vec3 dye, inout vec3 n, vec3 thread, vec3 view_pos, vec2 uv, float tag, float id) {
	float kind=floor(id/16.);
	float style=mod(id+kind*3.,8.);
	float knit=tag<=1. || tag==5. || tag==14.?1.:.0;
	float repeats=tag==2. || tag==15.?139.:tag==3. || tag==5.?75.:45.;
	float s=uv.x*repeats;
	float fade=1.-smoothstep(.162,.507,fwidth(s));
	float rib=sin(s*6.283185)*fade;
	float px=fwidth(uv.y);
	float a=stitched(uv.y,.723,.034,px);
	float b=stitched(uv.y,.518,.026,px);
	float low=stitched(uv.y,.212,.038,px);
	float dash=.61+.37*fade*cos(6.283185*s);
	float seam=(a+.7*b)*dash;
	float relief=rib*.00016*knit+.00042*seam-.00029*low;
	if (tag==2. || tag==15.) {
		// Follow the shade of the parent fabric along the lower edge.
		dye*=.986+.156*seam-.11*low;
	} else if (tag==13.) {
		// The underside of denim has more undyed cotton in the weft.
		vec3 reverse=mix(dye,vec3(.373,.382,.387),.044+.104*step(4.,style));
		float selvedge=stitched(uv.x,.07,.009,fwidth(uv.x));
		dye=reverse*(.93+.045*rib+.154*seam-.235*low);
		dye=mix(dye,vec3(.341,.118,.074),selvedge*.319);
	} else {
		bool tipped=style==2. || style==6. || kind==11. || kind==17.;
		float edge=tag==3. || tag==4.?.96:.81;
		float contrast=tipped?.417:.045;
		dye=mix(dye,thread,contrast*(tag==14.?.213:1.));
		dye*=edge+.081*rib*(.25+.75*knit)-.21*low+.13*seam;
		dye=mix(dye,thread,(tipped?.53:.145)*a);
	}
	n=raise_stitch(n,view_pos,relief);
}

// Strain follows the current pose. A compressed knee folds on the back of
// the leg. The fabric straightens over the kneecap as the foot lands.
vec2 moving_folds(vec3 p, vec2 stress, bool legs, float seed) {
	float side=abs(p.x);
	float pull=stress.x;
	float bend=stress.y;
	float front=smoothstep(-.026,.041,p.z);
	if (legs) {
		float line=p.y-.266+.21*(side-.057)+.011*pull+.007*sin(45.*side+seed);
		float back=(1.-front)*bend;
		vec2 folds=crease_at(line,.0084,1.37)+crease_at(line+.021+.014*p.z,.0046,1.16);
		folds+=crease_at(line-.024-.12*side,.0062,.83);
		float pinch=p.y-.452-.17*side+.009*pull;
		vec2 pocket=crease_at(pinch,.008,.94)+crease_at(pinch+.016,.0052,.7);
		return folds*back+pocket*front*bend;
	}
	float arm=smoothstep(.081,.115,side);
	float diagonal=p.y-.691-.56*(side-.073)-.011*pull+.007*sin(51.*p.x+seed);
	float pressure=spot(vec2(side,p.y),vec2(.078,.694),vec2(.066,.095));
	vec2 folds=crease_at(diagonal,.0076,1.12)+crease_at(diagonal+.016+.16*p.z,.0051,1.04);
	folds*=pressure*(.23+.62*abs(pull)+.64*bend);
	float elbow=p.y-.634+.23*(side-.119)+.009*pull-.36*p.z;
	vec2 gather=crease_at(elbow,.0061,1.43)+crease_at(elbow-.017,.0048,.97);
	folds+=gather*arm*(.19+.44*abs(pull)+.76*bend);
	float waist=p.y-.584+.18*p.x-.009*pull+.01*sin(32.*p.x+seed);
	folds+=crease_at(waist,.0073,.95)*(1.-arm)*(.26+.49*abs(pull)+.94*bend);
	return folds;
}

// A sweater's raised cables cross in alternating directions. Filter out the
// smaller ribs first, then the main braid as it recedes into the crowd.
void cable_knit(inout vec3 dye, inout float height, vec3 p, float mask) {
	vec2 tile=vec2((p.x+.41*p.z)*18.5,p.y*11.);
	vec2 pixel=fwidth(tile);
	float x=fract(tile.x)-.5;
	float turn=sin(tile.y*6.283185);
	float arc=.123*turn;
	float width=clamp(pixel.x,.002,.095);
	float braid=stitched(x,arc,.073,width)+stitched(x,-arc,.072,width);
	float line=stitched(abs(x),.314,.034,width);
	float web=1.-smoothstep(.236,.476,abs(x));
	float rib=cos(37.699111*tile.x)*(1.-smoothstep(.018,.083,pixel.x));
	float detail=mask*(1.-smoothstep(.057,.279,pixel.x));
	dye*=1.+detail*(.125*braid-.064*web-.109*line+.038*rib);
	height+=detail*(.0011*braid-.00047*line+.00019*rib);
}

// Average a striped jersey over its projected pixel width. The same
// coverage is used on the two sides of the detail transition.
float stripe_coverage(float y, float style) {
	float spacing=style==1.?.059:.086;
	float half_band=style==1.?.0047:.014;
	float width=fwidth(y);
	float line=abs(fract(y/spacing)-.5)*spacing;
	float broad=stitched(line,.0,half_band,width);
	float narrow=stitched(line,.022,.00124,width);
	float mean=(1.28*half_band+.00233)/spacing;
	return mix(.64*broad+.47*narrow,mean,smoothstep(.22,.74,width/spacing));
}

void distant_cloth(inout vec3 dye, vec3 thread, vec4 p, vec2 fit, bool coat) {
	float id=round(p.w);
	float person=floor(id/16.);
	float style=mod(id+person*3.,8.);
	bool runner=person==11. || person==17.;
	float side=abs(p.x);
	float y=fit.x;
	if (coat) {
		if (style==1. || style==4. || style==7. || runner) {
			float curve=(y-.748)*1.71-.284*side+.114*p.z;
			float upper=smoothstep(-.012,.012,curve)*smoothstep(.021,.046,side);
			dye=mix(dye,dye*.427+thread*.189,upper*.86);
		}
	} else if (runner || style==6.) {
		float line=.763+.139*side-.39*p.x+.026*p.z;
		float lower=1.-smoothstep(-.009,.009,y-line);
		dye=mix(dye,dye*.71+thread*.24,lower*(1.-fit.y));
	} else if (style==2.) {
		float line=y-.779-.097*side+.59*side*side;
		dye=mix(dye,thread,.23*smoothstep(-.009,.009,line)*(1.-fit.y));
	} else if (style==1. || style==5.) {
		float band=stripe_coverage(p.y+.084*p.z,style);
		dye=mix(dye,thread,band*(1.-smoothstep(.762,.815,y)));
	}
}

// A small lakeside embroidery on selected jersey pockets and windbreakers.
// The pale sun, two ridges and reflected sky use the garment's second dye.
void lake_patch(inout vec3 dye, inout float height, vec2 p, vec3 thread, float mask) {
	float px=max(fwidth(p.y),.016);
	float r=length(p);
	float disc=1.-smoothstep(.95-px,1.+px,r);
	float ring=stitched(r,.82,.039,px);
	float sun=1.-smoothstep(.125-px,.142+px,length(p-vec2(.31,.344)));
	float ridge=max(.35-.95*abs(p.x+.252),.18-.95*abs(p.x-.163))-.091;
	float hills=smoothstep(-.24-px,-.21+px,p.y)*(1.-smoothstep(ridge-px,ridge+px,p.y));
	float lake=stitched(p.y,-.35,.034,px)+stitched(p.y,-.52,.026,px);
	float crest=.69*ring+(.83*sun+.71*hills+lake)*(1.-smoothstep(.62,.759,r));
	mask*=disc*(1.-smoothstep(.21,.57,px));
	vec3 base=dye*.46+vec3(.006,.009,.014);
	vec3 sky=mix(thread,vec3(.675,.56,.392),.41);
	dye=mix(dye,mix(base,sky,clamp(crest,.0,1.)),mask);
	height+=mask*(.00068+ring*.0004);
}

void skirt_finish(inout vec3 dye, inout float height, vec3 p, float y, float cut, float near, vec3 thread) {
	float turn=atan(p.x,p.z-.018);
	float gather=smoothstep(.0,.092,.567-y);
	float angle=turn*14.+.73*sin(11.*y+.41*cut);
	float fold=(sin(angle)+.35*sin(2.*angle+.76))*gather;
	float waist=1.-smoothstep(.018,.021,abs(y-.565));
	float row=stitched(y,.546,.00145,fwidth(y));
	float row2=stitched(y,.551,.00079,fwidth(y));
	float seam=stitched(abs(turn),.617,.012,fwidth(turn));
	height+=.00193*waist+.0019*fold-.00123*row-.00077*seam;
	dye*=1.+.119*fold-.22*waist-.37*row+.24*row2-.16*seam;
	if (cut==2. || cut==4. || cut==7.) {
		// Plaid on a flared panel. Use a whole number of repeats around
		// the figure, so the checks meet at the back seam.
		vec2 repeat=vec2(turn*2.22817,p.y*15.8+.045*fold);
		vec2 width=fwidth(repeat);
		vec2 band=abs(fract(repeat)-.5);
		float warp=stitched(band.x,.0,.144,width.x);
		float weft=stitched(band.y,.0,.14,width.y);
		float small=stitched(band.x,.213,.017,width.x)+stitched(band.y,.213,.019,width.y);
		dye*=1.-.24*(warp+weft)*gather;
		dye=mix(dye,thread,(.12*small+.045*warp*weft)*gather*near);
	} else if (cut==1. || cut==5.) {
		float binding=stitched(y,.338,.008,fwidth(y));
		float stripe=stitched(y,.351,.0019,fwidth(y));
		dye=mix(dye,thread,(.18*binding+.41*stripe)*near);
	}
}

void denim_finish(inout vec3 dye, inout float height, vec3 p, float y, float cut, float near) {
	// Whiskers radiate from the hip. The rear knee gathers on the
	// other side of the leg, away from the faded patch on the kneecap.
	float side=abs(p.x);
	float front=smoothstep(.002,.059,p.z);
	float hip=spot(vec2(side,y),vec2(.082,.47),vec2(.065,.057));
	float pinch=y-.482+.257*side+.009*sin(25.*side+cut);
	vec2 pull=crease_at(pinch,.0066,.93)+crease_at(pinch+.022-.056*side,.0048,.77);
	vec2 waist=pull*front*hip;
	float crease=y-.28+.19*side+.012*sin(47.*p.x+cut);
	vec2 knee=crease_at(crease,.0069,1.23)+crease_at(crease-.029,.009,1.09);
	knee+=(crease_at(crease+.018+.137*side,.0058,.93));
	vec2 folds=waist+knee*(1.-front);
	height+=.0016*folds.x;
	dye*=1.+near*(folds.y-.056*(1.-front));
	// Tuck a warm topstitch beside the leg's outer seam, with a second
	// parallel return. Two colours of thread distinguish chino and denim.
	float line=p.z-.011+.009*sin(18.*y+.08*cut);
	float visible=smoothstep(.072,.116,side)*(1.-smoothstep(.46,.521,y));
	// Where the cloth turns to face forward, the line runs along the surface
	// and the thread would spread into a patch below the knee.
	vec3 facet=cross(dFdx(p),dFdy(p));
	visible*=smoothstep(.42,.74,abs(facet.x)*inversesqrt(max(1.e-20,dot(facet,facet))));
	float px=fwidth(line);
	float gutter=stitched(line,.0,.0027,px)*visible;
	float rows=(stitched(line,.0062,.00097,px)+stitched(line,.011,.00089,px))*visible;
	vec3 yarn=(cut==.0 || cut==3. || cut==5.)?vec3(.42,.217,.092):vec3(.179,.171,.149);
	dye*=1.-.28*gutter*near;
	dye=mix(dye,yarn,rows*.25*near);
	height-=.00131*gutter;
}

void summer_shoe(inout vec3 dye, inout vec3 n, vec3 p, vec2 local, vec3 view_pos, float style, float dist) {
	// Contrasting toe guard, heel counter, suede side and rubber foxing.
	// local.x crosses the shoe and local.y runs from heel to toe.
	float side=abs(local.x-.5);
	float s=local.y;
	float px=clamp(fwidth(s),.0008,.12);
	float detail=1.-smoothstep(3.,8.,dist);
	float toe=s-.77+.39*side*side+.026*cos(8.*side);
	float heel=s-.284+.77*(p.y-.055)-.04*cos(10.*side);
	float flank=smoothstep(.154,.419,side);
	float sock=smoothstep(.029,.048,p.y);
	float quarter=s-.56+.42*(.31-side)-.87*(p.y-.058);
	float tap=max(1.-smoothstep(-.01,.01,heel),smoothstep(-.017,.008,toe));
	float seam=stitched(toe,.0,.008,px)+stitched(heel,.0,.008,px)+stitched(quarter,.0,.008,px)*flank;
	float thread=stitched(toe,.017,.004,px)+stitched(heel,-.017,.004,px);
	float top=smoothstep(.05,.074,p.y);
	float tongue=top*(1.-smoothstep(.149,.242,side))*smoothstep(.439,.52,s)*(1.-smoothstep(.694,.748,s));
	float dust=1.-smoothstep(.02,.057,p.y);
	vec3 sole=mix(vec3(.168,.163,.148),vec3(.463,.439,.363),step(.51,style));
	vec3 suede=mix(dye*.57+vec3(.009,.007,.004),vec3(.224,.206,.177),.36*step(.74,style));
	dye=mix(dye,suede,tap*sock*.87);
	dye*=1.-.41*tongue-.4*seam*sock;
	dye=mix(dye,sole,thread*.49*sock);
	dye*=1.-.13*dust;
	float panel=smoothstep(.0,.018,quarter)*(1.-smoothstep(-.03,.0,toe))*flank*sock;
	dye=mix(dye,sole,panel*.216*step(.31,style));
	float edge=p.y-.027-.013*pow(max(.0,(s-.752)*4.),2.);
	float w=max(fwidth(edge),.00037);
	float rib=stitched(edge,-.004,.0009,w);
	float contact=stitched(edge,.0,.0016,w);
	float outsole=1.-smoothstep(-.012,-.008,edge);
	float band=1.-smoothstep(-.002,.002,edge);
	dye=mix(dye,sole*(.84+.23*rib-.48*outsole),band*.842);
	dye*=1.-.57*contact;
	float grain=texture(cloths,vec3((local.xy+vec2(.4,.1)*p.y)*.37,15.)).r-.5;
	dye*=1.+grain*3.1*sock-.19*detail*thread;
	float relief=(.00173*tap+.00071*panel-.00093*seam+grain*.00136)*sock-.00119*contact+.00082*rib;
	n=raise_stitch(n,view_pos,relief*detail);
}
