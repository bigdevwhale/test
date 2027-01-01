shader_type canvas_item;
render_mode unshaded;
uniform sampler2D city : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D negative : source_color, repeat_disable, filter_linear_mipmap;
uniform vec2 shape;
uniform vec4 card;      // centre, image width, rotation
uniform vec4 fresh;
uniform vec4 lens;      // focus error, registration screen, ring index, catch light
uniform vec4 shutter;   // seconds, travel, development, paper sleeve pulled
uniform int mode;
uniform float catch;

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float fibre(vec2 p) {
	vec2 d=fract(p);
	p=floor(p);
	d=d*d*(3.-2.*d);
	return mix(mix(hash(p),hash(p+vec2(1.,0.)),d.x),
		mix(hash(p+vec2(0.,1.)),hash(p+1.),d.x),d.y);
}
float box(vec2 p, vec2 extent, float r) {
	vec2 d=abs(p)-extent+r;
	return min(max(d.x,d.y),0.)+length(max(d,vec2(0.)))-r;
}
float line(float d,float centre,float width) {
	return 1.-smoothstep(.0,width,abs(d-centre));
}
vec2 paper_space(vec2 p, vec4 sheet) {
	float c=cos(sheet.w),s=sin(sheet.w);
	return mat2(vec2(c,-s),vec2(s,c))*(p-sheet.xy)/sheet.z;
}
vec3 archive(vec2 uv,float dust) {
	vec3 rgb=texture(negative,uv).rgb;
	float light=dot(rgb,vec3(.28,.61,.11));
	vec3 dye=mix(vec3(.069,.099,.094),vec3(1.,.896,.683),light);
	dye+=(rgb-light)*vec3(.54,.42,.356);
	vec2 edge=uv-.5;
	float bloom=pow(max(0.,.74-uv.x),5.)*.41;
	dye+=bloom*vec3(1.,.3,.16)+.037;
	dye*=1.-.37*dot(edge,edge);
	return dye+dust*.054;
}
vec3 lens_view(vec2 p,float grain) {
	float dist=length(p);
	float focus=abs(lens.x);
	float prism=1.-smoothstep(.086,.087,dist);
	// The halves deflect in opposite directions. The fresnel screen goes
	// frosted before the split image itself does, as on a manual reflex.
	vec2 ray=p;
	if(mode==2) {
		ray.x+=prism*lens.x*.038*sign(p.y-.34*p.x);
		ray.y-=prism*lens.x*.014*sign(p.y-.34*p.x);
	}
	float blur=mode==2?smoothstep(.062,.99,focus)*3.37:0.;
	blur*=1.-.87*prism;
	vec3 rgb=textureLod(city,ray/shape+.5,blur).rgb;
	vec2 film=p/vec2(1.188,.792)+.5;
	if(lens.y>.001){
		// The old positive is projected onto ground glass for registration.
		vec3 ghost=archive(film,grain);
		rgb=mix(rgb,ghost,lens.y*(.532-.17*lens.w));
	}
	float rim=smoothstep(.3,.792,dist);
	rgb*=1.-.19*rim;
	rgb+=vec3(.021,.027,.014)*rim+grain*.015;
	if(mode==2) {
		float seam=line(p.y-.34*p.x,.0,.0013)*prism;
		float ring=line(dist,.087,.0019)+line(dist,.111,.0015);
		float cut=smoothstep(.087,.089,dist)*(1.-smoothstep(.109,.111,dist));
		vec2 tiny=fract(p*244.);
		float frost=step(.49,fract(tiny.x+tiny.y*.66))-.5;
		rgb=mix(rgb,rgb*(1.+frost*focus*.48),cut);
		rgb=mix(rgb,vec3(.067,.051,.041),.75*min(1.,ring+seam));
		rgb+=line(dist,.089,.0016)*.41;
	}
	return rgb;
}
vec3 housing(vec2 p,float d,float grain) {
	vec2 a=abs(p);
	float leather=fibre(p*181.)-.5;
	float pore=fibre(p*399.)-.5;
	float emboss=(leather-fibre(p*181.+.4)+.5)*.064;
	vec3 body=vec3(.061,.074,.073)+(leather+pore)*.04+emboss+grain*.034;
	body*=clamp(1.65-a.x*.58-.85*a.y,.32,1.);
	// Enamelled top plate, machined lip and black vulcanised rubber.
	if(a.y>.428) {
		float steel=fibre(p*vec2(14.,1804.));
		float bevel=line(a.y,.432,.0025)*.17+line(a.y,.435,.0009)*.055;
		body=vec3(.108,.131,.13)*(.86+.14*cos((a.y-.428)*63.));
		body+=bevel+grain*.021+steel*.028;
		body*=1.-smoothstep(.48,.71,a.y)*.87;
	}
	float sheen=.51+.26*cos(p.x*23.+p.y*4.)+.19*sin(p.x*8.-p.y*5.);
	float edge=1.-smoothstep(.042,.061,d);
	body*=1.-edge*.69;
	if(d<.039) {
		float v=(1.+cos(1270.*d))*.5;
		float metal=line(d,.033,.0041)+line(d,.029,.0011);
		body=vec3(.065,.064,.057)*(.73+.67*v)*(1.43-p.y)+grain*.02;
		body+=vec3(.67,.553,.387)*metal*(.33+.68*sheen);
		body+=vec3(.19,.212,.211)*(line(d,.009,.006)*.66+line(d,.019,.004))*sheen;
		body+=line(d,.003,.0019)*.15;
	}
	// Steel detent drum. Its serrations and the engraved numbers in marks.gd
	// turn together, with the denominator accounting for each focal stop.
	if(p.x>.623 && a.y<.309) {
		float v=clamp(p.y/.27,-1.,1.);
		float t=asin(v);
		float x=p.x-.706;
		float metric=(mode==1?.5:1.)*lens.z;
		float ribs=.5+.5*cos((t+metric*.247)*107.);
		float fade=pow(max(0.,1.-v*v),.55);
		float border=box(vec2(x,p.y),vec2(.073,.283),.019);
		body*=.26+smoothstep(-.003,.009,border)*.74;
		if(abs(x)<.066 && a.y<.27) {
			float side=step(.037,abs(x));
			float highlight=pow(max(0.,1.-abs(v+.37)),6.);
			float axis=(.84+.16*cos(x*61.));
			float chrome=(.24+.29*ribs+highlight*.284)*axis;
			body=mix(vec3(.15,.168,.17)+.13*highlight,vec3(.87,.833,.758)*chrome,side);
			body+=grain*.036+.19*line(abs(x),.036,.0012);
			body*=.16+.84*fade;
		}
	}
	vec2 screw=a-vec2(.707,.357);
	float r=length(screw);
	if(r<.023) {
		float slot=step(abs(screw.x*.74+screw.y*.67),.0023)*step(r,.013);
		body*=.3;
		if(r<.016)body=vec3(.29,.284,.242)*(.97-42.*screw.y)+grain*.075-slot*.34;
		body+=line(r,.016,.0018)*.21;
	}
	return body;
}

// The emulsion sits just below a warm uncoated border. Coordinates are tied to
// each piece of paper, so the grain, pressure marks and frayed edge travel with it.
vec3 paper(vec3 base,vec2 q,bool old) {
	if(abs(q.x)>.627 || q.y<-.46 || q.y>1.08)return base;
	float lint=hash(floor(q*vec2(847.,649.)))-.5;
	float stipple=fibre(q*263.)-.5;
	float thick=old && mode==2?.666:.438;
	float middle=(thick-.366)*.5;
	float d=box(q-vec2(0.,middle),vec2(.533,thick-middle),.006);
	float shadow=box(q-vec2(.012,middle+.022),vec2(.533,thick-middle),.005);
	base*=.37+.63*smoothstep(-.011,.052,shadow);
	float rag=d+stipple*.002;
	vec2 uv=q*vec2(1.,1.5)+.5;
	if(rag<.002) {
		float age=fibre(q*vec2(4.4,6.8))-.5;
		vec3 stock=old?vec3(.884,.807,.669):vec3(.957,.932,.856);
		stock+=age*vec3(.07,.08,.096)+stipple*.072+lint*.057;
		stock-=vec3(.11,.19,.28)*smoothstep(-.028,.002,d);
		stock+=line(d,-.003,.002)*.085;
		float gate=box(q,vec2(.5,.333333),.0025);
		if(gate<.002) {
			vec3 silver;
			if(old) {
				silver=archive(uv,lint+stipple);
				float scratch=hash(floor(uv*vec2(683.,13.4)));
				float fleck=hash(floor(uv*vec2(537.,381.)));
				silver+=.09*smoothstep(.9991,1.,scratch)+.22*smoothstep(.9976,1.,fleck);
				silver+=line(uv.x,.142,.0012)*.066*smoothstep(.52,.63,uv.y);
			} else {
				silver=textureLod(city,q*1.188/shape+.5,.0).rgb;
				float bath=smoothstep(.0,.84,shutter.z-.17*uv.y+.076*age);
				vec3 tint=vec3(.52,.36,.25);
				silver=mix(stock,mix(tint,silver,smoothstep(.07,.91,bath)),bath);
				silver+=.013*lint;
			}
			stock=mix(stock,silver,1.-smoothstep(-.0012,.0012,gate));
		}
		float glaze=1.-smoothstep(.0,.33,abs(q.x+.34*q.y+.426));
		stock+=vec3(.037,.041,.046)*glaze;
		base=mix(base,stock,1.-smoothstep(-.001,.001,rag));
	}
	if(old && mode==2) {
		float lip=.431+.269*shutter.w+.16*smoothstep(.937,1.,shutter.w);
		float band=box(q-vec2(.0,lip+.126),vec2(.553,.126),.012);
		float edge=q.y-lip;
		vec3 cover=vec3(.213,.254,.243)+lint*.026+stipple*.036;
		cover+=line(edge,.003,.003)*.185+line(edge,.022,.0014)*.095;
		float tab=box(q-vec2(0.,lip+.073),vec2(.097,.045),.009);
		cover=mix(cover,vec3(.659,.446,.223)+lint*.071,1.-smoothstep(-.002,.0,tab));
		float v=abs(edge-.087+abs(q.x)*.71);
		cover+=line(v,.0,.004)*.441*step(abs(q.x),.034);
		base*=.69+.31*smoothstep(.0,.021,band);
		base=mix(base,cover,1.-smoothstep(-.001,.001,band));
	}
	return base;
}
void fragment() {
	vec2 p=(SCREEN_UV-.5)*shape;
	float grain=hash(FRAGCOORD.xy)-.5;
	float d=box(p,vec2(.594,.396),.041);
	vec3 rgb;
	if(d<=0.) {
		rgb=lens_view(p,grain);
		rgb*=.7+.3*smoothstep(.0,.016,-d);
		// Two travelling curtains briefly black the gate during exposure.
		if(shutter.x>=0.) {
			float first=smoothstep(.0,.081,shutter.x);
			float second=smoothstep(.146,.282,shutter.x);
			float at=p.y/.792+.5;
			rgb=mix(rgb,vec3(.019),step(at,first)*step(second,at));
		}
		rgb*=1.-line(catch,.48,.082)*.29;
	} else {
		rgb=housing(p,d,grain);
	}
	rgb*=1.-.81*shutter.y;
	rgb=paper(rgb,paper_space(p,card),true);
	if(shutter.x>=0.)rgb=paper(rgb,paper_space(p,fresh),false);
	COLOR=vec4(clamp(rgb,vec3(0.),vec3(1.)),1.);
}
