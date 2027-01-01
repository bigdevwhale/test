shader_type spatial;
render_mode cull_disabled;
#define FOLK_HAIR
#include "res://game/sh/walker_figure.gdshaderinc"

float strand_grain(vec2 p) {
	return fract(52.9829*fract(dot(p,vec2(.06711,.00584))));
}

// Broad locks and finer, less regular fibres follow the cut continuously
// across atlas islands. The longitudinal coordinate stretches the noise
// along the hair, so the colour stays with a strand in motion.
float strand_field(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 v=vec4(.0,.1031,.11369,.21679)+dot(i,vec2(.1031,.11369));
	v=fract(v);
	v*=v+33.33;
	v=fract(v*(v+v));
	return mix(mix(v.x,v.y,f.x),mix(v.z,v.w,f.x),f.y)-.5;
}

vec2 comb_chart(vec3 q,float cut,float id) {
	float across=atan(q.x,q.z)*96.;
	float along=q.y;
	float side=q.x<.0?-1.:1.;
	if(cut==13. || cut==9.) {
		// Brushed back toward the tie. Continue down the free tail.
		float wrap=atan(q.x,q.y+24.)*88.;
		float base=smoothstep(-122.,-91.,q.z);
		if(cut==9.) base=1.;
		across=mix(q.x+.162*q.y,wrap+side*.12*q.z,base);
		along=mix(q.y,q.z,base);
	} else if(cut<=8.) {
		float roll=atan(q.y,q.z)*91.;
		float sweep=sin(3.1*id+.71);
		float top=smoothstep(37.,94.,q.y);
		across=mix(across-side*.39*q.y,q.x+.23*sweep*(roll-132.),top);
		along=mix(along,roll,top);
	} else {
		// A slight curl at the ends and a counter-curve around the crown.
		float wave=sin(.029*q.y+.033*across+2.7*id);
		across+=.056*q.y+6.6*wave+.91*sin(.064*q.y+.062*across);
		if(cut==12.) {
			// Keep the fibres longitudinal at the rolled inner edge.
			float front=smoothstep(18.,53.,q.z);
			across=mix(across,q.x+.076*q.y+.14*side*(68.-q.z),front);
		}
	}
	return vec2(across+2.9*sin(along*.023+across*.042+id),along);
}

// Subdivide a thin ribbon optically. Neighbouring filaments share
// the guide curve but sway, spread and finish at different heights.
// Integrate the coverage of unresolved threads before the cutout test.
float fine_bundle(vec2 uv,float seed) {
	float spread=.72+.27*uv.y;
	float u=(uv.x-.5)/spread;
	float phase=(u+.5)*5.7+seed*4.2+.65*sin(uv.y*4.6+seed*19.4);
	float pixel=clamp(fwidth(phase),.036,1.4);
	float strand=floor(phase);
	float lean=fract(7.23*fract(strand*.39+seed));
	float centre=.5+.24*sin(uv.y*(3.7+lean*3.1)+strand*8.15+seed*13.);
	float gap=abs(fract(phase)-centre);
	float radius=(.084+.103*lean)*(.97-.39*uv.y);
	float line=1.-smoothstep(max(.0,radius-.46*pixel),radius+.46*pixel,gap);
	line*=min(1.,(radius*3.3)/pixel);
	line=mix(line,2.*radius,smoothstep(.72,1.39,pixel));
	float root=smoothstep(.012,.22,uv.y);
	float tip=1.-smoothstep(.539+.177*lean,.727+.212*lean,uv.y);
	return line*root*tip*(1.-smoothstep(.31,.52,abs(u)));
}

// The cross-section of a larger lock contains a dense core, a handful
// of exposed edge fibres, and several ends of slightly different lengths.
// Coverage broadens only as far as the projected footprint of a strand.
float section(vec2 uv,float seed,bool delicate) {
	float y=uv.y;
	float shift=sin(5.1*y+seed*24.)*.036+.014*sin(11.*y-.73*seed);
	float u=uv.x+shift;
	float pitch=delicate?4.7:8.6;
	vec2 st=vec2(u*pitch+137.*seed,1.81*y);
	float noise=strand_field(st);
	float split=strand_field(vec2(st.x*2.39+noise,2.18*y-seed*3.4));
	float pixel=fwidth(st.x);
	float resolve=1.-smoothstep(.72,2.91,pixel);
	float field=(noise+.56*split)*resolve;
	float edge=abs(u-.5)+.113*field;
	float width=mix(delicate?.093:.178,.032,smoothstep(.63,1.03,y));
	float bed=1.-smoothstep(width,.448,edge);
	float end=1.-smoothstep(.624+.27*field,1.038+.14*field,y);
	float hairs=fine_bundle(uv,seed);
	float fine=sin((u*pitch*2.39+noise*1.23+split*.57+seed*3.1)*6.283185);
	float breakup=smoothstep(.08,.31,y)*(1.-smoothstep(.72,.93,y));
	float opacity=bed*(delicate?.343:.56)*(.937+1.16*field+.217*resolve*fine)+.56*hairs;
	return opacity*end*smoothstep(.056,.241,y)*(.77+.24*breakup);
}

varying vec3 fibre;
varying float skin_gloss;
void fragment() {
	vec4 t=texture(cloths,vec3(UV,cloth.x));
	float dist=length(VERTEX);
	float mip=max(0.,log2(max(.001,max(fwidth(UV.x),fwidth(UV.y))*1024.*.62)));
	// The close level has physical flyaways rooted on the original cards.
	// Their UVs run along one tapering lock, independent of atlas layout.
	bool flyaway=plain.r>.98;
	bool veil=flyaway && plain.b>.2 && plain.b<.49;
	bool lock=flyaway && plain.b>.5;
	bool fringe=lock && plain.b<.8;
	bool shaped=lock && plain.b>.8 && plain.b<.97;
	bool sprig=shaped && plain.b>.86 && plain.b<.91;
	float a=t.a*(1.+min(mip,4.)*.152);
	float part=UV.x+.052*sin(8.*UV.y+plain.g*14.);
	float split=sin(31.*part+2.7*UV.y+plain.g*35.);
	if (flyaway) {
		a=(1.-smoothstep(.13,.5,abs(part-.5)))*(.73+.32*split);
		a*=lock?1.-smoothstep(4.5,8.85,dist):1.-smoothstep(2.6,6.8,dist);
		if(shaped) {
			a=section(UV,plain.g,sprig)*(1.-smoothstep(5.7,9.3,dist));
		} else if (veil) {
			a=1.04*fine_bundle(UV,plain.g)*(1.-smoothstep(2.4,5.6,dist));
		} else if (fringe) {
			// A solid core opens into thin, staggered ends. Taper with
			// coverage as well as geometry to avoid a sawtooth fringe.
			float fibres=strand_field(vec2(part*15.+plain.g*167.,UV.y*1.73));
			a=(1.-smoothstep(.08,.52,abs(part-.5)))*(.78+.26*fibres);
			a*=smoothstep(.02,.20,UV.y)*(1.-smoothstep(.38,.99,UV.y+.24*fibres+.06*split));
			a*=.92+.38*fine_bundle(UV,plain.g);
			a*=1.-smoothstep(5.1,9.3,dist);
		} else if (lock) a*=smoothstep(.06,.32,UV.y+.071*split);
	}
	bool shadow=abs(PROJECTION_MATRIX[3].w)>.001;
	float dither=fract(strand_grain(FRAGCOORD.xy)+foliage_phase+plain.g);
	float threshold=shadow?.46:veil?.211+.126*dither:
		sprig?.148+.194*dither:fringe?.24+.28*dither:.332+.219*(dither-.5);
	vec3 q=garment.xyz*1000.;
	float member=floor(round(garment.w)/16.);
	float ends=.0;
	if(member==27. && !flyaway) {
		// Split the last centimetre of the bob into tapered, overlapping
		// tips. The edge follows the jaw rather than the atlas boundary.
		ends=smoothstep(25.,69.,q.z)*smoothstep(34.,107.,-q.y);
		float wisps=abs(q.x)+.132*q.y+.083*q.z;
		float feather=strand_field(vec2(wisps*.49,.021*q.y));
		float jaw=67.-10.*smoothstep(56.,131.,-q.y);
		float tip=min(abs(q.x)-jaw,q.y+131.);
		a*=mix(1.,smoothstep(-2.,4.,tip+11.*feather),ends);
	}
	if(cloth.x==12. && !flyaway && (member==6. || member==18.)) {
		// Shorter tips and varying lengths break up the final centimetres
		// of the dense backing. The separate locks continue beyond it.
		float end_depth=member==6.?616.:537.;
		if(-q.y>end_depth-48.) {
			float shaft_axis=q.x+1.93*sin(.037*q.y+.061*q.x);
			float notch=strand_field(vec2(.127*shaft_axis,.016*q.y));
			float tips=strand_field(vec2(.611*shaft_axis,.021*q.y));
			float last=end_depth-9.+21.*notch+14.*tips;
			a*=1.-smoothstep(last-16.,last+4.,-q.y);
		}
	}
	if(cloth.x==13. && (member==5. || member==17. || member==22.)) {
		// The tail comes forward over the shoulder. Drop the flyaways that
		// were left hanging where it used to be, and even out its last tips.
		if(flyaway && !(plain.b>.913 && plain.b<.954))
			a*=1.-smoothstep(68.,82.,-q.z)*smoothstep(8.,24.,-q.y);
		else if(!flyaway) {
			float last=member==5.?212.:member==17.?172.:238.;
			a*=1.-smoothstep(last-16.,last,-q.y+14.*strand_field(vec2(.31*q.x,.02*q.y)));
		}
	}
	vec2 flow=comb_chart(q,cloth.x,member);
	if(shaped) {
		float offset=sin(UV.y*5.1+plain.g*24.)*.036+.014*sin(11.*UV.y-.73*plain.g);
		flow=vec2((UV.x+offset)*(sprig?3.9:8.4)+1617.*plain.g,151.*UV.y+74.*plain.g);
	}
	vec3 dir=dFdy(VERTEX)*dFdx(UV.x)-dFdx(VERTEX)*dFdy(UV.x);
	float pixel=fwidth(flow.x);
	if (a<threshold || (shadow && veil)) discard;
	// The shell and some comb cards have opposite triangle winding. Their
	// stored normals all point away from the head, also on the reverse side.
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	// Above the forehead the inside of the cap can face the camera. It is in
	// the shade of the hair itself and must not catch the light behind it.
	float inside=flyaway?.0:smoothstep(.04,.30,-dot(n,VIEW))*smoothstep(-20.,12.,q.z)*smoothstep(12.,34.,q.y);
	if(inside>.5) n=-n;
	float near=1.-smoothstep(4.,12.,dist);
	// The underside of the long cut uses narrow, cross-grain UV strips.
	// Let the continuous comb take over where these turn towards the face.
	float cheek=cloth.x==12.?smoothstep(3.,41.,q.z):.0;
	if(!flyaway) n=bumped(n,VERTEX,UV,(t.gb-.5)*2.,.308*near*(1.-cheek));
	// Shape the same locks in the silhouette, the diffuse colour and
	// the direction of the highlight. The width of a whole clump is
	// still resolved at a few metres when the fibres no longer are.
	vec3 sweep=hair_direction-n*dot(hair_direction,n);
	vec3 strand=dir*inversesqrt(max(1.e-18,dot(dir,dir)));
	vec3 comb=sweep+strand*sign(dot(strand,sweep))*(shaped?3.7:flyaway?.62:.095);
	fibre=comb*inversesqrt(max(1.e-15,dot(comb,comb)));
	float ao=max(.52+.3*ends,COLOR.r);
	if(shaped) ao=mix(.89,ao,.37);
	float freq=1.-smoothstep(.29,1.22,pixel);
	float separation=1.-smoothstep(1.7,5.6,pixel);
	float coarse=1.-smoothstep(4.8,13.4,pixel);
	float id=round(garment.w);
	bool short_cut=cloth.x<10.;
	float drift=strand_field(flow*vec2(.036,.0087)+member*.763);
	float width=flow.x+drift*4.6+.78*sin(.034*flow.y+member);
	float arc=strand_field(vec2(width*.082,flow.y*.0063+member*7.));
	float ridge=strand_field(vec2((width+arc*2.7)*.169,flow.y*.011+member));
	width+=1.17*ridge+.51*arc;
	float strand_value=strand_field(vec2(width*.57,flow.y*.021));
	float fine=strand_field(vec2((width+.32*strand_value)*2.34,flow.y*.046));
	float grain=.59*strand_value+.54*fine*freq;
	float pigment=cloth.x==10. || cloth.x==13. || cloth.x==7.?.65:.71;
	float intensity=.922+pigment*(t.r-.5)*(1.-.94*cheek);
	if (flyaway) {
		intensity=.86+.20*plain.g+.07*UV.y;
		if (lock) {
			float streak=strand_field(vec2(part*21.+plain.g*6.,UV.y*2.7));
			float fleck=1.-smoothstep(.029,.11,fwidth(UV.x));
			intensity=.815+.14*plain.g+.045*split+.42*fleck*streak+.07*UV.y;
			if(fringe) intensity*=.84+.19*sin(3.14159*UV.x)+.21*streak;
			if(shaped) {
				// Bundles alternate between a shaded valley and a lit ridge.
				// A strip carries one tone right through to its tips.
				intensity=.845+.115*plain.g+.07*UV.y+.055*sin(UV.x*PI);
				intensity+=.54*fleck*streak+.082*split;
			} else n=normalize(n+(fringe?.39:.53)*(UV.x-.5)*cross(fibre,n));
		}
	}
	float grouping=near*coarse;
	float patina=.30*drift+.30*arc+.19*ridge;
	float depth=patina*grouping+(shaped?1.37:flyaway?.77:1.17)*near*grain*separation;
	if(!flyaway && cloth.x>=10.) {
		// Over the brow the backing shows between the separate locks. Even
		// stripes on it gave the fringe away as one flat, corrugated card.
		depth*=1.-.62*smoothstep(4.,34.,q.z)*smoothstep(4.,26.,q.y);
	}
	intensity*=exp2(1.33*clamp(depth,-1.37,1.19));
	intensity=mix(intensity,max(.922,intensity),ends*.68);
	// Broad ribbons have a shallow, rounded top. A root is slightly
	// tucked under its neighbour, so the sheen breaks up over the crown.
	float curl=(.15*ridge+.17*arc+.34*strand_value*separation)*grouping;
	vec3 lateral=cross(fibre,n);
	n=normalize(n+curl*lateral);
	fibre=normalize(fibre+lateral*(.24*drift+.18*arc)*grouping+vec3(.00001));
	float edge=1.-clamp(dot(n,VIEW),0.,1.);
	float roots=1.-smoothstep(17.,85.,abs(q.x));
	float canopy=smoothstep(29.,92.,q.y);
	float temple=smoothstep(43.,74.,abs(q.x))*(1.-smoothstep(9.,59.,q.y));
	temple*=smoothstep(-52.,9.,q.z)*(1.-smoothstep(69.,101.,q.z));
	float taper=1.-.11*temple;
	float underside=1.-smoothstep(-76.,18.,q.y);
	intensity*=taper-.185*roots*canopy-(short_cut?.16:.085)*underside;
	// Unbleached roots, sun-struck ends and isolated silver strands.
	float fair=smoothstep(.018,.138,dot(tint,vec3(.28,.61,.11)));
	float silver=member==4. || member==9. || member==14. || member==21.?1.:.0;
	float salt=smoothstep(.0,.68,sin(id*2.17))*float(member==2. || member==13. || member==10.);
	float pale=smoothstep(.098,.39,strand_value+.71*ridge+.28*fine*freq);
	float stripe=max(.39*salt*temple,silver*.79)*near*(.13+.39*pale);
	vec3 hue=mix(tint,vec3(dot(tint,vec3(.3,.58,.12))),.049);
	hue*=mix(vec3(.82,.78,.81),vec3(1.15,1.061,.955),smoothstep(.17,1.43,intensity));
	hue*=1.-.161*fair-.182*silver;
	hue+=vec3(.013,.009,.007)*(1.-fair)*(.29+.71*smoothstep(.23,1.59,intensity));
	hue=mix(hue,max(hue,vec3(.247,.219,.194)),stripe*.59);
	// The sky is a broad, pale source. Its band travels across the cut
	// with the head, also on the side in the sun's shadow.
	vec3 sky=normalize(VIEW_MATRIX[1].xyz+.61*VIEW);
	float tangent=dot(fibre,sky);
	float bounce=exp2(-7.3*(tangent+.073)*(tangent+.073));
	float exposed=.72+.28*dot(n,VIEW_MATRIX[1].xyz);
	hue+=min(vec3(.006,.006,.008),hue*.22)*exposed*bounce*(.5+.81*ao)*(.78+.36*arc);
	skin_gloss=clamp(intensity*.91,.15,1.47)*(.77+.23*freq)*(shaped?.86:lock?.58:.85);
	// A white sheen turns the lit fringe of dark hair ashen beside its sides.
	skin_gloss*=mix(.42,1.,smoothstep(.02,.16,dot(tint,vec3(.28,.61,.11))));
	NORMAL=n;
	// Cards and added locks carry different baked occlusion. Even it out
	// in the dye, or a fringe reads as a patch of another colour.
	ALBEDO=(hue+vec3(.0033,.0021,.0014))*max(.13,intensity)*(.29+.81*mix(ao,.84,.62))*(1.+.16*edge*edge);
	// In the short cuts, the barber's taper reveals a little scalp
	// towards the ear and the nape. Use the same complexion and dye
	// as this face. Isolated darker shafts remain in the transition.
	if(short_cut && member!=4. && member!=14. && member!=26. && near>.0) {
		float phi=abs(atan(q.x,q.z));
		float ear=smoothstep(1.09,1.67,phi)*(1.-smoothstep(1.68,2.14,phi));
		float neck=smoothstep(1.7,2.16,phi);
		float cutline=mix(21.,-18.,smoothstep(.849,1.16,phi))+15.*ear-64.*neck;
		float bristle=strand_field(vec2(phi*141.,q.y*.331)+id);
		float down=q.y-cutline+6.4*arc+3.1*bristle;
		float wave=sin(.067*q.x+.036*q.z+member);
		down+=3.8*wave+5.7*ridge;
		float clipper=member==16. || member==1. || member==12.?.758:
			member==0. || member==3. || member==15. || member==24.?.582:.308;
		float fade=1.-smoothstep(-5.,26.+18.*clipper+6.*ear-2.*neck,down);
		fade*=near*smoothstep(.86,1.12,phi)*clipper*(1.-.152*neck);
		if(fade>.002) {
			float atlas=member==11. || member==16.?.0:member==12.?3.:
				member==13.?2.:member==15.?1.:member==23.?11.:member==24.?12.:member;
			vec3 scalp=textureLod(skins,vec3(.88,.88,atlas),2.).rgb*
				textureLod(fabric,vec2(.5/16.,(id+.5)*dyes),.0).rgb;
			float flecks=clamp(.65+.38*strand_value-.59*bristle,.27,.87);
			float bare=fade*flecks*(flyaway?.785:1.);
			ALBEDO=mix(ALBEDO,scalp*vec3(.897,.85,.86),bare);
			skin_gloss*=1.-.86*fade;
		}
	}
	ALBEDO*=1.-.55*inside;
	skin_gloss*=1.-inside;
	ROUGHNESS=.528+.141*(1.-clamp(intensity*.62,.0,1.));
	SPECULAR=.133;
	RADIANCE=vec4(0.,0.,0.,.89);
	BACKLIGHT=hue*.171;
	AO=mix(ao,.86,.45);
	AO_LIGHT_AFFECT=.34;
}

// Longitudinal sheen on a bundle of hair, with a warmer, broader secondary
// reflection. Both lobes turn with the original strands and use real shadows.
void light() {
	float nl=dot(NORMAL,LIGHT);
	vec3 lamp=LIGHT_COLOR*(ATTENUATION/PI);
	// Light scatters through a head of hair, so the terminator is broad.
	DIFFUSE_LIGHT+=lamp*(max(.0,nl+.34)*.667+.11*max(.0,-nl));
	vec3 h=normalize(LIGHT+VIEW);
	float tangent=dot(h,fibre);
	float nh=max(.0,dot(NORMAL,h));
	float sheen=exp2(-38.*(tangent-.054)*(tangent-.054))*.045;
	float low=exp2(-11.*(tangent+.181)*(tangent+.181))*.021;
	float side=1.-abs(dot(NORMAL,VIEW));
	float across=.28+.72*nh*nh;
	float open=.42+.42*nl+.29*side*side;
	SPECULAR_LIGHT+=lamp*skin_gloss*open*across*(vec3(.89,.936,.962)*sheen+vec3(1.,.763,.573)*low);
}
