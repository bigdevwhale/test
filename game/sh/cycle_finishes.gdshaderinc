// The cloth, perforated leather and tread follow the unbent geometry. Filter
// all fine repeats in screen space, especially on the wheel at speed.
float fibre(float a) {
	return sin(a)*(1.-smoothstep(1.3,3.8,fwidth(a)));
}

float seed_at(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1131,.0937,.1213));
	v+=dot(v,v.zxy+31.67);
	return fract((v.x+v.z)*v.y);
}

float dust(vec2 p) {
	vec2 cell=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(seed_at(cell),seed_at(cell+vec2(1.,.0)),f.x),
		mix(seed_at(cell+vec2(.0,1.)),seed_at(cell+1.),f.x),f.y);
}

vec2 surface_coords(vec3 point,vec3 axis) {
	vec3 blend=abs(axis);
	blend*=blend;
	blend/=max(.001,blend.x+blend.y+blend.z);
	return point.xy*blend.z+point.yz*blend.x+point.zx*blend.y;
}

float bead_cover(vec3 point,vec3 axis) {
	vec2 p=surface_coords(point,axis)*142.;
	vec2 cell=floor(p);
	float value=seed_at(cell);
	vec2 d=fract(p)-.5+.34*(vec2(value,seed_at(117.+cell))-.5);
	float broad=clamp(length(fwidth(p))*.31,.018,.403);
	float radius=.061+.194*seed_at(cell+7.);
	return edge_in(length(d)-radius,broad)*smoothstep(.297,.651,value)*(1.-smoothstep(.18,.356,broad));
}

float twill(vec2 p) {
	float a=fibre(dot(p,vec2(1971.,-1256.)));
	float b=fibre(dot(p,vec2(1222.,2257.)));
	float c=fibre(dot(p,vec2(896.,352.)));
	return .52*a+.31*b+.17*c;
}

void textile(int part,vec3 point,vec3 axis,inout vec3 colour,inout float rough,inout float ao) {
	vec2 coords=surface_coords(point,axis);
	float material=.0;
	if (part==19 || part==20 || part==27) {
		float along=point.y;
		float radial=atan(point.x,point.z+.00001);
		float side=abs(radial);
		float toe=part==20?.433:.345;
		coords=vec2(radial*.056,along*toe);
		float wear=dust(coords*vec2(110.,26.))-.5;
		material=twill(coords);
		if (part==19) {
			// A contrasting inset panel follows the top of the forearm.
			// Reflective tape wraps all the way around the knitted cuff.
			float yoke=side-(1.024-.352*(along-1.42)+.038*sin(along*19.));
			float inset=1.-smoothstep(-.006,.011,yoke);
			colour=mix(colour,vec3(.034,.12,.124),inset*.91);
			float line=1.-smoothstep(.017,.041,abs(yoke));
			float stitches=1.-smoothstep(.007,.017,abs(yoke+.063));
			stitches*=.62+.38*fibre(along*539.);
			colour=mix(colour,vec3(.015,.029,.031),line);
			colour=mix(colour,vec3(.267,.426,.397),stitches*.73);
			float binding=along+.021*sin(radial*1.72)-.035*point.x;
			float band=1.-smoothstep(.027,.032,abs(binding-1.734));
			float thin=1.-smoothstep(.006,.011,abs(binding-1.683));
			colour=mix(colour,vec3(.788,.313,.051),band);
			colour=mix(colour,vec3(.501,.617,.536),thin);
			float reflect=1.-smoothstep(.007,.01,abs(binding-1.748));
			colour=mix(colour,vec3(.821,.653,.342),.71*reflect);
			// Ripstop grid. The diagonal seam and isolated folds retain
			// their profile in silhouette even when the weave filters away.
			float grid=pow(.5+.5*fibre(coords.x*973.),5.)+pow(.5+.5*fibre(coords.y*968.),5.);
			colour*=1.+.129*grid+.151*wear;
			ao*=1.-.238*smoothstep(1.77,1.882,along);
		} else if (part==20) {
			float seam=1.-smoothstep(.021,.039,abs(side-1.42));
			float sewing=1.-smoothstep(.008,.015,abs(abs(side-1.42)-.067));
			colour*=1.+wear*.284-seam*.394;
			colour=mix(colour,vec3(.431,.314,.159),sewing*(.44+.23*fibre(coords.y*1532.)));
		} else {
			colour*=.957+.167*fibre(radial*56.);
			material*=.63;
		}
	} else if (part>=14 && part<=16) {
		// Gloves. Soft ventilated backing, suede side gussets, arched welt
		// behind the knuckles and a woven pull-tab at the wrist.
		coords=point.xz;
		float top=smoothstep(.017,.036,point.y);
		float cut=abs(point.x+.002)-.034+.134*point.z;
		float stripe=point.z+.22*abs(point.x)-.02;
		float mesh=top*(1.-smoothstep(-.003,.001,cut))*smoothstep(-.007,.001,stripe);
		float holes=pow(.5+.5*fibre(point.x*1597.),2.)*pow(.5+.5*fibre(point.z*1325.),2.);
		colour=mix(colour,vec3(.071,.221,.208)*(1.-.67*holes),mesh);
		float tape=1.-smoothstep(.0022,.0033,abs(stripe));
		float edge=1.-smoothstep(.00084,.00149,abs(cut));
		colour=mix(colour,vec3(.918,.386,.073),tape*top*(1.-smoothstep(-.002,.005,cut)));
		colour=mix(colour,vec3(.732,.716,.544),edge*mesh*(.69+.31*fibre(point.z*1437.)));
		material=twill(coords);
		rough-=.137*(1.-mesh);
		ao*=.79+.21*top;
	} else {
		material=twill(coords);
	}
	float grain=dust(coords*351.)-.5;
	colour*=1.+material*.152+grain*.127;
	colour*=1.-surface_state.x*.147;
	rough+=.047*grain-.058*surface_state.x;
}

void hardware(int part,vec3 point,vec3 axis,inout vec3 colour,inout float rough,inout float ao) {
	vec2 coords=surface_coords(point,axis);
	if (part==1 || part==2 || part==3) {
		// Enamel tubing with a clear coat and very fine metallic flecks.
		float fleck=dust(coords*486.)-.5;
		rough+=.074*fleck;
		colour*=1.+.137*fleck;
		if (part==2) {
			float z=point.z+2.17*abs(point.x);
			float sash=1.-smoothstep(.034,.036,abs(z+.171));
			float trim=1.-smoothstep(.003,.005,abs(abs(z+.171)-.042));
			colour=mix(colour,vec3(.806,.651,.356),sash);
			colour=mix(colour,vec3(.765,.346,.039),trim);
			float etched=abs(point.x)-.008+.063*abs(z+.171);
			float knot=abs(abs(z+.171)-.017+abs(point.x)*1.9);
			colour=mix(colour,vec3(.014,.096,.09),edge_in(max(knot-.003,etched),.0008));
		}
		if (part==3) {
			float edge=smoothstep(.038,.081,abs(point.x));
			ao*=.795+.205*edge;
			colour*=1.+.057*fibre((point.y*1.9+point.z)*1189.);
		}
	} else if (part==4 || part==8) {
		float leather=dust(coords*263.);
		colour*=.754+.41*leather+.073*twill(coords);
		rough+=.084*(leather-.5);
	} else if (part==5 || part==6 || part==26) {
		float radius=length(point.yz);
		float turn=atan(point.z,point.y+.00001);
		if (part==5) {
			float line=edge_in(abs(abs(point.x)-.0077)-.001,.00043);
			colour*=1.-.48*line+.084*fibre(turn*561.);
		} else if (part==6) {
			float ring=edge_in(abs(radius-.328)-.00104,.00043);
			float logo=edge_in(abs(fract(turn*1.27324+.5)-.5)-.095,.008);
			colour=mix(colour,vec3(.764,.67,.491),ring);
			colour*=1.-.31*logo;
		} else colour*=1.+.106*fibre(radius*1283.);
	} else if (part==21) {
		colour*=1.+.17*twill(coords);
	} else if (part==22) {
		float concentric=length(point.yz);
		rough+=.065*fibre(concentric*2781.);
	} else if (part==23) {
		float roller=.5+.5*fibre(point.z*487.80488);
		colour*=.674+.492*roller;
	}
}
