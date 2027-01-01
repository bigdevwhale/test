// Raised details cut by tools/folk_layers.py. The tailored pieces stay in
// the same bind space as the underlying shirt, including the shadow meshes.
vec3 wardrobe_colour(float id, float cut, vec3 base) {
	if (cut==5. || cut==6.) return base;
	float pick=mod(id+floor(id/16.)*3.,6.);
	vec3 dye;
	if (cut==1.) {
		dye=pick<1.?vec3(.039,.077,.111):pick<2.?vec3(.056,.118,.181)
			:pick<3.?vec3(.083,.166,.233):pick<4.?vec3(.142,.102,.069)
			:pick<5.?vec3(.062,.068,.071):vec3(.052,.126,.162);
	} else if (cut==2.) {
		dye=pick<1.?vec3(.147,.044,.048):pick<2.?vec3(.039,.058,.084)
			:pick<3.?vec3(.078,.106,.066):pick<4.?vec3(.087,.043,.039)
			:pick<5.?vec3(.101,.077,.043):vec3(.063,.078,.099);
	} else {
		// Piqué or brushed cotton. Keep the dye family and deepen the
		// mid-tones so the new pale piping does not wash into the cloth.
		dye=base*mix(.59,.91,step(.49,fract(id*.261)));
		dye=max(vec3(.015),dye*1.17-dot(dye,vec3(.05,.092,.028)));
	}
	return dye;
}

float wardrobe_edge(float field, float centre, float radius) {
	return stitched(field,centre,radius,max(fwidth(field),.00019));
}

// Mark where the vertical warp turns into the rolled edge. Fading the fine
// thread first leaves the larger welt and folded silhouette at a distance.
void layer_cloth(inout vec3 c, inout float lift, vec3 p, float part, vec2 uv,
		vec3 data, float cut, float id, float detail, vec3 secondary) {
	vec3 base=wardrobe_colour(id,cut,c);
	float scale=1.1+data.g;
	vec3 q=p/scale;
	float fibre=dot(p,vec3(221.,182.,104.));
	float dash=.52+.44*sin(6.28318*fibre)*(1.-smoothstep(.19,.62,fwidth(fibre)));
	float across=min(uv.x,1.-uv.x);
	float along=min(uv.y,1.-uv.y);
	c=base;
	if (part==1. || part==10.) {
		float binding=wardrobe_edge(across,.061,.064);
		float stitch=wardrobe_edge(across,.148,.037);
		if (part==1.) {
			// Turned chambray, with a second line of topstitching.
			stitch+=wardrobe_edge(across,.239,.032);
			c*=.836+.172*uv.x-.12*binding;
			c+=vec3(.11,.085,.064)*stitch*dash*detail;
		} else {
			float rib=sin(uv.x*56.55)*(1.-smoothstep(.032,.114,fwidth(uv.x)));
			c*=.72+.10*rib-.19*binding;
			lift+=.00061*rib;
		}
		lift+=.00042*stitch+.00074*binding;
	} else if (part==2.) {
		float tuck=wardrobe_edge(uv.y,.31,.043);
		float top=wardrobe_edge(uv.y,.751,.049);
		c=mix(c,vec3(.419,.399,.35),.070);
		c*=.921-.219*tuck+.198*top*dash;
		lift+=.00124*top-.00118*tuck;
	} else if (part==9.) {
		c*=.515;
	} else if (part==3. || part==4. || part==5.) {
		// Collar stand, folded points and the short button strip on a polo.
		float line=part==4.?min(across*.057,(1.-uv.y)*.083):
			part==5.?min(across*.026,uv.y*.144):along*.045;
		float stitch=wardrobe_edge(line,.0041,.0011);
		float binding=wardrobe_edge(line,.0,.0036);
		c*=part==3.?.776:part==5.?.68:1.04;
		if (cut==4.) {
			float stripe=part==4.?wardrobe_edge(uv.y,.865,.029)+wardrobe_edge(uv.y,.936,.017):.0;
			c=mix(c,vec3(.626,.555,.437),stripe*.818);
		}
		c*=1.-.18*binding;
		c+=vec3(.211,.158,.092)*stitch*dash*detail;
		lift+=.00053*stitch+.00082*binding;
	} else if (part==7. || part==8. || part==13.) {
		// Flap, envelope pocket or the two bound openings of the kangaroo.
		float end=part==13.?min(across*.168,along*.137):min(across*.087,along*(part==7.?.107:.036));
		float welt=wardrobe_edge(end,.004,.0011)+wardrobe_edge(end,.0083,.00091);
		float ridge=wardrobe_edge(end,.0,.0036);
		float shade=1.-smoothstep(.66,.83,uv.y);
		if (part==7.) c*=.93-.29*(1.-shade);
		if (part==8.) c*=1.08-.18*uv.y;
		if (part==13.) {
			float roll=1.-smoothstep(.051,.097,across);
			c*=.932-.36*roll;
			lift+=.0023*roll;
		}
		c+=vec3(.156,.092,.057)*welt*dash*detail*(part==13.?.46:1.);
		c*=1.-.21*ridge;
		lift+=.00063*welt+.0011*ridge;
	} else if (part==11. || part==12.) {
		float binding=wardrobe_edge(uv.y,.168,.029);
		float seam=wardrobe_edge(across,.497,.0035);
		c*=part==12.?.39:.89-.24*(binding+seam);
		lift+=.0013*binding+.00065*seam;
	} else if (part==14.) {
		c=vec3(.594,.526,.414)*(.957+.112*sin(uv.y*281.+uv.x*12.566));
	} else if (part==19. || part==21.) {
		// Narrow belt and leather keeper. The crease is impressed into
		// the edge. A short tail passes through the keeper at the side.
		float tone=mod(id+floor(id/16.),3.);
		vec3 hide=tone<1.?vec3(.106,.049,.024):tone<2.?vec3(.038,.03,.029):vec3(.193,.099,.048);
		float rim=part==19.?along:across;
		float groove=wardrobe_edge(rim,.098,.036);
		float stitch=wardrobe_edge(rim,.157,.028);
		float end=1.-smoothstep(.41,.44,uv.x);
		float tongue=end*smoothstep(.373,.382,uv.x);
		c=hide*(.961-.35*groove+.42*stitch*dash*detail+.14*tongue);
		lift+=.0013*tongue-.0007*groove;
	} else if (part==16. || part==17.) {
		float edge=min(across*.126,along*(part==16.?.139:.038));
		float seam=wardrobe_edge(edge,.0041,.0011)+wardrobe_edge(edge,.0083,.00087);
		float seam_lip=wardrobe_edge(edge,.0,.0036);
		if (part==16.) {
			float dart=wardrobe_edge(across,.416,.024);
			c*=.907-.34*dart-.37*smoothstep(.57,.84,uv.y);
			lift-=.0028*dart;
		} else {
			float fastener=length(vec2((uv.x-.5)*.123,(uv.y-.583)*.033));
			float snap=1.-smoothstep(.0041,.0065,fastener);
			c=mix(c,vec3(.046,.037,.025),snap);
			c*=1.08+.45*wardrobe_edge(fastener,.004,.0011);
			lift+=.0023*snap;
		}
		c*=1.-.24*seam_lip;
		c+=vec3(.132,.106,.078)*seam*dash*detail;
		lift+=.001*seam_lip+.00051*seam;
	}
}

// Colour the shirt left visible under the raised layer. Ambient creases
// belong to the fabric and stay locked to the person's bind coordinates.
vec3 layer_under(vec3 base, vec3 p, float cut, float id, float scale) {
	vec3 q=p/scale;
	vec3 c=wardrobe_colour(id,cut,base);
	if (cut==1.) {
		float x=abs(q.x);
		float gap=.012+.011*smoothstep(.718,.793,q.y)+.005*(1.-smoothstep(.54,.619,q.y));
		gap+=sign(q.x)*.0024*sin(q.y*42.+floor(id/16.));
		float edge=x-gap;
		float face=smoothstep(.029,.069,q.z);
		float opening=(1.-smoothstep(-.001,.0024,edge))*face;
		float contact=1.-smoothstep(.001,.009,abs(edge));
		float pocket=max(abs(x-.051)-.023,abs(q.y-.716)-.034);
		bool single=floor(id/16.)==15. || floor(id/16.)==20.;
		float shadow=(single && q.x<.0)?.0:1.-smoothstep(.0,.004,pocket);
		vec3 tee=mix(vec3(.497,.473,.431),vec3(.115,.121,.113),step(.71,fract(id*.249)));
		c=mix(c,tee,opening);
		c*=1.-face*(.41*contact+.326*shadow);
	} else if (cut==2.) {
		float k=floor(id/16.);
		float apex=(k==4. || k==9. || k==14.)?.722:.695;
		float gap=.383*max(.0,q.y-apex)-.001;
		float rise=smoothstep(apex,apex+.006,q.y);
		float roll=length(vec2(q.x,(q.z-.012)*.871));
		float rear=1.-smoothstep(-.019,.008,q.z);
		float edge=.802+.035*rear;
		float neck=smoothstep(edge,edge+.012,q.y)*(1.-smoothstep(.041,.052,roll));
		float contact=(1.-smoothstep(.001,.009,abs(abs(q.x)-gap)))*rise;
		float face=smoothstep(.009,.051,q.z);
		float under=(1.-smoothstep(-.0014,.003,abs(q.x)-gap))*rise;
		vec3 shirt=mix(vec3(.494,.463,.416),base,.25);
		float opening=max(.0,gap-.003);
		float centre=1.-smoothstep(.006,.009,abs(q.x));
		float stud=length(vec2(q.x,(fract(21.*q.y+.5)-.5)/21.));
		float button=wardrobe_edge(stud,.0,.0036);
		shirt*=1.-.112*centre*smoothstep(.0,.011,opening)-.39*button;
		c=mix(c,shirt,max(neck,under*face));
		c*=1.-face*.45*contact;
	} else if (cut==3.) {
		float yoke=(q.y-.742-.117*abs(q.x)-.048*q.z)*scale;
		float front=1.-smoothstep(.073,.092,abs(q.x));
		float contact=front*smoothstep(.754,.823,q.y);
		c*=1.-.48*contact;
		float drop=smoothstep(.727,.841,q.y)*(1.-smoothstep(.053,.081,abs(q.x)));
		c*=1.-.54*drop*(1.-smoothstep(-.057,-.033,q.z));
		float line=wardrobe_edge(yoke,.0,.0021);
		if (mod(id,4.)<1.) {
			float stripe=smoothstep(.0,.003,yoke)*(1.-smoothstep(.093,.096,yoke));
			c=mix(c,c*.61+vec3(.102,.083,.061),stripe*.475);
			c=mix(c,vec3(.58,.506,.426),line*.396);
		}
	} else if (cut==4.) {
		float neck=smoothstep(.749,.8,q.y)*(1.-smoothstep(.038,.061,abs(q.x)));
		float tab=smoothstep(.705,.72,q.y)*(1.-smoothstep(.007,.012,abs(q.x)));
		c*=1.-.482*max(neck,tab)*smoothstep(.0,.041,q.z);
	}
	return c;
}

// Three screen inks, tinted for light and dark jersey. A small subset of
// colourways has a printed chest. Leave the others unprinted or striped.
float ink_plate(float id, float cut) {
	if (cut>.0) return -1.;
	int k=int(id/16.);
	int dye=int(id)-16*k;
	int pick=(dye*7+k*5+2)%17;
	if (k==11 || k==17) {
		return pick==1?.0:pick==3?6.:pick==7?2.:-1.;
	}
	if (k==23 || k==25 || k==27) {
		return pick<2?5.:pick<4?7.:pick==6?6.:pick==9?8.:-1.;
	}
	if (k==6 || k==8 || k==18 || k==20 || k==22) {
		return pick==2?4.:pick==7?8.:pick==10?3.:-1.;
	}
	if (k==0 || k==1 || k==15) {
		return pick==1?1.:pick==4?2.:pick==8?3.:pick==10?6.:-1.;
	}
	return -1.;
}

void screen_print(inout vec3 dye, inout float lift, vec3 point, float id, float plate,
		float sleeve, float seam, float detail) {
	// Refer to the flat pattern, so cloth folds and arm motion are shared
	// with the screen print. Preserve the nip beneath the sleeve seam.
	float front=(1.-sleeve)*smoothstep(.028,.057,point.z);
	bool youth=id>=368.;
	bool centre=youth || plate==.0 || plate==1.;
	float width=centre?(youth?.089:.076):.041;
	vec2 place=centre?vec2(.0,.721):vec2(.047,.734);
	vec2 pos=vec2(point.x-place.x,place.y-point.y)/width+.5;
	float visible=1.-smoothstep(.464,.497,max(abs(pos.x-.5),abs(pos.y-.5)));
	pos=clamp(pos,vec2(.014),vec2(.986));
	vec2 tile=vec2(mod(plate,3.),floor(plate/3.));
	vec3 mask=texture(shirt_ink,(tile+pos)/3.).rgb;
	float coverage=dot(mask,vec3(1.));
	vec3 weights=mask/max(coverage,.012);
	float tone=dot(dye,vec3(.29,.57,.14));
	float light=smoothstep(.129,.225,tone);
	float wear=fine_hash(floor(point.xy*1190.+id));
	float key=fine_hash(vec2(id,plate));
	vec3 first=mix(vec3(.744,.683,.525),vec3(.014,.028,.034),light);
	vec3 accent=mix(vec3(.684,.219,.055),vec3(.837,.468,.092),key);
	if (plate==5.) accent=vec3(.804,.203,.033);
	vec3 last=mix(vec3(.061,.227,.221),vec3(.028,.076,.129),light);
	if (plate==4.) last=mix(vec3(.277,.412,.223),vec3(.046,.153,.102),light);
	if (plate==.0) last=mix(vec3(.033,.073,.102),vec3(.497,.082,.041),key);
	float strength=front*visible*min(1.,coverage)*((youth?.611:.367)+.073*wear*detail);
	dye=mix(dye,first*weights.x+accent*weights.y+last*weights.z,strength);
	if (plate==.0) {
		float trim=wardrobe_edge(seam,.021,.0058)+wardrobe_edge(seam,.037,.0026);
		dye=mix(dye,first,sleeve*trim*.687);
	}
	lift+=strength*.00037;
}

// Separate the wool face, turned edge and contrasting stripe with one
// continuous weave. Scarf and hat are different pieces of the same skein.
void winter_knit(inout vec3 dye, inout float lift, vec3 point, float id, float detail) {
	float y=point.y;
	if (y<.657) return;
	float kind=floor(id/16.);
	float style=mod(id+kind*3.,7.);
	float size=atan(point.x,point.z-.012)*.15915494;
	float wave=.0027*sin(6.283185*size*3.+id*.57);
	float h=y+wave;
	float grey=dot(dye,vec3(.31,.52,.17));
	vec3 pale=vec3(.622,.571,.457);
	vec3 trim=mix(pale,vec3(.062,.047,.041),smoothstep(.17,.35,grey));
	if (h>.897) {
		if (kind==4. || kind==14.) return;
		float cuff=smoothstep(.916,.924,h)*(1.-smoothstep(.948,.953,h));
		float edge=wardrobe_edge(h,.952,.0026);
		dye*=1.-.161*cuff-.194*edge;
		lift+=.00181*cuff+.00066*edge;
		if (style==1. || style==4. || kind>=23.) {
			float row=wardrobe_edge(h,.944,.0039)+wardrobe_edge(h,.936,.0013);
			dye=mix(dye,trim,row*.58*detail);
			// A repeated broken chevron round a child's knitted cap.
			if (kind>=23.) {
				float chevron=h-.965-.021*abs(fract(size*16.)-.5);
				float strand=wardrobe_edge(chevron,.0,.0028);
				dye=mix(dye,trim,.53*strand*detail);
			}
		}
	} else if (style==.0 || style==3. || style==6.) {
		float h_row=abs(fract(h*27.)-.5)/27.;
		float across=abs(fract(size*13.+.46*h)-.5);
		float warp=wardrobe_edge(across,.0,.147);
		float weft=wardrobe_edge(h_row,.0,.0063);
		float finer=wardrobe_edge(h_row,.012,.0013);
		dye*=1.-.18*warp-.22*weft;
		dye=mix(dye,trim,(.32*finer+.188*warp*weft)*detail);
		lift+=.00039*warp+.00059*weft;
	} else {
		float stripe=wardrobe_edge(h,.847,.0061)+wardrobe_edge(h,.833,.0017);
		float binding=wardrobe_edge(h,.711,.0047)+wardrobe_edge(h,.725,.0023);
		dye=mix(dye,trim,(.38*stripe+.51*binding)*detail);
	}
}

void outer_threads(inout vec3 dye, inout float lift, vec3 p, float h,
		float cut, float detail, bool padded, bool wool) {
	vec3 q=p/h;
	float side=abs(q.x);
	float front=smoothstep(.031,.076,q.z)*(1.-smoothstep(.081,.128,side));
	if (wool) {
		// Dark horn fasteners down the facing, each with a small keyhole
		// and shadow on the cloth directly below its centre.
		float lengthwise=(fract((q.y-.621)*13.2+.5)-.5)*h/13.2;
		float fold=p.x-.0252;
		float d=length(vec2(fold,lengthwise));
		float line=wardrobe_edge(fold,-.006,.0102)*wardrobe_edge(lengthwise,.0,.00159);
		float where=front*smoothstep(.423,.456,q.y)*(1.-smoothstep(.784,.811,q.y));
		float shadow=wardrobe_edge(length(vec2(fold+.0011,lengthwise+.0036)),.0,.0108);
		float rim=wardrobe_edge(d,.0074,.0014);
		float shell=wardrobe_edge(d,.0,.0085)*where;
		vec3 horn=mix(vec3(.033,.023,.019),vec3(.199,.152,.091),step(4.,cut));
		dye*=1.-.42*where*shadow-.29*where*line;
		dye=mix(dye,horn*(1.+.62*rim),shell);
		lift+=.00336*shell+.00079*rim*where-.00042*line*where;
		if (cut==1. || cut==4. || cut==7.) {
			// The chevron is tangent to the roll of the sleeve.
			float diagonal=abs(fract((p.x+.47*p.z)*78.)-.5);
			float grain=sin((p.y+.031*p.z)*753.+diagonal*6.28);
			float sharp=1.-smoothstep(.0012,.0048,fwidth(p.y));
			dye*=1.+grain*.123*sharp;
			lift+=grain*.000116*sharp;
		}
	} else {
		float band=q.y-.755+.184*side-.023*q.z;
		float arms=smoothstep(.063,.107,side);
		float lap=wardrobe_edge(band,.0,.0095);
		float edge=wardrobe_edge(band,.012,.0015);
		float tab=smoothstep(.752,.807,q.y)*(1.-smoothstep(.837,.871,q.y));
		if (cut==2. || cut==6.) {
			dye*=1.-.38*tab*arms-.27*lap;
			dye=mix(dye,vec3(.622,.574,.497),edge*.49*detail);
			lift+=.0016*lap;
		}
		if (padded && (cut==.0 || cut==5.)) {
			// Contrasting side insert tapering below the armhole.
			float inset=1.-smoothstep(.023,.026,abs(q.z-.011)+.053*abs(q.y-.621));
			float panel=inset*smoothstep(.053,.081,side)*(1.-smoothstep(.672,.748,q.y));
			dye*=1.-.42*panel;
		}
	}
}
