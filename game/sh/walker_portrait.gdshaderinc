// The identity is a stable cast member and colourway, independent of season,
// LOD or the current animation row. Warp skin, teeth, lashes, eyes, hair,
// glasses and hats together. The original bind coordinates stay available
// to the expression, contact and material code.
void portrait_shape(inout vec3 p,inout vec3 n,vec3 q,vec3 radius,vec3 offset) {
	vec3 d=q/radius;
	float face=max(0.,1.-dot(d,d));
	p+=offset*(face*face);
	// Inverse-transpose of the local rank-one displacement gradient.
	vec3 grad=-4.*face*d/radius;
	n-=grad*(dot(n,offset)/max(.5,1.+dot(grad,offset)));
}

// Nine vectors per cast member (see PortraitDetail.profiles). Uniform
// indexing keeps the measurements out of per-frame instance updates.
const int PROFILE_STRIDE=9;
uniform vec4 profiles[252];

void sculpt_portrait(inout vec3 p,inout vec3 n,vec3 pivot,float id,float head) {
	if (head<.12 || p.y<pivot.y-.156) return;
	int k=clamp(int(id/16.),0,27);
	int index=k*PROFILE_STRIDE;
	vec4 frame=profiles[index]; // eye offset and nose tip
	vec3 q=p-pivot-vec3(.0,frame.xy);
	vec4 rnd=fract((id+1.)*vec4(.1031,.1030,.0973,.1099));
	rnd+=dot(rnd,rnd.wzxy+33.33);
	vec4 shape=2.*fract((rnd.xxyz+rnd.yzzw)*rnd.zywx)-1.;
	// Width at the temples need not predict the width of the jaw.
	// Use independent traits for the lower face and for the nose,
	// stable through wardrobe, gait and detail changes.
	vec4 traits=fract((id+1.)*vec4(.21783,.48527,.37161,.77803)+rnd)*2.-1.;
	bool child=k>22;
	bool senior=k==4 || k==9 || k==10 || k==14 || k==21;
	bool broad=k==2 || k==12 || k==13;
	bool long_jaw=k==1 || k==15;
	float amount=head*smoothstep(-.17,-.082,q.y)*(child?.81:k==2?.886:1.);
	vec4 skull=profiles[index+6];
	vec4 planes=profiles[index+7];
	vec4 fit=profiles[index+8];
	// Blend the cranial vault into the temples, the brow and the upper
	// occiput. Hair, frames and headwear deform in precisely this space.
	float upper=smoothstep(-.038,.052,q.y);
	float front=smoothstep(-.149,-.052,q.z);
	float crown=amount*upper*front;
	float breadth=(skull.x+.0014*shape.w)*9.8;
	vec2 scale=1.+amount*vec2(fit.x+.034*shape.x,.022*shape.z);
	// The relative height of the lower third varies more than that of
	// the eye sockets. Adjust the whole envelope, including its lining.
	float lower=smoothstep(.0,.072,-q.y);
	scale.y+=amount*fit.y*lower;
	float t=clamp(-q.y/.072,.0,1.);
	n.y/=max(.82,1.+6.*t*t*(1.-t)*amount*fit.y);
	scale.x+=breadth*crown;
	// Narrow a heavy jaw below the mouth. Squeezing the lips themselves
	// puckered the upper one and hooked its corners.
	if(long_jaw) scale.x-=amount*.13*smoothstep(.078,.122,-q.y);
	float rake=skull.y-.00153*shape.z;
	p.z+=rake*crown;
	float split=smoothstep(.011,.074,-q.y);
	p.y-=amount*(skull.w+.0019*traits.z)*split*front;
	float slope=clamp((q.y+.038)/.090,.0,1.);
	n.y-=amount*front*66.667*slope*(1.-slope)*(n.x*q.x*breadth+n.z*rake);
	p.xy+=q.xy*(scale-1.);
	n.xy/=scale;
	if (q.z<-.128 || q.y>.069) {
		n=normalize(n);
		return;
	}
	vec4 height=profiles[index+1]; // mouth, chin, brow, jaw angle
	vec4 outline=profiles[index+2];
	vec4 depth=profiles[index+3];
	vec4 features=profiles[index+4];
	vec4 spacing=profiles[index+5];
	// Vertices on the symmetry plane must still measure the distance
	// to one of the paired features. sign(0) would put it on the nose.
	float side=q.x<.0?-1.:1.;
	float bilateral=clamp(q.x*57.,-1.,1.);
	float x=abs(q.x);
	if (q.y<.014) {
		// Shape the arch separately from the softer area underneath it.
		// Moving the jaw corner lower for a wide jaw maintains a defined
		// angle even in profile. The mouth remains independent of it.
		float cheek=.38*height.x;
		// The malar eminence sits in front of the side plane of the face.
		// Break the straight run between it and the corner of the mouth.
		float firmness=child?.27:senior?.51:broad?.65:long_jaw?.36:.71;
		portrait_shape(p,n,q-vec3(.039*side,.36*height.x,.007),vec3(.032,.025,.038),
			amount*vec3(side*.00078,.00092*shape.x,.00146+.00101*traits.y+.00073*side*shape.x));
		portrait_shape(p,n,q-vec3(.039*side,.75*height.x,.009),vec3(.033,.032,.039),
			amount*vec3(-side*.00097,.00037*shape.w,-.00254-.00168*traits.x)*firmness);
		portrait_shape(p,n,q-vec3(.056*side,cheek,-.006),vec3(.038,.032,.054),
			amount*vec3(side*(.56*outline.x+.00141*shape.z),.0011+.00109*side*shape.w,
			.00119+.51*outline.x+.00092*shape.y));
		portrait_shape(p,n,q-vec3(.061*side,.81*height.x,-.022),vec3(.056,.052,.078),
			amount*vec3(side*((broad?-.91:long_jaw?.16:-.68)*outline.y+.00153*shape.y),.00037,-.391*outline.y));
		// The heaviest cheeks continue forward almost to the mouth.
		if (k==2 || k==13)
			portrait_shape(p,n,q-vec3(.051*side,height.x,.005),vec3(.049,.046,.052),
				amount*vec3(-.0011*side,.00035,-.00095));
		portrait_shape(p,n,q-vec3(.055*side,height.w,-.038),vec3(.052,.042,.075),
			amount*vec3(side*(outline.z+.00341*shape.y-.0011*firmness-(broad?.00148:.0)),
			-.53*outline.z+.00139*traits.z,-.46*outline.z));
		portrait_shape(p,n,q-vec3(.0,height.y,.009),vec3(.052,.039,.052),
			amount*vec3(.0017*shape.w,-outline.w+.0031*shape.z+(long_jaw?.0023:.0),.78*depth.x+.00187*shape.x));
		portrait_shape(p,n,q-vec3(.025*side,height.y,.001),vec3(.025,.034,.046),
			amount*vec3(side*(.71*spacing.w+.00112*traits.w-(long_jaw?.0023:.0)),-.26*spacing.w,.36*spacing.w));
		// Blend the chin pad back into the mandibular body. The longest
		// faces also need a shallower underside at the ramus.
		if (long_jaw || broad || k==0 || k==16) {
			float taper=long_jaw?1.:k==0?.41:k==16?.72:.51;
			portrait_shape(p,n,q-vec3(.041*side,height.y+.011,-.014),vec3(.043,.047,.061),
				taper*amount*vec3((long_jaw?-.0012:-.0049)*side,long_jaw?.0:.00424,-.00126));
			portrait_shape(p,n,q-vec3(.0,height.y,.006),vec3(.063,long_jaw?.034:.048,.057),
				taper*amount*vec3(.0,.00451,-.0039));
		}
		// Shape the underside of the jaw independently of chin width.
		portrait_shape(p,n,q-vec3(.042*side,mix(height.x,height.y,.61),-.010),vec3(.031,.035,.038),
			amount*vec3(side*(planes.w+.00188*shape.z-.00148*firmness),-.57*planes.w,.34*planes.w));
		// Angle of the masseter and the softer pad behind the chin.
		portrait_shape(p,n,q-vec3(.048*side,mix(height.x,height.y,.61),-.031),vec3(.047,.031,.061),
			amount*vec3(side*(-.0025+.00139*traits.z),.00158+.00126*shape.y,.00042)*firmness);
	}
	// The three faces of the August reel. Open the whole eye with its lids,
	// so a blink still meets, and soften the lower face of the two women.
	if (k==5 || k==6 || k==13) {
		vec3 e=q-vec3(.032*side,.0005,.004);
		vec3 r=e/vec3(.027,.021,.040);
		float open=max(.0,1.-dot(r,r));
		p.xy+=e.xy*(amount*open*open*(k==13?vec2(.11,.17):vec2(.17,.26)));
		if (k!=13) {
			portrait_shape(p,n,q-vec3(.052*side,mix(height.x,height.w,.7),-.018),vec3(.060,.060,.080),
				amount*vec3(-.0040*side,.0010,.0));
			portrait_shape(p,n,q-vec3(.022*side,height.y,.002),vec3(.030,.034,.046),
				amount*vec3(-.0034*side,.0010,.0));
			portrait_shape(p,n,q-vec3(.0,height.x-.001,.018),vec3(.021,.013,.018),
				amount*vec3(.0,.0,.0014));
		} else {
			// A little less weight along the jaw of the projectionist.
			portrait_shape(p,n,q-vec3(.056*side,height.w,-.026),vec3(.050,.050,.075),
				amount*vec3(-.0026*side,.0008,.0));
		}
	}
	// A lighter mandible and chin for the other young and middle-aged women.
	if (k==7 || k==8 || k==17 || k==18 || k==19 || k==20 || k==22) {
		vec3 e=(q-vec3(.032*side,.0005,.004))/vec3(.027,.021,.040);
		float open=max(.0,1.-dot(e,e));
		p.xy+=(e.xy*vec3(.027,.021,.040).xy)*(amount*open*open*vec2(.09,.15));
		portrait_shape(p,n,q-vec3(.052*side,mix(height.x,height.w,.7),-.018),vec3(.060,.060,.080),
			amount*vec3(-.0038*side,.0009,.0));
		portrait_shape(p,n,q-vec3(.022*side,height.y,.002),vec3(.030,.034,.046),
			amount*vec3(-.0030*side,.0012,.0));
	}
	if (long_jaw) {
		// The corners of these two source mouths curl up. Ease them down.
		portrait_shape(p,n,q-vec3(.027*side,height.x,.006),vec3(.017,.020,.034),
			amount*vec3(.0,k==15?.0004:-.0009,.0));
	}
	if (child) {
		// Larger eyes, a short soft nose and a fuller cheek. The whole
		// orbit scales with its lids, so a blink still closes.
		vec3 e=q-vec3(.032*side,.0005,.004);
		vec3 r=e/vec3(.028,.022,.040);
		float open=max(.0,1.-dot(r,r));
		p.xy+=e.xy*(amount*open*open*vec2(.20,.27));
		vec3 bulb=q-vec3(.0,frame.z,frame.w-.006);
		vec3 s=bulb/vec3(.026,.027,.030);
		float tip=max(.0,1.-dot(s,s));
		p.x-=bulb.x*amount*tip*.20;
		p.z-=amount*tip*tip*.0031;
		p.y-=amount*tip*tip*.0009;
		portrait_shape(p,n,q-vec3(.046*side,.86*height.x,.0),vec3(.036,.036,.046),
			amount*vec3(.0010*side,.0,.0022));
	}
	if (q.z>-.044) {
		// Move the entire eye socket including the eyeball and lash rims.
		// The bony ledge lies above it, well clear of the closing lids.
		portrait_shape(p,n,q-vec3(.032*side,.0,.0),vec3(.032,.026,.043),
			amount*vec3(side*(spacing.x+.00114*shape.z),skull.z+.00083*side*shape.y,
			-.31*depth.y+.00129*shape.x-.00087));
		// Different inclinations at the outer corner. The orbit moves as
		// a unit with the lid, so the rims can still meet during a blink.
		portrait_shape(p,n,q-vec3(.046*side,.0,.001),vec3(.019,.016,.028),
			amount*vec3(.00031*side*shape.x,.54*features.w+.00067*shape.y,.0));
		portrait_shape(p,n,q-vec3(.031*side,height.z,.012),vec3(.031,.022,.031),
			amount*vec3(.0,.54*skull.z+features.w*clamp((x-.013)*32.,.0,1.)+.00123*traits.x*side,
			.79*depth.y+.00107*shape.w));
		portrait_shape(p,n,q-vec3(.038*side,-.013,.002),vec3(.026,.013,.024),
			amount*vec3(.0,-.00041*traits.y,(senior?.00127:.00069)+.00048*shape.x));
		if (x<.056) {
			// A straight, convex or low bridge and separate tip and alae.
			portrait_shape(p,n,q-vec3(.0,.43*frame.z,.61*frame.w),vec3(.020,.032,.027),
				amount*vec3(.00082*shape.w,.0,depth.z+.00141*shape.x));
			portrait_shape(p,n,q-vec3(.009*side,.61*frame.z,.61*frame.w),vec3(.013,.029,.022),
				amount*vec3(clamp(q.x*129.,-1.,1.)*(planes.x+.00064*shape.y),.0,.38*planes.x));
			portrait_shape(p,n,q-vec3(.0,frame.z,frame.w),vec3(.025,.027,.031),
				amount*vec3(.00163*shape.y,features.y+.00211*shape.w,.86*depth.w+.00247*shape.z-.0011));
			portrait_shape(p,n,q-vec3(.016*side,frame.z-.003,frame.w-.016),vec3(.016,.017,.021),
				amount*vec3(side*(features.x+.00086*shape.x),.35*features.y-.00068,.00158+.27*depth.w));
			// Keep the cheek, both lips and the inward fold in one connected shape.
			// The two widest mouths run past the end of these fields, which
			// bent their corners into hooks. Leave that lip line straight.
			float oral=long_jaw?.0:amount;
			portrait_shape(p,n,q-vec3(.0,height.x,.009),vec3(.065,.045,.049),
				oral*vec3(.00089*shape.y,fit.z,fit.w));
			// Mouth corners, lip volume and the shallow groove below the lip.
			portrait_shape(p,n,q-vec3(.022*side,height.x,.009),vec3(.025,.024,.036),
				oral*vec3(bilateral*(.64*features.z+.0014*shape.w-.0009),.77*spacing.y+.00031*bilateral*shape.x-(child?.0007:.0017),
				-.00077+.00065*shape.y));
			portrait_shape(p,n,q-vec3(.0,height.x,.016),vec3(.026,.015,.022),
				amount*vec3(.0,.0,.612*spacing.z+.00076*shape.x+.00048*traits.z));
			// A paired lip peak, the valley under the philtrum and the
			// convex roll of the lower lip remain attached during speech.
			portrait_shape(p,n,q-vec3(.0067*side,height.x+.0063,.019),vec3(.0081,.011,.014),
				amount*vec3(.0,.47*planes.y,.78*planes.y+.00038*shape.y));
			portrait_shape(p,n,q-vec3(.0,height.x-.0076,.018),vec3(.021,.0098,.017),
				amount*vec3(.0,-.27*planes.z,.74*planes.z+.00053*shape.w));
			portrait_shape(p,n,q-vec3(.0,mix(height.x,height.y,.51),.012),vec3(.025,.011,.029),
				amount*vec3(.0,.0,-.00059-.23*max(.0,depth.x)));
		}
	}
	n=normalize(n);
}
