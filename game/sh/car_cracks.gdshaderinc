// Same sheet of glass viewed from either side. Mesh UV runs from the
// belt to the roof, with +U towards the driver (or nose on side windows).
// The rear screen and the rear door lights share the same smoked tint.
// Resolve them in model space, before the front door moves on its hinge.
vec3 glass_hit(vec3 p, vec3 n, vec4 damage, vec4 impact, float half_length,float tint) {
	int face=abs(n.x)>.55 ? (p.x>0.?0:1) : (p.z>0.?2:3);
	// The long-bed pickup has only a front door. A force on its bed
	// reaches the cab through the back post.
	float at=impact[face];
	if(face<2) {
		if(half_length>2.27) at=max(at,-.28);
		// The vintage saloon's front door has a separate clear vent.
		if(abs(half_length-2.116)<.003) {
			bool vent=at>.52;
			if(vent!=(tint<.26)) return vec3(0.);
			if(vent) at=.54+.46*at;
		}
	}
	return vec3(damage[face],at,float(face));
}

float glass_zig(float t,float key) {
	// Interpolate linearly. A change of direction is a sharp break.
	vec2 cell=vec2(floor(t),key);
	return mix(weather_seed(cell),weather_seed(cell+vec2(1.,0.)),fract(t))-.5;
}

// A silver lip and a dark refracted edge stay visible against both the
// sky and the dashboard. Use an analytic footprint for subpixel filaments.
vec2 glass_edge(float d,float w,float px,float glint) {
	float half_line=w+.42*px;
	float light=1.-smoothstep(.08*half_line,half_line+.66*px,abs(d-.47*half_line));
	float shade=1.-smoothstep(.81*half_line,1.97*half_line+.81*px,abs(d+.29*half_line));
	return vec2(light*glint,shade);
}

vec2 glass_split(vec3 hit,vec2 uv,float z,float plate) {
	float power=hit.x;
	float focus=hit.y;
	bool side=hit.z<1.5;
	bool wind=hit.z==2.;
	// Use a single distance along the entire side of a car. Local UVs
	// restart on each vent, quarter light and door. Place the point of
	// origin either side of the solid B pillar, clear of the wipers.
	float along=side?z:(uv.x-.5)*1.28;
	float rise=side?.447:wind?.668:.547;
	float x=.508*focus;
	float y=(wind?.239:.197)+.05*abs(focus);
	if(side) {
		x=.047+max(focus,.0)*.564+min(focus,.0)*.68;
		y=.197+.109*abs(focus);
		if(focus<-.28) x=-.538+.364*focus;
	}
	vec2 p=vec2((along-x)*(x>0.?-1.:1.),(uv.y-y)*rise);
	vec2 dx=dFdx(p);
	vec2 dy=dFdy(p);
	float px=clamp(.5*(length(dx)+length(dy)),.0002,.009);
	if(side) {
		// Estimate the centre of this glass from its width along +U at
		// constant V. A long branch must stop at a door post, even when
		// the next window uses the same tint and bends in the same way.
		float area=dFdx(uv.x)*dy.y-dFdy(uv.x)*dx.y;
		float width=abs(dx.x*dy.y-dy.x*dx.y)/max(abs(area),1.e-11);
		float centre=z+(.5-uv.x)*clamp(width,.12,1.51);
		if(centre< -1.055 || (centre<-.316)!=(focus<-.28)) return vec2(0.);
	}
	float r=length(p);
	float growth=sqrt(power);
	float violent=smoothstep(.57,.987,power);
	float reach=.026+.45*growth+.304*violent;
	if(r>reach || power<=.0) return vec2(0.);

	// Stable radial sectors: impacts reveal more of an existing fissure
	// pattern. The arm and its fork use the same path up to the split.
	// The same registration survives entering or leaving the car. Avoid
	// identical fracture networks on opposite cars after a head-on hit.
	float tag=13.*hit.z+floor(abs(focus)*23.)+.271*mod(plate*37.,64.);
	float wander=glass_zig(r*12.,tag+4.81);
	float grain=glass_zig(r*137.,tag+3.46);
	float a=atan(p.y,p.x+.000001)*1.909859+.632+.132*tag;
	float k=mod(floor(a),12.);
	float key=k+29.*tag;
	float bias=weather_seed(vec2(key,2.));
	float end=weather_seed(vec2(key,3.));
	float spark=weather_seed(vec2(key,4.));
	float split=weather_seed(vec2(key,5.));
	float wobble=glass_zig(r*33.,key);
	float drift=.533*(bias-.5)+.232*wander;
	float ripple=min(.037,r)*(.167*wobble+.072*grain);
	float run=(fract(a)-.5+drift)*.523599*r+ripple;
	float span=reach*(.143+.773*end*end);
	if(wind) span*=1.-.44*smoothstep(.03,.31,p.y);
	float glow=.53+.41*spark+.29*grain+.25*wobble;
	float size=min(.00032+.00079*growth+.00028*violent,1.07*px);
	float fade=1.-smoothstep(.72*span,span,r);
	vec2 cut=glass_edge(run,size*fade,px,glow)*fade;
	float fork_at=.018+.087*split;
	float branch=(r-fork_at)*(.336+.224*split)*(bias>.5?1.:-1.);
	float tip=1.-smoothstep(.39*span,.87*span,r);
	if(r>fork_at && tip>0.) {
		float offset=branch+.0025*glass_zig((r-fork_at)*76.,key+7.);
		cut=max(cut,glass_edge(run+offset,size*.45,px,glow)*tip);
	}

	// A shear crack travels much farther than the short fans. Let it
	// turn towards the sill, away from the driver's line of sight.
	float slope=.811-.564*weather_seed(vec2(tag,7.));
	float offset=abs(p.x);
	float kink=max(.0,offset-.164);
	float shift=glass_zig(r*36.,tag+2.35);
	float trail=p.y-slope*(offset-.94*kink)+(.002*grain+.008*shift+.021*wander)*min(1.,offset*25.);
	float taper=1.-smoothstep(.75*reach,reach,r);
	if(p.x>.0) {
		cut=max(cut,glass_edge(trail,1.1*size,px,.73+.27*grain)*taper);
		float fork=.117+.043*slope;
		if(offset>fork) {
			float spur=trail+(offset-fork)*(.71+slope*.21)+.012*wander*min(1.,(offset-fork)*43.);
			cut=max(cut,glass_edge(spur,.64*size,px,.7)*taper);
		}
	}

	// On heavy impacts one longer fissure climbs towards the post.
	if(p.y>.0 && violent>.0) {
		float bend=wind?.68*smoothstep(.35,.52,focus):.0;
		float stem=p.x+(.36+.53*slope+bend)*p.y-.42*max(.0,p.y-.113);
		stem+=(.029*wander-.009*shift+.0034*grain)*min(1.,p.y*17.);
		float extent=.032+.541*violent;
		float visible=1.-smoothstep(.72*extent,extent,r);
		cut=max(cut,glass_edge(stem,size,px,.79-.32*wander)*visible);
		if(p.y>.117) {
			float split_stem=stem+(.81+.25*wander)*(p.y-.117);
			cut=max(cut,glass_edge(split_stem,.45*size,px,.61)*visible);
		}
	}

	// Irregular, broken polygonal bridges terminate on adjacent cracks.
	float chip=.006+.015*growth;
	if(r<.143) {
		float adj=run<.0?-1.:1.;
		float peer=mod(k+adj,12.)+29.*tag;
		float dist=.523599*r*(1.+adj*.533*(bias-weather_seed(vec2(peer,2.))));
		dist+=adj*min(.037,r)*.167*(glass_zig(r*33.,peer)-wobble);
		float f=clamp(abs(run)/max(.0001,dist),.0,1.);
		float pair=min(key,peer);
		float peer_span=reach*(.143+.773*pow(weather_seed(vec2(peer,3.)),2.));
		float web=1.-smoothstep(.71*min(span,peer_span),min(span,peer_span),r);
		for(int j=0;j<3;j++) {
			float band=float(j)+6.;
			float height=mix(weather_seed(vec2(key,band)),weather_seed(vec2(peer,band)),f);
			float rim=.008+.014*height+float(j)*(.016+.026*height);
			rim+=.001*grain-.012*f*(1.-f);
			float light=weather_seed(vec2(pair,band+9.));
			if(light>.13+.166*float(j)) {
				cut=max(cut,glass_edge(r-rim,size*.57,px,.43+.53*light)*web);
			}
		}
		float grit=weather_seed(floor(p*358.));
		float core=1.-smoothstep(.12*chip,chip+px,r*(.77+.53*bias+.38*grit));
		cut=max(cut,core*vec2(.31+.67*grit,1.));
	}
	return min(cut,vec2(1.))*(.61+.39*smoothstep(.0,.19,power));
}
