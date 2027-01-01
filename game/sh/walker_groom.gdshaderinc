// The original cards, new locks and medium-distance cut all follow the
// same comb and part, measured from the eyes in the neutral head pose.
void comb_hair(inout vec3 p,inout vec3 n,vec3 q,int k,float season,float cut,
		bool fringe,vec2 atlas,bool loose,float id,bool tail_lock) {
	bool hat=season>1. || k==4 || k==14 || k==26 ||
		(season>.5 && (k==9 || k==10 || k==21 || k==24 || k==25 || k==27));
	float x=abs(q.x);
	float side=sign(q.x);
	bool tied=false;
	if(cut==13.) {
		// In the ponytail atlas three strips contain the free sections.
		// Resolve them before deforming the nape, which overlaps in depth.
		float strip=abs(atlas.x-.5);
		tied=tail_lock || (!loose && atlas.y>.507 && (strip<.05 || strip>.296));
		if(!tied && hat) {
			// A winter hood pushes the bottom row of the old skull cap
			// out past the neck. Guide those roots back behind the band.
			float lower=smoothstep(.011,.072,-q.y)*smoothstep(.085,.15,-q.z);
			p.x-=.42*q.x*lower;
			p.z+=lower*max(.0,-q.z-.144);
			p.y+=lower*max(.0,-q.y-.042)*.87;
		} else if(tied && season>.5 && (k!=25 || season>1.)) {
			// Follow the padded hood with a single broad arc. Retain the
			// depth variation of the individual sheets around its centre.
			float lower=smoothstep(-.044,.06,-q.y);
			float bow=sin(clamp((.057-q.y)*6.72,.0,2.38));
			float room=season>1.?(k==25?.087:.065):.099;
			float depth=-.19-room*bow;
			p.z+=lower*(depth-q.z+.39*(q.z+.212+.017*bow));
		}
		if(hat && tied) {
			// Start inside the band, curving out below its bottom edge.
			float band=1.-smoothstep(.021,.071,-q.y);
			p.z+=band*max(.0,-q.z-.174);
			p.y-=band*.008;
		}
	}
	if(cut==13. && !hat && !tied) {
		// The longer variants stretched the scalp down the back of the
		// neck along with the tail. Separate the two at the nape.
		float nape=smoothstep(.117,.14,-q.z)*(1.-smoothstep(.166,.184,-q.z));
		float tuck=max(.0,-q.y-.035)*nape;
		p.y+=.74*tuck;
		p.z+=min(.028,tuck*.71);
	}
	if(hat) {
		// Draw the upper fringe under the ribbed band. Leave a little
		// volume below the edge, including the sideburn behind the ear.
		float tucked=smoothstep(.011,.049,q.y)*smoothstep(.064,.101,x+max(.0,q.z));
		p.x-=.0047*side*tucked;
		p.z-=.0041*tucked*smoothstep(-.072,.0,q.z);
		if(cut>=10. && cut<=12.) {
			float brim=smoothstep(-.02,.022,q.z)*smoothstep(.0,.023,q.y);
			p.z-=.01*brim;
			p.y+=.013*brim;
			float neck=smoothstep(.029,.086,-q.y)*(1.-smoothstep(.093,.14,-q.y));
			float back=smoothstep(.072,.18,-q.z);
			if(cut!=12.) p.z+=neck*back*.012;
			// Turn the ends of the shorter bob under the wool scarf.
			if(k==19) {
				float tucked_ends=back*smoothstep(.051,.119,-q.y);
				p.z+=.039*tucked_ends;
				p.y+=.013*tucked_ends;
			}
			p.x-=side*.0043*neck*smoothstep(.05,.109,x);
		}
		return;
	}
	vec3 base=p;
	// A part and the amount of wave belong to the wearer, just as
	// eye spacing does. Move the scalp, locks and flyaways with one
	// continuous field. The winter band, ears and neck are anchors.
	vec3 style=2.*fract((id+1.)*vec3(.31713,.18972,.58379)+vec3(.45,.17,.93))-1.;
	if(!tied && q.z>-.153) {
		float long_cut=cut>=10. && cut<=12.?1.:.0;
		float crop=cut==7. || cut==8.?1.:.0;
		portrait_shape(p,n,q-vec3(.002,.106,-.027),vec3(.123,.078,.126),
			vec3((.012-.002*long_cut)*style.x,.0063*style.y+.0039*long_cut,.00437*style.z+.0029*long_cut));
		float fringe_y=smoothstep(.018,.048,q.y)*(1.-smoothstep(.068,.105,q.y));
		float front=fringe_y*smoothstep(-.032,.016,q.z);
		p.x+=front*style.x*(.0047+.0041*crop);
		p.y+=front*(.0038+.0022*crop)*style.z*sin(35.*q.x+style.x);
		if(long_cut>.5) {
			float side_lock=smoothstep(.038,.074,x)*(1.-smoothstep(.072,.11,q.y));
			side_lock*=smoothstep(-.15,-.102,q.z);
			float drop=smoothstep(.004,.119,-q.y);
			float curl=sin(39.*q.y+17.*q.z+style.x*5.+side);
			float swing=sin(43.*q.y-29.*q.z+style.z*2.+side);
			float envelope=side_lock*(.49+.51*drop);
			p.x+=side*envelope*((.0047+.0031*style.z)*curl+.0025*style.x);
			p.z+=envelope*(.0037+.0027*style.z)*swing;
			p.y+=drop*side_lock*(.011*style.y+.0063*style.x*side);
		}
	}
	if(cut==7.) {
		// Follow the taper of the skull just in front of the ear.
		float taper=smoothstep(.056,.081,x)*(1.-smoothstep(-.006,.021,q.y));
		taper*=1.-smoothstep(.014,.036,abs(q.z+.056));
		p.x-=side*taper*(k==12?.0097:.0051);
		// Vary both the angle of the roll and the height on either side
		// of it. The part stays clear of the temples and of the scalp.
		vec3 crest=vec3(-.014,.117,-.004);
		vec3 offset=vec3(-.015,.007,.008);
		if(k==3) {
			crest.x=.019;
			offset=vec3(.014,.014,.006);
		} else if(k==11) {
			crest.z=-.028;
			offset=vec3(.006,.003,-.002);
		} else if(k==12) {
			crest.x=-.028;
			offset=vec3(-.008,-.020,-.006);
		} else if(k==16) {
			crest.x=.011;
			crest.z=-.025;
			offset=vec3(.022,-.021,.009);
		} else if(k==24) {
			crest.x=.017;
			offset=vec3(-.009,-.009,.013);
		}
		portrait_shape(p,n,q-crest,vec3(.097,.082,.128),offset);
		if(k==12 || k==3) {
			// Round the leading corner of the quiff. Carry the thin outer
			// sheets as well as the old, heavier silhouette underneath.
			float crown=smoothstep(.057,.093,q.y)*smoothstep(-.032,.021,q.z);
			p.z-=crown*(k==12?.012:.006);
			p.y+=crown*(.003*sin(q.x*51.+.3)-.006);
			if(k==12) {
				float roots=smoothstep(.044,.075,q.y)*(1.-smoothstep(.082,.107,q.y));
				roots*=smoothstep(-.03,.01,q.z);
				p.z+=roots*(fringe?.0036:-.0057);
				p.y+=roots*(fringe?.0067:-.0033);
				if(fringe) {
					// The frontal tips must not drop below the rolled side
					// where their guides cross the plane of the forehead.
					float turn=smoothstep(-.046,.001,q.z)*smoothstep(.012,.036,q.y);
					p.y+=turn*.003;
				}
			}
		}
		if(!fringe && (k==16 || k==24)) {
			// Turn the old stiff quiff down into the brushed-forward cut.
			float edge=smoothstep(.043,.079,q.y)*(1.-smoothstep(.086,.145,q.y));
			float front=edge*smoothstep(-.047,.005,q.z);
			p.y-=front*(k==16?.017:.014);
			p.z+=front*(k==16?.006:.003);
		}
		// Lower the tall, straight shelf. Give the profile a swept crest
		// rather than a straight rise from both temples at once.
		float rise=smoothstep(.071,.136,q.y)*smoothstep(-.171,-.053,q.z);
		float side_part=k==3 || k==16?-1.:1.;
		float arch=smoothstep(-.053,.043,q.x*side_part);
		float height=k==0?.021:k==3?.011:k==11?.009:k==12?.008:k==16?.017:.013;
		p.y-=rise*height*(.68+.54*arch);
		p.x+=rise*side_part*(.017-.007*arch);
		p.z+=rise*(.008*arch-.007);
		float part=offset.x>.0?-.036:.038;
		portrait_shape(p,n,q-vec3(part,.122,-.048),vec3(.022,.061,.099),
			vec3(.0,k==11?-.002:-.006,.0));
	} else if(cut==8.) {
		vec3 tip=k==1?vec3(.017,-.013,.003):k==15?vec3(-.024,.016,-.009):vec3(.014,.006,-.011);
		portrait_shape(p,n,q-vec3(-.005,.064,.021),vec3(.098,.062,.083),tip);
	} else if(cut==9.) {
		// Blend the two wing-shaped recesses into the brushed crest,
		// covering the seam between the side and crown atlas islands.
		float front=smoothstep(-.082,-.022,q.z);
		float root=smoothstep(.018,.049,q.y)*(1.-smoothstep(.078,.106,q.y));
		float temple=smoothstep(.014,.047,x);
		p.y-=front*root*(.0028+.0091*temple);
		p.z+=front*root*.0021;
	} else if(cut==10. || cut==11.) {
		// Graduated nape, inward ends and an asymmetric front on long
		// bobs. Short bobs are gathered more closely behind the jaw.
		float fall=smoothstep(.015,.102,-q.y);
		float nape=smoothstep(.04,.19,-q.z);
		float cheek=smoothstep(.041,.089,x)*(1.-nape);
		float lock=sin(62.*q.z+27.*q.x+float(k));
		float bank=sin(q.y*45.+1.2*lock+1.7*side);
		float shape=k==19?.005:k==7?.003:k==10?.001:k==21?.006:.003;
		float hang=1.-smoothstep(.003,.084,q.y);
		float ear=1.-smoothstep(.014,.074,length(q.yz+vec2(.024,.084)));
		cheek*=1.-ear;
		p.x+=.0028*side*ear;
		p.x+=side*cheek*(shape*bank*hang-.0059*fall);
		if(cut==11. && side>.0) {
			// Cover the small notch where the cheekbone meets the bob.
			float temple=1.-smoothstep(.008,.045,length(q.yz+vec2(.019,.011)));
			p.x+=.0037*temple;
			p.z+=.0043*temple;
		}
		p.y+=fall*(.005*lock+.003*bank+.004*nape);
		p.z+=fall*(.004*bank+.005*nape);
		if(k==8 || k==20 || k==9) {
			portrait_shape(p,n,q-vec3(-.021,.077,.028),vec3(.117,.067,.071),
				vec3(.0,k==20?.014:k==9?-.0034:-.008,k==9?-.006:-.011));
			p.x-=.006*side*hang*cheek;
			p.y+=fall*(k==20?.009:-.013);
			p.z+=nape*fall*fall*.012;
			p.y+=nape*fall*(k==8?.007:.011);
			if(k==20) p.x-=side*.0047*hang*smoothstep(.054,.092,x)*(1.-ear);
		} else if(k==10 || k==21) {
			p.y+=fall*(k==10?.022:.014)*(.67+.33*nape);
			p.x-=.005*side*hang*cheek;
		} else if(k==7) {
			p.y+=fall*cheek*(.004+.011*side);
		} else if(k==19) {
			p.z+=.009*hang*cheek;
			p.y+=.013*fall*nape;
		} else if(k==27) {
			// Turn the stiff base of the cut into the softer strands. The
			// cheek locks roll in gradually below the outer corner of the eye.
			float front=smoothstep(-.088,-.018,q.z)*hang*smoothstep(.04,.068,x);
			float ends=smoothstep(.061,.144,-q.y);
			float curl=sin(.7+27.*q.y+side);
			if(loose) {
				p.x-=side*front*(.0028+.002*curl-.002*side);
				p.z+=front*(.0047+.0015*curl);
				if(side<.0) {
					float cheek_lock=front*smoothstep(-.02,.049,-q.y);
					p.x+=.006*cheek_lock;
					p.z+=.005*cheek_lock;
				}
				p.y+=.007*ends*front;
			} else {
				p.x+=front*side*(.0028+.0025*curl);
				p.z-=front*.0048*ends;
				p.y+=front*ends*(.019-.004*side);
			}
		}
	} else if(cut==12.) {
		// Sweep each curtain back along its own temple. Keep the centre
		// part shallow and soften the former hard bend above the brow.
		float brow=smoothstep(.019,.066,q.y)*(1.-smoothstep(.072,.129,q.y));
		brow*=smoothstep(-.091,.002,q.z);
		float part=k==6?.008:-.016;
		float divide=clamp((q.x-part)*42.,-1.,1.);
		p.x+=.0062*brow*divide;
		p.z-=brow*.0043;
		p.y-=brow*(.0072+.0054*divide*divide);
		// Side sections are cut a little shorter. Their ends turn back
		// towards the waist and separate softly instead of forming a shelf.
		float lengthwise=k==6?.602:.522;
		float hair_end=smoothstep(lengthwise*.58,lengthwise,-q.y);
		float edge=smoothstep(.018,.138,x);
		float step1=sin(q.x*59.7+q.z*17.+float(k));
		float step2=sin(q.x*139.1-q.z*47.);
		p.y+=hair_end*(.049*edge-.005+.0067*step1+.0046*step2);
		p.x+=hair_end*(.0047*step2-.171*q.x*hair_end);
		p.z+=hair_end*(.0057*step1+.38*max(.0,-q.z-.217));
	} else if(cut==13.) {
		// A tied section gathers higher for the runner, lower at the nape
		// for a relaxed tail. The anchor must travel with the gathered hair.
		float knot=smoothstep(.156,.216,-q.z)*(1.-smoothstep(.031,.085,x));
		p.y+=knot*(k==17?.013:k==22?-.014:.0);
		p.x+=knot*.007*sin(23.*q.y+float(k));
		float lengthwise=smoothstep(.03,.24,.051-q.y);
		float trail=-.212-.031*sin(2.83*lengthwise);
		if(season<.5) p.z+=.45*(trail-q.z)*knot*lengthwise;
		if(tied) {
			float length_at=k==22?.276:k==5?.232:.184;
			float tips=smoothstep(.58*length_at,length_at,-q.y);
			float curl=sin(126.*q.x-88.*q.z);
			p.x+=tips*(.225*q.x+.0036*curl);
			p.y+=tips*(.0049*curl+.0036*cos(92.*q.x+96.*q.z));
		}
		if(k==5 || k==22 || k==25) {
			float roots=smoothstep(-.044,.0,q.z)*smoothstep(.041,.085,q.y);
			p.y-=roots*.0047;
			p.z+=roots*.0049;
			float crown=smoothstep(.073,.121,q.y)*smoothstep(-.082,.0,q.z);
			p.y+=crown*(k==22?-.009:.005);
			p.z+=crown*(k==22?-.002:.004);
		}
	}
	// The close cuts sit only a few millimetres off the upper skull.
	// Keep tangential movements, but stop the comb entering the scalp
	// at the opposite side of the part.
	if(cut<=9. && q.y>.018) {
		// Lower only the elevated tips of a quiff. Roots above the temples
		// sit almost flush to the skull, including at the short side of
		// the part, so keep their original radial depth as a lower bound.
		vec3 radial=normalize((q-vec3(.0,.017,-.095))*vec3(1.74,1.22,1.));
		float clearance=dot(p-base,radial);
		float crown=smoothstep(.018,.051,q.y);
		float tip_room=(cut==7.?.5:.23)*max(.0,q.y-.116);
		float stand=k==12?.0049:k==16?.0031:.0017;
		if(cut==9.) stand=k==13?.0068:.0047;
		if(cut==8.) stand=.0023;
		p+=crown*radial*max(.0,stand-tip_room-clearance);
	} else if(cut>=10. && !tied && q.y>.032) {
		vec3 radial=normalize((q-vec3(.0,.017,-.095))*vec3(1.74,1.22,1.));
		float clearance=dot(p-base,radial);
		float crown=smoothstep(.032,.071,q.y);
		float stand=k==9?.0031:.0006;
		p+=crown*radial*max(.0,stand-clearance);
	}
}

#ifdef FOLK_HAIR
bool tail_strip(vec2 atlas,bool loose,bool tail_lock) {
	float strip=abs(atlas.x-.5);
	return tail_lock || (!loose && atlas.y>.507 && (strip<.05 || strip>.296));
}

// From the front a tail hanging down the back is hidden by the head, and
// the wearer reads as close-cropped. In summer it comes forward over one
// shoulder: round the neck, across the collarbone and onto the chest. The
// lower part belongs to the torso, so a turning head leaves it in place.
bool front_tail(int k,float season) {
	return season<.5 && (k==5 || k==17 || k==22);
}
vec3 tail_point(float s,float side,float room) {
	const vec3 path[7]=vec3[7](vec3(.0,.05,-.208),vec3(.0,.0,-.208),vec3(.046,-.090,-.180),
		vec3(.078,-.148,-.092),vec3(.080,-.196,-.012),vec3(.073,-.310,.024),vec3(.066,-.420,.034));
	float f=clamp(s,.0,1.)*4.;
	int i=min(3,int(f));
	f-=float(i);
	vec3 a=path[i],b=path[i+1],c=path[i+2],d=path[i+3];
	vec3 at=.5*(2.*b+(c-a)*f+(2.*a-5.*b+4.*c-d)*f*f+(3.*b-a-3.*c+d)*f*f*f);
	at.z+=room*smoothstep(.55,.85,s);
	at.y+=.6*room*smoothstep(.2,.45,s);
	at.x*=side;
	return at;
}
void drape_tail(inout vec3 p,inout vec3 n,inout vec3 comb,inout vec4 joints,inout vec4 weights,
		inout float head,vec3 anchor,vec3 q,int k,float phase,float pace,float t) {
	float length_at=k==22?.226:k==17?.163:.200;
	float s=clamp(-q.y/length_at,.0,1.);
	float take=smoothstep(-.012,.030,-q.y);
	if(take<=.0) return;
	float side=k==5?-1.:1.;
	float room=k==22?.012:.007;
	vec3 at=tail_point(s,side,room);
	vec3 along=normalize(tail_point(min(1.,s+.04),side,room)-tail_point(max(.0,s-.04),side,room));
	// Smallest rotation from hanging straight down onto the path.
	vec3 axis=vec3(-along.z,.0,along.x);
	float c=-along.y;
	vec3 off=vec3(q.x,.0,q.z+.208);
	// A few cards beside the ears share the atlas strip of the tail. Fold
	// them into it instead of leaving loose scraps over the shoulder.
	off*=min(1.,.040/max(.001,length(off)));
	vec3 offset=off*c+cross(axis,off)+axis*dot(axis,off)/max(.15,1.+c);
	vec3 norm=n*c+cross(axis,n)+axis*dot(axis,n)/max(.15,1.+c);
	vec3 flow=comb*c+cross(axis,comb)+axis*dot(axis,comb)/max(.15,1.+c);
	// The loose end follows the step a little.
	float loose_end=s*s;
	at.x+=loose_end*(.0055*pace*sin(6.2831853*phase-.7)+.0012*sin(1.7*t));
	at.z+=loose_end*.0035*pace*(1.+cos(12.5663706*phase));
	p=mix(p,anchor+at+offset,take);
	n=normalize(mix(n,norm,take));
	comb=normalize(mix(comb,flow,take));
	float fall=smoothstep(.10,.62,s);
	head*=1.-fall;
	joints=vec4(2.,4.,.0,.0);
	weights=vec4(1.-head,head,.0,.0);
}

// The long cuts used a fixed 40% head weight all the way to the waist.
// As the head tilts, a loose end should slide across the back of the coat.
// Match the torso joints at each height and retain a little follow-through.
void hair_over_coat(inout vec3 p,inout vec3 n,inout vec4 joints,inout vec4 weights,inout float head,
		vec3 q,int k,float season) {
	float drop=-q.y;
	float back=smoothstep(.087,.184,-q.z);
	float fall=back*smoothstep(.024,.158,drop);
	if(fall<=.0) return;
	// Keep the sheen continuous across the separate strips over the collar.
	float layer=back*smoothstep(.011,.059,drop)*(1.-smoothstep(.203,.322,drop));
	vec3 curve=vec3(6.*q.x,.198*cos(17.*drop),-1.);
	n=normalize(mix(n,normalize(curve),.911*layer*smoothstep(.24,.68,-n.z)));
	float waist=smoothstep(.353,.532,drop)*back;
	float hip=.43*smoothstep(.47,.649,drop);
	head*=1.-.956*fall;
	float spine=(1.-head)*waist;
	joints=vec4(2.,4.,1.,.0);
	weights=vec4(1.-head-spine,head,spine*(1.-hip),spine*hip);
	// Follow the padded outline at the nape, then ease onto the coat.
	// The longer style reaches the upper curve of the hips.
	if(season>.5) {
		float collar=smoothstep(.004,.139,drop)*(1.-smoothstep(.146,.292,drop));
		float tips=smoothstep(.397,.581,drop);
		p.z-=back*collar*(k==6?.027:.01);
		if(k==6) p.z-=.006*fall+.009*tips;
	}
}

// The swaying lengths pick up the stride at the roots and pass that wave
// along the comb. Keep the two shoulder blades slightly out of phase and
// let individual exposed ends trail their heavier neighbours. All lengths
// are measured from the eyes, before the head and torso rotations.
void swing_hair(inout vec3 p,inout vec3 n,inout vec3 comb,vec3 anchor,vec3 q,
		float cut,float season,float phase,float pace,float jog,float turn,float t,float drift) {
	float drop=-q.y;
	float tempo=6.2831853*phase;
	float run=pace*min(1.,jog);
	float coat=season>1.?.47:season>.5?.79:1.;
	float rear=smoothstep(.094,.189,-q.z);
	float right=smoothstep(-.044,.044,q.x)-.5;
	float end=smoothstep(.005,.145,drop);
	if(cut==13.) {
		// Pendulum about the tie. Displace a small angle at first, then
		// allow the ends to describe an arc without changing their length.
		float lengthwise=smoothstep(-.026,.251,drop);
		float soft=lengthwise*rear*(1.-smoothstep(.049,.084,abs(q.x)));
		if(soft>.0) {
			float beat=tempo-1.42*lengthwise+.137*drift+.25*right;
			float back=-.044*pace-.193*run+.018*sin(2.07*t-.97*soft);
			back+=(.071*pace+.129*run)*cos(2.*beat+.39);
			float swing=sin(beat+.43)*(.139*pace+.171*run)+.024*sin(t*2.39-soft);
			swing+=.053*turn+.017*drift*sin(beat-.83)*pace;
			vec3 knot=anchor+vec3(.0,.034,-.205);
			vec3 v=p-knot;
			float a=soft*back*(.63+.37*coat);
			mat2 tilt=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
			a=soft*swing;
			mat2 twist=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
			v.yz=tilt*v.yz;
			v.xy=twist*v.xy;
			n.yz=tilt*n.yz;
			n.xy=twist*n.xy;
			comb.yz=tilt*comb.yz;
			comb.xy=twist*comb.xy;
			p=knot+v;
		}
	} else if(cut>=10. && cut<=12. && end>.0) {
		// Short hair moves mostly at the jaw. The long back section
		// follows the shoulders and slides over the collar and coat.
		float long_fall=cut==12.?rear*smoothstep(.037,.493,drop):.0;
		float pin=1.-.49*rear*smoothstep(.047,.132,drop)*(1.-long_fall);
		float bend=end*pin*coat;
		float lag=1.13*end+1.97*long_fall+.51*right+.132*drift;
		float beat=tempo-lag+.171*sin(32.*q.x-11.*drop);
		float tip=sin(t*2.17-lag+.41*right);
		float lift=sin(2.*beat-.27);
		float norm=.0067+.0184*long_fall+.0018*drift;
		float swing=(pace+.8*run)*sin(beat-.16)*norm+.287*norm*tip;
		float bounce=(.0032*pace+.0072*run)*lift+.0011*sin(t*3.1-lag);
		float trail=(.0036*pace+.0164*run+.0024*tip)*(.81+.67*long_fall);
		p.x+=bend*(swing-.0077*turn*(1.-long_fall));
		p.y+=bend*(bounce+.31*abs(swing)*long_fall);
		p.z+=bend*(.83*bounce-trail-.33*abs(swing));
		// Shade the curve rather than the neutral, straight strips.
		comb.x-=bend*.17*(pace+.7*run)*cos(beat);
		n.y+=bend*.106*(pace+.7*run)*cos(2.*beat-.27);
		n=normalize(n);
	}
}

// Interpolate the main direction of the comb with the skinned normals.
// Differentiating the original low-poly cards would leave a band across
// every row of triangles where they turn over the crown.
varying vec3 hair_direction;
vec3 comb_axis(vec3 q,float cut,float id) {
	float top=smoothstep(.03,.11,q.y);
	if(cut==13. || cut==9.) {
		float tied=cut==13.?smoothstep(.093,.14,-q.z):.0;
		return mix(vec3(.051,.28,-1.),vec3(.0,-1.,-.16),tied);
	}
	if(cut<9.) {
		float slope=.22*sin(id*3.1+.71);
		return vec3(top*slope,1.-.72*top,-.39-.66*top);
	}
	float bend=.17*sin(q.y*32.+q.z*16.+id);
	float part=clamp((.02-q.x)*28.,-1.,1.);
	return vec3(mix(.08,part,top),1.-.56*top,bend-.34*top);
}
#endif
