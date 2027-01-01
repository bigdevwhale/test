shader_type spatial;
render_mode cull_disabled;
#include "res://game/sh/walker_figure.gdshaderinc"
global uniform vec4 daylight_sun;
global uniform float night;

// The skin atlas has the forehead on the left and the chin on the right.
// All twenty-eight heads share this layout, including eyebrows and lip edges.
float fine_hash(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

// Stable, band-limited pigmentation in the bind-space skin atlas. Layer
// scales are separated so small marks disappear before broad undertones.
float pigment_field(vec2 p) {
	vec2 cell=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	float a=mix(fine_hash(cell),fine_hash(cell+vec2(1.,0.)),t.x);
	float b=mix(fine_hash(cell+vec2(0.,1.)),fine_hash(cell+vec2(1.)),t.x);
	return mix(a,b,t.y)-.5;
}

// Skin receives the red part of a grazing light over a wider angle than
// green or blue. Carry this per-pixel response to the actual light pass.
varying float scatter;
varying vec4 dermis; // Broad normal and light through thin tissue.
varying float gloss;

float spot(vec2 p,vec2 centre,vec2 radius) {
	vec2 q=(p-centre)/radius;
	return exp2(-1.4427*dot(q,q));
}

// The same head can wear different outfits. Keep the brow arch, fullness,
// eyelid fold and lip tone tied to the resident across all three seasons.
vec4 face_traits(float id) {
	vec4 member=fract((floor(id/16.)+1.)*vec4(.38197,.65913,.75488,.56984)+vec4(.43,.58,.11,.08));
	vec4 person=fract((id+1.)*vec4(.2681,.4132,.1749,.7177));
	return 2.*mix(member,person,.38)-1.;
}

float brow_strokes(vec3 uv,float maturity,float coverage,float pixel,vec4 traits,float subject) {
	float across=abs(uv.y-.49962);
	float mask=(1.-smoothstep(.015,.028,abs(uv.x-.281)))*(1.-smoothstep(.085,.104,across));
	if (mask<.001) return coverage;
	float side=sign(uv.y-.49962);
	float start=.016+.0036*traits.y;
	float along=(across-start)/(.067+.0048*traits.x);
	float u=clamp(along,.0,1.);
	float peak=(u-.56-.095*traits.y)/.29;
	float arch=exp2(-1.54*peak*peak);
	float taper=smoothstep(.61,.97,u);
	float bend=traits.y*(traits.y<.0?.0035:.0049);
	float rise=.0021*traits.x+bend*arch-.0032*traits.x*taper;
	rise+=.0012*side*traits.w*(.20+.80*arch);
	// Two atlas masks have a particularly steep inner corner. Relax it
	// before varying the arch, so a neutral face needn't look angry.
	float steep=(uv.z==0. || uv.z==11.)?1.:.0;
	rise+=steep*(.0049*(1.-smoothstep(.0,.54,u))-.00135*arch);
	if (uv.z==3.) rise+=.00156*arch;
	if (uv.z==4.) rise+=.0041*(1.-smoothstep(.05,.46,u))-.0026*arch;
	if (uv.z==0.) rise+=.0023*traits.z*(1.-u)-.0047*traits.w*arch;
	float young=1.-smoothstep(.23,.41,maturity);
	rise*=1.-.33*young;
	// Remap just the brow mask in the skin atlas. The colour and the
	// animated lid underneath it keep their own coordinates.
	float slope=.283-.005*arch+.0017*taper;
	// Respect the natural variation of the source arches, but the
	// thinnest ones need a few shorter hairs underneath the outer ends.
	float narrow=uv.z==1. || uv.z==4. || uv.z==5. || uv.z==8. || uv.z==10. || uv.z==12.?1.:.0;
	float full=uv.z==2. || uv.z==3. || uv.z==0.?1.:.0;
	// High inner corners in several atlas layers read as a frown at
	// rest. Save that rotation for a real contraction of the corrugator.
	rise=mix(rise,rise*.51+.0033*(1.-smoothstep(.0,.56,u))-.0011*arch,narrow);
	if(uv.z==5.) rise+=.00119*arch;
	// In the swept men's cuts and the two youngest layers the atlas
	// plants the inner hairs below the brow ridge. Use a softer resting
	// arc and leave the larger medial dip to the animated contraction.
	bool relaxed=uv.z==1. || uv.z==11. || uv.z==12.;
	if(relaxed) {
		float nose=1.-smoothstep(.067,.576,u);
		float lift=.00874*nose-.00307*arch+.00071*side*traits.w;
		if(uv.z==11.) lift+=.00086*nose;
		rise=mix(rise,lift+.00114*traits.y*arch,.91);
	}
	float thickness=1.027+.21*traits.z-.096*taper+.29*narrow-.138*full;
	if (uv.z==3.) thickness*=.91;
	// Thin the coarse medial ends on the lowest brow ridge. Sample
	// the same attenuated profile for the roots of the individual hairs.
	if (subject==2.) {
		thickness*=.782+.077*arch;
		rise+=.0031*(1.-smoothstep(.0,.63,u));
	}
	if (relaxed) thickness*=1.108-.078*taper;
	// Finer brows on the women and, softer still, on the children.
	bool fine_brow=subject==5. || subject==6. || subject==7. || subject==8. || (subject>16. && subject<21.) || subject==22.;
	if (fine_brow) thickness*=.83;
	if (subject>23.) thickness*=.74;
	float src=slope+(uv.x+rise-slope)/thickness;
	float mip=max(.0,log2(max(.001,pixel*1010.)));
	float alpha=textureLod(skins,vec3(src,.49962+side*(.016+.067*along),uv.z),mip).a;
	float v=(src-slope)*104.;
	float sweep=58.*u+v*(1.4+7.7*u)+.72*sin(16.*u+v+traits.x);
	float grain=pigment_field(vec2(sweep*1.54,v*1.64+side*2.7));
	// Individual shafts start upright at the nose and turn outwards.
	float strays=sin(5.1*sweep+grain*2.7+.61*sin(8.54*u+3.45*v));
	float strands=smoothstep(.22,.91,strays)-.29;
	float strand=(1.01*grain+.40*strands+.10*sin(3.21*sweep))*(1.-smoothstep(.00058,.00182,pixel));
	float ends=smoothstep(-.061,.12,along)*(1.-smoothstep(.79,1.08,along));
	float density=1.23+.19*traits.z+.24*ends+.26*smoothstep(.70,.95,maturity)-.13*young-.074*steep;
	density*=1.+.175*narrow-.149*full;
	if (fine_brow) density*=.86;
	if (subject>23.) density*=.62;
	if (relaxed) density*=.853+.095*smoothstep(.22,.62,u);
	// Wisps lift away from the straight inner border of the atlas.
	float fringe=1.-smoothstep(.078,.37,u);
	density*=1.-fringe*(.29-.21*strand);
	density+=.083*sin(u*13.+traits.w)*ends;
	float tips=.24+.76*smoothstep(-.03,.22,along);
	tips*=1.-.32*smoothstep(.74,1.08,along);
	float root=exp2(-2.87*v*v)*ends;
	float raw=alpha*(density+strand)*tips+root*(.047+.066*narrow);
	raw+=.065*max(.0,strand+.23)*root;
	raw*=.84+.31*smoothstep(.096,.409,alpha);
	if (subject==2.) raw*=.57+.173*smoothstep(.12,.43,u);
	float brow=min(raw,.54)+.40*(1.-exp2(-4.1*max(.0,raw-.54)));
	return mix(coverage,brow,mask*(1.-smoothstep(.006,.021,pixel)));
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
	float variant=mod(round(dna)*7.+floor(round(dna)/16.)*3.,6.);
	if(variant<1.) return vec3(.069,.046,.032);
	if(variant<2.) return vec3(.055,.058,.065);
	if(variant<3.) return vec3(.16,.075,.038);
	if(variant<4.) return vec3(.10,.063,.046);
	if(variant<5.) return vec3(.054,.044,.042);
	return vec3(.087,.077,.069);
}

#include "res://game/sh/walker_textile.gdshaderinc"
#include "res://game/sh/walker_layers.gdshaderinc"
varying float nap;

void fragment() {
	nap=.0;
	scatter=.0;
	dermis=vec4(.0);
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float slot=cloth.y;
	float cut=round(COLOR.g*8.);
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
			if (slot==6. || (slot==2. && plain.b>.5))
				distant_cloth(c,second,garment,eye_chart,slot==6.);
			if (slot==2. && cut>.5) {
				vec3 dye=wardrobe_colour(round(garment.w),cut,tint);
				c=dye*plain.r*2.;
			}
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
		float pursed=max(.0,-skin_motion.x);
		float side=smoothstep(.009,.024,x+.006*pursed);
		// Distinct widths and slight offsets in the cutting edge. Retain
		// one contiguous depth surface so the mouth never opens a seam.
		float tooth=min(x,.0081)/.0081+max(.0,x-.0081)/.00656;
		float crown=abs(fract(tooth)-.5);
		float groove=smoothstep(.36,.507,crown)*(1.-smoothstep(.00064,.0027,pixel));
		float bite=y+.00234-.00173*side-.00056*groove;
		bite+=.00013*sign(garment.x)-.00025*smoothstep(.0078,.0091,x);
		// A rounded vowel shades the upper incisors. The narrower
		// opening for a sibilant exposes the cutting edge again.
		bite+=.00036*skin_motion.y-.00141*pursed;
		float edge_lit=smoothstep(-pixel*.82,pixel*.82,bite);
		float enamel=edge_lit*(1.-smoothstep(.012,.022,x+.004*pursed));
		enamel*=smoothstep(.071,.274,articulation+.14*skin_motion.y);
		enamel*=1.-.73*pursed-.18*skin_motion.w;
		vec3 ivory=vec3(.342,.294,.232)*(.94-.41*groove-.56*side);
		ivory*=1.-.39*smoothstep(-.0022,.0027,y);
		float tongue=(1.-side)*(1.-smoothstep(-.0089,-.0056,y+.00251*skin_motion.y));
		vec3 inside=vec3(.028,.004,.006)+vec3(.131,.024,.025)*tongue;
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
		float scalp=smoothstep(.081,.93,plain.r+(.42-lum)*2.65*plain.r*(1.-plain.r));
		float maturity=plain.b;
		float symmetry=abs(UV.y-.49962);
		vec2 chart=vec2(symmetry,UV.x);
		float face=(1.-smoothstep(.505,.539,UV.x))*(1.-smoothstep(.19,.28,symmetry));
		float senior=smoothstep(.68,.92,maturity);
		float child=1.-smoothstep(.23,.41,maturity);
		// Interpolation can put a whole-number ID just below a multiple
		// of 16. Round first so neighbouring pixels use the same skin.
		float resident=round(garment.w);
		float member_id=floor(resident/16.);
		float seed=fine_hash(vec2(floor(resident/16.),3.75));
		float variation=fine_hash(vec2(resident,7.21));
		vec4 traits=face_traits(resident);
		float brow=brow_strokes(uv,maturity,t.a,pixel,traits,member_id);
		// A shallow central peak, recessed temples, and short hairs in
		// front of the solid cards break up the smooth band at the roots.
		float border=UV.x;
		float grain=.0;
		if (UV.x<.245 && symmetry<.19) {
			float peak=1.-smoothstep(.0,.049,symmetry);
			float temple=smoothstep(.04,.081,symmetry)*(1.-smoothstep(.081,.128,symmetry));
			float line=(UV.y-.5)+(.15+.54*traits.x+1.6*(UV.y-.5))*(UV.x-.211);
			border+=temple*(.0038+.0047*seed)-peak*(.0017+.0031*traits.x)+.002*traits.y;
			float fade=1.-smoothstep(.00057,.0032,pixel);
			float clump=pigment_field(vec2(line*217.+seed*134.,UV.x*32.));
			float comb=line+.00183*pigment_field(vec2(line*557.,UV.x*43.));
			float threads=sin(3820.*comb+1.62*clump+cos(UV.x*125.));
			threads+=.71*sin(5110.*comb+3.*clump+UV.x*58.);
			grain=(.0094*clump+.00257*fade*threads)*close;
			border+=grain;
		}
		// In the source the old fringe baked its shadow into the scalp
		// mask, down to the cheeks. Only keep roots at the hairline.
		float scalp_edge=mix(.232,.295,smoothstep(.069,.129,symmetry))+.046*smoothstep(.112,.147,symmetry);
		float cheek=smoothstep(scalp_edge-.006,scalp_edge+.028,UV.x)*(1.-smoothstep(.126,.171,symmetry));
		scalp*=1.-cheek*(1.-smoothstep(.466,.526,UV.x));
		// The root line is independent of the free fringe. Sink the
		// shadow into the forehead and taper the fine growth at each temple.
		float line=.211;
		if(cloth.x==1. || cloth.x==11.) line=.226;
		if(cloth.x==5. || cloth.x==13.) line=.228;
		if(cloth.x==2. || cloth.x==3.) line=.209;
		float temple=smoothstep(.058,.125,symmetry);
		// Combed-back hair starts higher, with a rounded line at the temples.
		bool combed=member_id==5. || member_id==17. || member_id==22. || member_id==25.;
		if(combed) line-=(member_id==22.?.021:.026)*close;
		line+=.037*temple+.0023*traits.x;
		float cover_line=1.-smoothstep(.101,.166,symmetry);
		float crown=(1.-smoothstep(line-.012,line+.012,border))*cover_line;
		float fringe_shadow=(1.-smoothstep(line-.003,line+.026,border))*cover_line;
		if(border<line+.024 && border>line-.021 && symmetry<.149) {
			float side=sign(UV.y-.5);
			float comb=UV.y+(.52*traits.x+side*.37)*(UV.x-line)+.18*grain;
			float fibre=pigment_field(vec2(741.*comb,42.*UV.x));
			float root=1.-smoothstep(line-.003,line+.014,border+.011*fibre);
			float wisps=smoothstep(.12,.48,fibre)*root*(1.-smoothstep(.0012,.0038,pixel));
			crown=max(crown,cover_line*wisps*.63);
		}
		float hair=max(brow,max(scalp*.97,crown*.96));
		float beard=plain.g;
		// Differentiate a clean shave, short growth and a trimmed beard.
		// The broad growth pattern comes from the source skin.
		if (beard>.001) {
			float length_scale=member_id==16.?2.35:(member_id==3.?1.71:(member_id==14.?1.66:1.));
			if (member_id==12. || member_id==13.) length_scale=1.22;
			if (member_id==2.) {
				// Fade the upper edge across each cheek. A day's stubble
				// shouldn't leave a straight, painted line at the jaw.
				float sideburn=smoothstep(.076,.124,symmetry);
				float fall=.427-.035*sideburn-.023*smoothstep(.025,.079,symmetry);
				length_scale*=.39+.22*smoothstep(fall-.024,fall+.053,UV.x);
			}
			beard=min(.985,beard*length_scale*(.73+.54*variation));
		}
		// Blend the two sides over the philtrum. The outer hairs sweep
		// below the arc of the upper lip and thin out towards the corners.
		if ((member_id==12. || member_id==13.) && UV.x>.346 && UV.x<.435 && symmetry<.052) {
			float hair_span=member_id==12.?.0346:.0408;
			float s=min(1.,symmetry/hair_span);
			float centre=1.-smoothstep(.0008,.0052,symmetry);
			float field=pigment_field(UV*vec2(446.,559.))*(1.-smoothstep(.0008,.0028,pixel));
			float wing=member_id==13.?1.:.0;
			float arc=.378+.015*s*s+.0020*field+.0010*centre+.0026*wing;
			float radius=.0124-.0026*wing-.0034*s*s-.0012*centre;
			float hair_edge=1.-smoothstep(radius*.42,radius+.0046,abs(UV.x-arc));
			float mass=(.93-.05*wing)*(1.-(.08+.06*wing)*centre)*hair_edge*(1.-smoothstep(.64,1.04,s));
			float mask=(1.-smoothstep(.030+.008*wing,.042+.008*wing,symmetry))*smoothstep(.350,.368,UV.x)
					*(1.-smoothstep(.408,.432,UV.x));
			beard=mix(beard,max(mass,beard*(.43-.16*wing)),mask);
		}
		float broad=max(.0,log2(max(.001,pixel*790.)));
		vec3 soft=textureLod(skins,uv,max(broad,2.36-.18*senior)).rgb;
		// The colour and the normal represent different scales. Keep pores
		// out of the paint, especially under temporal reconstruction.
		vec3 skin_colour=mix(soft,t.rgb,.601+.091*senior+.18*hair);
		float pore=.0;
		if (close>.001) {
			float px=.0009765625;
			float u=dot(texture(skins,uv+vec3(px,0.,0.)).rgb,vec3(.3,.55,.15))-lum;
			float v=dot(texture(skins,uv+vec3(0.,px,0.)).rgb,vec3(.3,.55,.15))-lum;
			pore=lum-dot(soft,vec3(.3,.55,.15));
			n=bumped(n,VERTEX,UV,vec2(-u,v)*(.592+.338*maturity)*close*(1.-hair),1.);
		}
		float moustache=.0;
		float depth=.0;
		float moisture=.0;
		float nose=.0;
		float lip=.0;
		float mouth=.0;
		float shine=.0;
		float valley=.0;
		float temple_fade=.0;
		float thin=.0;
		if (face>.001) {
			vec2 orbit=vec2((symmetry-.046)*51.,UV.x-.300);
			float brow_bone=spot(chart,vec2(.045,.274),vec2(.031,.011));
			float forehead=spot(chart,vec2(.0,.244),vec2(.095,.034));
			ao+=.43*forehead*(1.-ao);
			float socket=spot(chart,vec2(.046,.299),vec2(.025,.017));
			float lower_eye=spot(chart,vec2(.051,.315),vec2(.022,.0077));
			float apple=spot(chart,vec2(.068,.341),vec2(.035,.024));
			float chin=spot(chart,vec2(.0,.454),vec2(.033,.023));
			nose=spot(chart,vec2(.0,.352),vec2(.016,.017));
			// The alar rim turns down and out from the septum. Angle the
			// shadow along the fold so it stays on the underside in profile.
			vec2 nares=chart-vec2(.0107+.00084*traits.w,.3599+.0013*traits.y);
			nares.y-=.40*nares.x;
			float nostril=spot(nares,vec2(.0),vec2(.0056,.00347));
			float alar=spot(chart,vec2(.021,.355),vec2(.0031,.0076));
			float lids=1.-smoothstep(.76,1.14,abs(orbit.x));
			float arch=.2884+.0057*orbit.x*orbit.x-.0015*orbit.x;
			float crease_height=arch-.0023*traits.w-.00078*traits.x*orbit.x;
			float lower=.3077-.0043*orbit.x*orbit.x-.0014*orbit.x;
			float crease=stitched(UV.x,crease_height,.00123+.00043*maturity,pixel)*lids;
			crease*=.91+.48*traits.w+.23*maturity;
			float roll=stitched(UV.x,crease_height+.0026,.00193,pixel)*lids;
			float water=stitched(UV.x,lower,.00128,pixel)*lids;
			float lash=stitched(UV.x,arch+.0053,.00232,pixel)*lids;
			if (member_id==6.) lash*=.57;
			float detail=smoothstep(.34,.92,close);
			float corners=smoothstep(.005,.024,symmetry);
			float peaks=spot(vec2(symmetry,.0),vec2(.0076,.0),vec2(.0046,.01));
			float bow=.388+.0066*corners+(.0032+.0017*traits.x)*exp2(-symmetry*symmetry*38900.);
			bow-=peaks*(.00196+.00112*traits.z);
			float rim=.4254-.013*corners*corners+.0017*traits.y*(1.-corners);
			float width=1.-smoothstep(.017,.027,symmetry);
			lip=smoothstep(bow-.002,bow+.004,UV.x)*(1.-smoothstep(rim-.004,rim+.002,UV.x))*width;
			float lower_lip=spot(chart,vec2(.0,.419),vec2(.014,.0074));
			float upper_lip=spot(chart,vec2(.009,.395),vec2(.013,.0076));
			mouth=line_at(UV.x,.4057,.0039)*(1.-smoothstep(.013,.023,symmetry));
			float philtrum=spot(chart,vec2(.0,.378),vec2(.0031,.0095));
			float below=spot(chart,vec2(.0,.436),vec2(.016,.0052));
			thin=spot(chart,vec2(.201,.314),vec2(.032,.050));
			float feature=clamp(nostril+lip+socket*.45+hair,.0,1.);
			skin_colour=mix(skin_colour,t.rgb,feature*.40);
			skin_colour=mix(mean,skin_colour,.85+.141*feature+.019*senior);
			float life=dot(soft-mean,vec3(.22,.62,.16));
			skin_colour+=vec3(.069,.12,.128)*clamp(life,-.082,.071)*(1.-feature);
			skin_colour*=1.-vec3(.072,.114,.103)*socket;
			float recess=spot(chart,vec2(.043,.289),vec2(.027,.0091));
			ao+=socket*(.19+.078*senior)*(1.-ao);
			skin_colour*=1.-vec3(.094,.137,.123)*recess;
			// The older source skins paint a rust-coloured lid. Keep its
			// folds as light and shade, but return the hue to the cheek.
			float lid_area=max(socket,spot(chart,vec2(.047,.287),vec2(.036,.019)));
			float level=dot(skin_colour,vec3(.3,.55,.15))/dot(mean,vec3(.3,.55,.15));
			skin_colour=mix(skin_colour,mean*clamp(1.12*level,.70,1.08),(.24+.56*senior)*(1.-child)*lid_area*(1.-hair));
			if (member_id==6. || member_id==5.) {
				float shade=(.225*socket+.174*recess)*(1.-hair);
				skin_colour=mix(skin_colour,mean*.86,shade);
			}
			float warmth=spot(chart,vec2(.062,.371),vec2(.052,.031));
			skin_colour*=1.+vec3(.042,-.011,-.008)*warmth;
			float pillars=spot(chart,vec2(.0053+(UV.x-.377)*.18,.376),vec2(.0022,.010));
			skin_colour*=1.+.058*brow_bone+.035*chin-.175*below-.148*philtrum+.054*pillars;
			// The cheekbone runs upwards towards the temple. A broad return
			// underneath it changes the normal as light moves over the face.
			vec2 cheek=chart+vec2(.0,(.43+.13*traits.x)*(symmetry-.081));
			float ridge=spot(cheek,vec2(.077,.336),vec2(.036,.018));
			float hollow=spot(cheek,vec2(.088,.373+.004*traits.y),vec2(.036,.023));
			float contour=(.63+.45*maturity+.17*traits.z+.35*(seed-.5))*(1.-.77*child);
			skin_colour*=1.+contour*(.056*ridge-.117*hollow);
			// A broad plane over the zygoma, cool receding temples and
			// warmer, uneven flushing around the nose. These larger marks
			// survive the transition from a close-up to a street view.
			float cheek_side=sign(UV.y-.49962);
			float temporal=spot(chart,vec2(.102,.272),vec2(.045,.047));
			float root=spot(chart,vec2(.0,.217),vec2(.135,.021));
			float bridge=spot(chart,vec2(.0,.329),vec2(.0085,.031));
			float sidewall=spot(chart,vec2(.0127+.005*orbit.y,.329),vec2(.0076,.026));
			float pocket=spot(chart,vec2(.079,.302),vec2(.019,.017));
			float radix=spot(chart,vec2(.013,.290),vec2(.009,.013));
			float cheek_turn=spot(chart,vec2(.113,.392),vec2(.041,.032));
			float chin_rim=spot(chart,vec2(.019,.476),vec2(.056,.013));
			float bevel=spot(chart,vec2(.045,.358),vec2(.021,.016));
			temple_fade=.16*root+.21*temporal+.11*cheek_turn+.137*chin_rim+.187*fringe_shadow;
			skin_colour*=1.-temple_fade*(1.-.65*child)-.15*radix-.091*pocket;
			skin_colour*=1.+(.108*bridge+.049*bevel-.161*sidewall)*(.78+.36*maturity);
			skin_colour*=1.+vec3(.053,.039,.017)*forehead-.059*brow_bone;
			shine=clamp(bridge*.34+nose*.83+.37*forehead+.32*ridge,.0,1.);
			// A trace of cool pigment below the eye and more blood in the
			// nose, cheeks and pinna. Keep the undertone on the same head.
			skin_colour*=1.+vec3(.138,-.074,-.039)*(apple*(.76+.63*variation+.106*cheek_side*traits.w)+nose*.71+thin);
			skin_colour*=1.-vec3(.097,.109,.063)*lower_eye*(.44+.67*maturity);
			float canthus=spot(chart,vec2(.026,.304),vec2(.0078,.0068));
			skin_colour*=1.-vec3(.092,.245,.21)*canthus;
			// A soft transition from the cheek into the lower lid. A thin
			// wet margin catches light without whitening the entire socket.
			// Start at the lacrimal caruncle, then follow the inner edge
			// of the orbit down and round into the cheek. The broad raised
			// pad stays in front of this trough even during a smile.
			float course=clamp((symmetry-.024)*19.82,.0,1.);
			float tear_line=.3065+course*(.047-.031*course);
			tear_line+=.0023*traits.w*course-.0023*skin_motion.x;
			float fade=smoothstep(.024,.033,symmetry)*(1.-smoothstep(.061,.079,symmetry));
			float cheek_lid=stitched(UV.x,lower+.0056+.002*orbit.x,.0022,pixel)*lids;
			float pad=stitched(UV.x,tear_line-.0056,.0051,pixel)*fade;
			float eye_bag=stitched(UV.x,tear_line,.0028+.00118*senior,pixel)*fade;
			float under=(.64+.96*maturity+.46*skin_motion.x)*detail;
			float age_mix=.53+.67*senior+.19*traits.z;
			float orbit_volume=spot(chart,vec2(.045,.327),vec2(.025,.010));
			skin_colour*=1.-vec3(.105,.119,.081)*cheek_lid*under;
			skin_colour*=1.+(.121*pad-.227*eye_bag)*under*age_mix;
			skin_colour*=1.-vec3(.118,.105,.048)*orbit_volume*age_mix;
			float cushion=stitched(UV.x,arch-.0037,.00368,pixel)*lids;
			skin_colour*=1.+.149*cushion-.124*crease*(1.-shut);
			skin_colour*=1.-vec3(.63,.72,.69)*nostril-.15*alar;
			skin_colour*=1.-((.212*crease+.416*lash-.146*roll)*(1.-.54*shut))*detail;
			skin_colour*=1.-vec3(.083,.166,.133)*water*detail;
			skin_colour*=1.+vec3(.223,.144,.123)*water*detail;
			// The dry outside of the lips merges into the cheek. Save the
			// strongest colour for the line where the moist edges meet.
			float lip_centre=spot(chart,vec2(.0,.406),vec2(.029,.0137));
			skin_colour*=1.-.158*upper_lip+.059*lower_lip;
			skin_colour*=mix(vec3(1.),vec3(.923,.972,1.012),lower_eye*.47);
			vec3 lip_tone=mix(vec3(.909,.665,.617),vec3(.982,.471,.604),.5+.5*traits.z);
			lip_tone=mix(lip_tone,vec3(.931,.712,.648),.42*maturity+.27*child);
			skin_colour*=mix(vec3(1.),lip_tone,lip*(.412+.31*variation+.242*lip_centre-.064*senior));
			skin_colour=mix(skin_colour,vec3(.04,.008,.009),mouth*(.14+.46*articulation));
			float dimple=spot(chart,vec2(.025,.403),vec2(.0046,.0062));
			skin_colour=mix(skin_colour,mean*vec3(.58,.44,.38),.14*dimple*(1.-.55*child));
			moisture=clamp(.34*nose+lower_lip+.88*water*detail,.0,1.);
			if (close>.001) {
				// Soft folds stay registered to the face during speech.
				float run=UV.x-.355;
				float smile=.019+(.47+.080*traits.x)*run-2.15*run*run;
				float fold_width=.0031+.00066*traits.y+.46*pixel;
				float across=(symmetry-smile)/fold_width;
				float along=(UV.x-.386)/(.029+.007*traits.w);
				float envelope=exp2(-1.47*along*along)*smoothstep(.350,.366,UV.x);
				float fold=exp2(-1.78*across*across)*envelope;
				float cheek_roll=exp2(-.37*(across-2.)*(across-2.))*envelope;
				float fold_depth=(.28+.34*maturity+.56*senior+.21*traits.y+.76*skin_motion.x)*(1.-.88*child);
				float temples=spot(chart,vec2(.085,.301),vec2(.023,.016));
				float fan_angle=atan(UV.x-.301,max(.0001,symmetry-.066));
				float crow=temples*smoothstep(.069,.084,symmetry)*smoothstep(.35,.91,cos(19.*fan_angle+seed*3.));
				float glabella=spot(chart,vec2(.007,.265),vec2(.0018,.011));
				float brow_line=UV.x+.0041*sin(47.*symmetry+seed)+.00085*sin(254.*symmetry);
				float wrinkle=(stitched(brow_line,.248,.002,pixel)+.65*stitched(brow_line,.237,.00159,pixel))
						*(1.-smoothstep(.027,.069,symmetry));
				float age=clamp(.17+.49*maturity+.32*senior,.0,1.)*(1.-.84*child);
				float maturity_line=age*(.73*wrinkle+.90*glabella+.72*crow);
				maturity_line+=(.38+.48*age)*(.84*max(.0,skin_motion.y)*wrinkle+1.24*skin_motion.z*glabella);
				maturity_line+=(.19+.64*age)*max(.0,skin_motion.w)*crow;
				skin_colour*=1.+vec3(.054,-.023,-.017)*apple*skin_motion.x;
				skin_colour*=1.-.23*dimple*skin_motion.x;
				skin_colour*=1.-(.208*maturity_line+.126*fold_depth*fold)*detail;
				depth=-.000108*maturity_line-.000132*crease+.000102*water-.000132*philtrum;
				depth+=.000187*roll+.00021*cushion+contour*(.00121*ridge-.0014*hollow);
				depth+=.00063*bridge-.00052*sidewall-.00057*radix-.00042*pocket+.0005*bevel;
				depth-=.00068*dimple+.00027*mouth+.00018*lash;
				valley=clamp(.65*crease+.56*fold_depth*fold+.48*maturity_line+.71*nostril+.61*dimple,.0,1.);
				depth-=.00025*nostril+.00017*alar;
				depth+=fold_depth*(.00067*cheek_roll-.00029*fold);
				depth-=.000108*cheek_lid;
				depth+=(.000453*pad-.000249*eye_bag)*under*age_mix;
				depth+=.00024*pillars+.00016*peaks*upper_lip;
				float exposed=face*(1.-hair)*(1.-.79*lip);
				float mid=1.-smoothstep(.0019,.0067,pixel);
				float fine=1.-smoothstep(.00054,.00162,pixel);
				vec2 tissue=UV+vec2(seed,variation)*.71;
				float flush=pigment_field(tissue*68.);
				float marks=pigment_field(tissue*216.)*mid;
				float grains=pigment_field(tissue*783.)*fine;
				float blood=flush*(.45+.73*apple+.39*nose)+marks*.38;
				float contrast=(1.-.45*child)*exposed*close*(1.-.31*lower_eye-.20*socket);
				skin_colour*=1.+contrast*(blood*vec3(.112,-.076,-.046)+.085*marks+.072*grains);
				// A few clustered moles and freckles. Vary their size as well as
				// their density. The atlas UV keeps them fixed through speech.
				vec2 field=UV*vec2(128.,104.)+vec2(.41,.19)*resident;
				vec2 cell_id=floor(field);
				vec2 shift=vec2(fine_hash(cell_id+47.),fine_hash(cell_id+23.))-.5;
				vec2 pin=fract(field)-.5-.56*shift;
				float strength=fine_hash(cell_id+traits.z);
				float spot_fade=1.-smoothstep(.0012,.0048,pixel);
				float speck=smoothstep(.87,.981,strength)*(1.-smoothstep(.039,.133+.062*shift.x,length(pin)));
				float scatter_area=clamp(.24*forehead+.38*apple+.67*ridge+.69*nose+.55*bevel,.0,1.);
				skin_colour*=1.-vec3(.34,.41,.38)*contrast*speck*scatter_area*spot_fade*(.24+.92*variation);
				// Single larger marks survive farther than the fine spray
				// across the cheeks. Use an asymmetric position, apart from
				// the moving lip seam and the rim of the eye.
				float distinct=fine_hash(vec2(resident+7.,4.7));
				float side_mark=traits.y>.0?1.:-1.;
				vec2 location=vec2(.052+.024*traits.w,.371+.031*traits.z);
				vec2 delta=vec2((UV.y-.49962)*side_mark,UV.x)-location;
				float diameter=.0012+.00073*distinct;
				float area=diameter*diameter;
				float limit=area+.44*pixel*pixel;
				float mark=exp2(-1.72*dot(delta,delta)/limit)*(area/limit);
				mark*=smoothstep(.56,.82,distinct)*contrast*(1.-child);
				skin_colour*=1.-vec3(.61,.74,.72)*mark;
				depth+=.000093*mark;
				// Less even pigmentation around the eyes and sun-exposed
				// areas of older faces. Break up both size and distribution.
				float sunspots=smoothstep(.196,.47,marks+.25*flush+.08*grains);
				float skin_age=senior+.23*smoothstep(.52,.67,maturity);
				skin_colour*=1.-vec3(.12,.22,.21)*skin_age*sunspots*(forehead+.81*temples+apple)*contrast;
				// Tiny, non-uniform pits affect the normal more than colour.
				// The larger undulations remain when the pores are unresolved.
				float pits=smoothstep(.11,.42,-grains);
				depth+=contrast*(.00005*marks+.000042*grains-.000025*pits);
				float furrow=sin(UV.y*1412.+1.9*sin(UV.y*435.)+193.*abs(UV.x-.408));
				skin_colour*=1.+lip*(.063*furrow*mid+.086*grains);
				depth+=lip*(.000037*furrow*mid+.000052*grains);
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
				// Short hairs follow the jaw and fan out from the philtrum.
				// Soften the coverage as soon as a strand is subpixel.
				float fine=1.-smoothstep(.00052,.00176,pixel);
				float growth=pigment_field(UV*vec2(128.,179.)+variation);
				float waviness=.0012*growth+.00046*sin(347.*UV.x+variation);
				float sweep=.19+.23*smoothstep(.001,.017,symmetry);
				if (member_id==12. || member_id==13.) {
					sweep+=.34*(1.-smoothstep(.024,.043,symmetry))*(1.-smoothstep(.400,.431,UV.x));
				}
				float flow=symmetry-sweep*(UV.x-.378)+waviness;
				float strand=pigment_field(vec2(UV.x*358.,flow*1255.));
				float tip=pigment_field(UV*vec2(536.,747.)+variation);
				float shadow=smoothstep(.063,.22,beard)*(1.-smoothstep(.47,.86,beard));
				float bristle=smoothstep(.071,.33,strand+.78*tip);
				skin_colour*=1.-shadow*close*(vec3(.056,.041,.018)+(.17*bristle-.036)*fine);
				moustache=clamp(beard*(.973+(.233*strand+.164*tip)*fine+.24*growth*close),.0,.964);
				depth+=beard*fine*(.000038*strand+.000027*tip);
				hair=max(hair,moustache);
			}
		}
		if(face<.998) {
			vec3 base=textureLod(skins,uv,max(3.55,broad)).rgb;
			vec3 corrected=mix(mean,base,.59)+(skin_colour-base)*.80;
			skin_colour=mix(max(corrected,mean*.38),skin_colour,face);
		}
		// The front of the neck occupies the top of the torso island.
		// Follow the clavicles in bind pose. Two slight transverse creases
		// disappear toward the nape, the jaw and the lower shirt collar.
		if(face<.01 && UV.y<.122 && UV.x>.65 && UV.x<.90 && close>.001) {
			float side=abs(UV.x-.770);
			float neck=(1.-smoothstep(.046,.089,side))*(1.-smoothstep(.095,.12,UV.y));
			// This island spans a much larger area. Compensate for its texel
			// density so pores and pigmentation continue past the jawline.
			vec2 tissue=(UV-vec2(.770,.024))*vec2(3.04,1.63)+vec2(seed,variation)*.71;
			float size=max(fwidth(tissue.x),fwidth(tissue.y));
			float flush=pigment_field(tissue*68.);
			float marks=pigment_field(tissue*216.)*(1.-smoothstep(.0019,.0067,size));
			float grain=pigment_field(tissue*783.)*(1.-smoothstep(.00054,.00162,size));
			float amount=neck*close*(1.-.39*child);
			skin_colour*=1.+amount*(vec3(.043,-.021,-.015)*flush+.132*marks+.144*grain);
			depth+=amount*(.000077*marks+.000046*grain);
			float bend=UV.y+.006*sin(45.*side+seed*.8)+.00041*sin(146.*UV.x);
			float first=(bend-.053-.006*seed)/.004;
			float last=(bend-.077)/.0052;
			float fold=(exp2(-first*first)+.67*exp2(-last*last))*smoothstep(.007,.032,side);
			float muscle=line_at(side-.47*(.09-UV.y),.004,.012);
			float front=spot(vec2(side,UV.y),vec2(.0,.091),vec2(.012,.012));
			float collar_shade=smoothstep(.078,.116,UV.y)*(1.-smoothstep(.062,.105,side));
			skin_colour*=1.-neck*((.028+.077*maturity)*fold+.137*front-.055*muscle);
			ao*=1.-.18*collar_shade;
			depth+=neck*(.00046*muscle-.000073*fold-.00126*front);
		}
		if(close>.001) n=raise_stitch(n,VERTEX,depth*close);
		float melanin=.55*seed+.45*variation-.5;
		vec3 tone=vec3(.973,.971,.993)+melanin*vec3(.251,.382,.422);
		float colourway=fine_hash(vec2(resident+7.61,21.));
		tone*=1.-vec3(.186,.23,.26)*smoothstep(.61,.97,colourway);
		skin_colour=max(skin_colour,vec3(.0005));
		c=tint*skin_colour*tone;
		vec3 hair_color=second*(.442+lum+.095*brow)+vec3(.004,.0021,.0013);
		// Light hair often retains pigment in the brows as the crown greys.
		float fair=smoothstep(.042,.23,dot(second,vec3(.30,.55,.15)));
		float brows=spot(chart,vec2(.048,.281),vec2(.055,.016));
		hair_color*=1.-.76*fair*brow*brows;
		hair_color*=1.+clamp(pore*1.6,-.19,.18)*close;
		hair_color*=1.+grain*17.*smoothstep(.17,.206,UV.x);
		c=mix(c,hair_color,hair*.975);
		float exposed=1.-hair;
		float relief=clamp(pore*3.2,-.09,.09);
		ROUGHNESS=clamp(.607+.218*hair-.179*moisture-.111*shine+.067*senior+relief,.367,.922);
		// The root layer is matte. A bright backlight can otherwise leave
		// a silver line between the temple and dark hair.
		float roots=hair*(1.-smoothstep(.239,.289,UV.x));
		// At grazing angles even a narrow strip of bare temple reflected
		// the sky as a silver band. The neighbouring locks shade the skin.
		float temple_shade=smoothstep(.067,.099,symmetry)*(1.-smoothstep(.155,.198,symmetry));
		temple_shade*=1.-smoothstep(.294,.333,UV.x);
		float oblique=1.-smoothstep(.22,.56,abs(dot(n,VIEW)));
		float cover=max(roots,temple_shade*oblique);
		// The roughness of a fold increases as it is compressed. Keep
		// the finer normal on the surface, and let the diffuse layer
		// beneath it follow the broader planes of the cheek and nose.
		ROUGHNESS+=.105*valley;
		SPECULAR=(.275+.113*moisture+.083*shine)*(1.-.63*hair)*(1.-.97*cover)*(1.-.71*valley);
		float transmission=clamp(.91*thin+.29*nose+.25*lip+.13*moisture,.0,1.);
		dermis=vec4(normalize(mix(FRONT_FACING?NORMAL:-NORMAL,n,.31)),transmission);
		// Preserve sky colour over the forehead and bridge while keeping
		// the roots, the orbital fold and facial hair matte.
		RADIANCE.a=max(max(cover,.88*max(valley,hair)),.74-.19*shine-.114*moisture);
		scatter=(.754+.104*child+.17*thin)*exposed;
		// In shade the diffuse sky also illuminates the recessed features.
		// Compensate the direct part in light() to retain the sunlit tone.
		c*=1.+.154*scatter;
		ao+=exposed*(1.-ao)*(.19+.067*face);
		// Suppress the reflected strip at the opening of a speaking mouth.
		float rim=(1.-smoothstep(.0036,.0092,abs(UV.x-.4075)))*(1.-smoothstep(.0156,.0247,symmetry));
		float cavity=1.-smoothstep(.39,.715,COLOR.r);
		float facing=1.-smoothstep(.21,.7,abs(dot(n,VIEW)));
		float edge_shadow=smoothstep(.0145,.0235,symmetry)*smoothstep(.10,.55,articulation)*.72;
		float inner=rim*max(cavity,max(facing*(.64+.24*articulation),edge_shadow));
		c=mix(c,vec3(.058,.015,.012),(.46+.26*articulation)*inner);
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
		// In the rest pose each chart unit spans 5.4 to 6.3 mm. Counter
		// the slight rotation of the eye atlas so the fibres, sky reflection
		// and wet line share the same horizontal direction on the head.
		vec2 chart_ray=(UV-centre)*49.;
		vec2 q=vec2(chart_ray.x-.131*side_eye*chart_ray.y,chart_ray.y+.131*side_eye*chart_ray.x);
		q.y+=.034;
		// The capsule follows the gaze while the sclera stays put.
		// Trace a short refracted ray from the convex cornea to the iris
		// behind it. The apparent depth goes to zero at the limbus.
		vec3 axis=normalize(NORMAL);
		vec3 right=normalize(cross(VIEW_MATRIX[1].xyz,axis)+vec3(.00001,.0,.0));
		vec3 up=cross(axis,right);
		vec2 fixed_ray=vec2(socket.x*side_eye,socket.y);
		vec2 gaze=fixed_ray-q;
		vec3 optical=normalize(axis+.47*(right*gaze.x-up*gaze.y));
		vec3 local_u=normalize(right-optical*dot(optical,right));
		vec3 local_v=cross(optical,local_u);
		vec3 cornea=normalize(optical+.682*(local_u*q.x-local_v*q.y));
		vec3 sclera=normalize(axis+.431*(right*fixed_ray.x-up*fixed_ray.y));
		float cap=1.-smoothstep(.72,1.23,length(q));
		float recess=.391*max(.0,1.-dot(q,q))+.046*cap;
		vec3 ray=refract(-VIEW,cornea,.738);
		vec3 travel=ray*recess/max(.39,-dot(optical,ray));
		q+=vec2(dot(local_u,travel),-dot(local_v,travel));
		vec4 traits=face_traits(round(garment.w));
		float r=length(q*vec2(1.,.992))*(.952+.038*traits.x);
		float pixel=clamp(fwidth(r),.014,.72);
		float inner=1.-smoothstep(.42,.88,shut);
		float limbus=1.-smoothstep(.931-pixel*.49,1.042+pixel*.49,r);
		// Constrict in open daylight. Remain responsive under clouds and
		// keep the dark pupil legible from a normal talking distance.
		float light_adapt=smoothstep(.04,.65,daylight_sun.w)*smoothstep(.0,.48,daylight_sun.y);
		float opening=.429-.115*light_adapt+.146*night+.04*traits.y;
		float pupil=1.-smoothstep(opening-.036-pixel*.38,opening+.036+pixel*.38,r);
		float ring=smoothstep(.786+.051*traits.x,.987,r);
		// Longer rays of pigment radiate from the edge of the collarette.
		// Decouple the iris colour from both the skin and the hair dye.
		vec3 pigment=pow(max(plain,vec3(.001)),vec3(2.2));
		float hue=fine_hash(vec2(round(garment.w),.21));
		vec3 flecks=vec3(.215,.112,.038);
		// Keep the pupil black. In the iris, melanin attenuates the
		// blue-grey return first at the inner collar, then at the rim.
		vec3 base_iris=mix(vec3(.082,.114,.140),vec3(.098,.108,.066),smoothstep(.108,.423,hue));
		vec3 brown=mix(vec3(.136,.074,.036),vec3(.044,.021,.013),smoothstep(.46,.93,hue));
		pigment=mix(base_iris,brown,smoothstep(.366,.588,hue))*.86+pigment*.13;
		float a=atan(q.y,q.x+.00001);
		float curl=.52*sin(9.*a+traits.w)+.41*sin(15.*a+r*2.);
		float pattern=.6*sin(a*22.+r*3.+curl)+.46*sin(a*61.+sin(a*17.)+r*8.);
		float streaks=(.40*pattern+.22*sin(a*95.+r*11.))*(1.-smoothstep(.044,.27,pixel));
		vec3 fibres=pigment*(.94+.28*curl+streaks)*(.44+1.01*smoothstep(-.77,.714,q.y));
		fibres=mix(fibres,flecks,(.23+.16*hue)*(1.-smoothstep(.425,.63+.097*pattern,r)));
		fibres=mix(fibres,vec3(.005,.004,.004),ring*.887);
		fibres=mix(fibres,vec3(.002,.0016,.0014),pupil);
		float corners=smoothstep(.88,2.1,abs(socket.x));
		float duct=1.-smoothstep(-2.09,-1.23,socket.x);
		float redness=spot(socket,vec2(-1.43,.04),vec2(.66,.49));
		float curved_edge=pow(clamp(abs(socket.y-.074*socket.x),.0,1.),2.);
		float side_shade=smoothstep(.49,1.94,abs(socket.x));
		vec3 white=vec3(.28,.251,.227)*(1.-.17*corners-.347*side_shade-.146*curved_edge);
		white*=1.+vec3(.052,-.247,-.197)*redness;
		float vein=sin(24.3*socket.y+.71*sin(4.1*socket.x)+traits.x*7.);
		white*=1.-vec3(.062,.186,.155)*corners*smoothstep(.84,.997,vein)*(1.-smoothstep(.073,.272,pixel));
		white=mix(white,vec3(.32,.134,.106),duct*.91);
		c=mix(white,fibres,limbus);
		float x=socket.x;
		float arc=socket.y+.71-.168*x*x+.103*x-shut*1.19-.24*skin_motion.w;
		float lid_shadow=1.-smoothstep(-.025,.79,arc);
		float upper=1.-smoothstep(-.03,.168,arc);
		c*=1.-vec3(.42,.45,.41)*lid_shadow-.14*upper;
		float bottom=.719-.089*x*x-.059*x-.088*skin_motion.w;
		float wet=stitched(socket.y,bottom,.083,pixel)*(1.-.74*corners);
		float edge_lid=smoothstep(bottom-.24,bottom+.067,socket.y);
		c*=1.-vec3(.32,.43,.418)*edge_lid;
		float tear=wet+.83*spot(socket,vec2(-1.42,.155),vec2(.118,.071));
		// A cornea is steeper than the sclera. Reflect the open sky
		// across the upper half, with a tighter highlight whose width is
		// integrated over the pixel at normal conversation distance.
		vec3 sky_ray=normalize(VIEW+normalize(VIEW_MATRIX[1].xyz*.416+vec3(.401,.01,.89)));
		vec3 reflection=cornea-sky_ray;
		vec2 delta=vec2(dot(reflection,local_u),-dot(reflection,local_v))*1.56;
		float energy=1./(1.+3.7*pixel*pixel+.78*pixel);
		float sky=spot(delta,vec2(.0),vec2(.095+pixel*.30,.076+pixel*.24));
		float rim=spot(delta,vec2(-.61,.473),vec2(.061+pixel*.15,.051+pixel*.14));
		float horizon=spot(delta,vec2(-.16,-.098),vec2(.55,.202));
		float hemisphere=(1.-smoothstep(-.15,.22,delta.y+.15*delta.x*delta.x))*(1.-.71*corners);
		float glint=(.882*sky+.083*rim+.053*horizon+.118*tear)*energy*inner*(1.-smoothstep(3.9,8.7,dist));
		n=normalize(mix(sclera,cornea,cap));
		glint*=(1.-.42*lid_shadow)*(1.-.78*night);
		c+=vec3(.916,.971,1.)*(glint+.014*hemisphere*inner);
		EMISSION=vec3(.145,.162,.185)*glint+vec3(.015,.018,.022)*hemisphere*inner*(1.-.78*night)*(1.-.45*lid_shadow);
		vec3 lid=textureLod(skins,vec3(.88,.88,cloth.x),0.).rgb*tint*vec3(.77,.68,.63);
		c=mix(lid,c,inner);
		ao=mix(ao,max(.839,ao),inner);
		ROUGHNESS=mix(.62,.265,inner);
		SPECULAR=.137+.072*inner;
		RADIANCE.a=.90;
	} else if (slot==5. && cloth.x<-.5) {
		shoe_detail(c,n,VERTEX,UV,plain,round(eye_chart.x),garment.w);
		ROUGHNESS=.786;
		SPECULAR=.124;
		RADIANCE.a=.943;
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
			float pale=step(.51,fract(garment.w*.618034+.28));
			vec3 fibre=plain.b>.84?boot_colour(garment.w)*.643+vec3(.061,.049,.037):c*.39+mix(vec3(.066,.054,.047),vec3(.281,.259,.215),pale);
			if (round(eye_chart.x)==3.) fibre=boot_colour(garment.w)*.72+vec3(.022,.018,.012);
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
		if (plain.b<.36) {
			float style=fract(garment.w*.618034+.28);
			if (UV.y>.49) {
				summer_shoe(c,n,garment.xyz,plain.rg,VERTEX,style,dist);
			} else {
				// Turned leather with a welt around the top of the outsole.
				float h=garment.y-.027-.008*pow(max(.0,(plain.g-.762)*4.),2.);
				float w=max(.00029,fwidth(h));
				float rim=stitched(h,.0,.00197,w);
				float welt=stitched(h,.005,.00124,w);
				float edge_width=abs(plain.r-.5);
				float toe=plain.g-.737+.211*edge_width*edge_width;
				float line=stitched(toe,.0,.006,fwidth(toe));
				float sole=1.-smoothstep(-.002,.002,h);
				float grain=texture(cloths,vec3(plain.rg*.56,15.)).r-.5;
				vec3 hue=boot_colour(garment.w);
				c=max(c,hue*.364)*(.94+grain*2.7-.41*line+.22*rim);
				c=mix(c,vec3(.028,.023,.02),sole*.8);
				c=mix(c,vec3(.23,.159,.092),welt*.41);
				n=raise_stitch(n,VERTEX,(.00071*rim-.00047*line+grain*.00147)*(1.-smoothstep(3.,7.,dist)));
			}
			ao=max(ao,.54);
		}
		shoe_upper(c,n,garment.xyz,plain.rg,VERTEX,round(eye_chart.x),garment.w);
		ROUGHNESS=plain.b>.36?.735:(UV.y>.49?.889:.68);
		SPECULAR=plain.b>.36?.162:(UV.y>.49?.099:.182);
		RADIANCE.a=.943;
	} else if (slot==1.) {
		c*=.86;
		ROUGHNESS=.72;
		SPECULAR=.164;
	} else if (slot==12.) {
		// Lashes, moustaches and short hairs use the moving skin's UV.
		c=second*.32+vec3(.004,.003,.002);
		if(cloth.x>1.5) {
			// Each physical brow hair keeps the exact UV of its root.
			// Keep lighter, scattered hairs at the edges of a soft arch.
			float tone=round(plain.b*255.);
			float age=tone>10.?.22:tone==4. || tone==9. || tone==10.?.91:.58;
			float alpha=brow_strokes(vec3(UV,tone),age,.0,.00061,face_traits(round(garment.w)),floor(round(garment.w)/16.));
			float root=smoothstep(.03,.409,alpha-.114*plain.g);
			float salt=smoothstep(.84,.99,plain.r)*smoothstep(.68,.93,age);
			c=mix(second*.381+vec3(.011,.0056,.0023),vec3(.267,.242,.204),salt*.67);
			c*=.74+.61*plain.r;
			c=mix(c,.54*c+.36*textureLod(skins,vec3(UV,tone),1.42).rgb,1.-root);
		} else if (cloth.x>.5) {
			float silver=smoothstep(.71,.99,plain.g);
			float age=floor(round(garment.w)/16.);
			if (age==4. || age==14.) c*=1.18;
			else c=mix(c,vec3(.183,.147,.124),silver*.49);
			if(age==13.) c=mix(c,second*.54+vec3(.046,.026,.014),.61);
			c*=.77+plain.r*.69;
		}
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
		if (garment.y<.57 && plain.b<.86) {
			float shaft=garment.y-.191+.14*garment.x;
			float rim=stitched(shaft,.0,.0036,fwidth(shaft));
			vec2 pinch=crease_at(shaft+.045+.53*garment.z,.009,.87);
			c=max(c,boot_colour(garment.w)*.52)*(.95-.23*rim+pinch.y);
			n=raise_stitch(n,VERTEX,.0018*pinch.x+.00062*rim);
		}
		ROUGHNESS=.713;
		SPECULAR=.169;
		RADIANCE.a=.935;
	} else if (slot==8. && plain.r>.78) {
		// The separate pull, brass loop, drawcord tips and strap buckle
		// occupy the trim material. The braid alone is soft woven cotton.
		float tag=round(plain.r*255.);
		float metal=step(.49,fract(garment.w*.421));
		if (tag==203.) {
			float thread=sin(UV.x*248.+UV.y*23.);
			float fade=1.-smoothstep(.007,.03,fwidth(UV.x));
			c=mix(tint,vec3(.439,.413,.382),.21+.53*metal);
			c*=.92+.113*thread*fade;
			ROUGHNESS=.89;
			SPECULAR=.061;
			nap=.11;
		} else {
			vec3 brass=mix(vec3(.228,.142,.077),vec3(.203,.214,.208),metal);
			c=(tag==201. || tag==204.)?mix(tint,brass,.439):brass;
			METALLIC=.74;
			ROUGHNESS=.447;
			SPECULAR=.335;
			RADIANCE.a=.735;
		}
	} else if (slot==14. && cloth.x>=.0) {
		if (cloth.x==6. || cloth.x==15. || cloth.x==20.) {
			// A pressed stud on denim, a shell button on piqué, or the end
			// of a cord. The outer ring of a stud is polished by wear.
			bool horn=cut==4. || cut==2. || (cut==6. && cloth.x==6.);
			c=cut==2.?vec3(.058,.034,.022):horn?vec3(.581,.516,.414):vec3(.246,.171,.096);
			c*=1.-.44*wardrobe_edge(UV.y,.67,.092);
			METALLIC=horn?.0:.687;
			ROUGHNESS=horn?.516:.392;
			SPECULAR=.323;
			RADIANCE.a=.807;
		} else {
			float detail=1.-smoothstep(6.6,15.,dist);
			float lift=.0;
			layer_cloth(c,lift,garment.xyz,cloth.x,UV,plain,cut,round(garment.w),detail,second);
			if (detail>.005) {
				vec2 weave=fabric_finish(c,garment.xyz,garment.w,cut==2.?1.:.0,cut==1.?1.:.0);
				lift+=weave.x;
				n=raise_stitch(n,VERTEX,lift*detail);
			}
			nap=cut==2.?.18:.111;
			SPECULAR=.054;
			ROUGHNESS=.923;
			RADIANCE.a=.962;
		}
	} else if (cloth.x<-.5 && (slot==2. || (slot==4. && plain.r>.049))) {
		if (slot==2. && cut>.5) c=layer_under(tint,garment.xyz,cut,round(garment.w),1.1+plain.g);
		bound_edge(c,n,second,VERTEX,UV,round(plain.r*255.),round(garment.w));
		SPECULAR=.052;
		ROUGHNESS=.91;
		nap=.131;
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
		vec2 quilt=vec2(.0);
		if (shirt && cut>.5) c=layer_under(tint,garment.xyz,cut,round(garment.w),1.1+plain.g);
		if (cloth.x>=0.) {
			vec3 uv=vec3(UV,cloth.x);
			if(coat && cloth.x==14.) {
				// The cloth atlas contains six quilted rows per tile.
				// Align its gathered fabric with the geometry at each seam.
				quilt=baffle(garment.xyz,round(garment.w));
				uv.xy=vec2((x+.73*z)*2.07,quilt.x/6.);
			}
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
				interleave*=cut==2. || cut==6.?.0:tailor<2.?.035:tailor<5.?.23:.41;
				if (cut==2.) {
					lightness=mix(.5,lightness,.44);
					fold*=.64;
				}
			} else if(coat && cloth.x==14.) {
				lightness=mix(.5,lightness,.31);
				fold*=.36;
			}
			c=mix(c,second,interleave)*lightness*2.;
			c*=1.-.144*smoothstep(.06,.68,length(fold));
			if (near>.01) n=bumped(n,VERTEX,uv.xy,fold,1.08*near);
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
			if (jersey && cut>.5) {
				float piping=stitched(seam,.008,.0018,pixel);
				float trim=1.-smoothstep(.007,.012,seam);
				c*=1.-.19*trim;
				if (cut==4.) {
					float band=piping*sleeve*(1.-smoothstep(.728,.774,y));
					c=mix(c,vec3(.63,.551,.447),band*.804);
				}
				lift+=.00086*trim+.00055*piping;
			} else if (jersey) {
				// The opposing sleeves have their own UV islands. This keeps
				// the colour break exactly on the armhole, even during a wave.
				float plate=ink_plate(round(garment.w),cut);
				float collar=smoothstep(.796,.821,y)*(1.-smoothstep(.067,.098,side));
				float rim_width=mix(.006,.013,collar);
				float rib=(1.-smoothstep(rim_width-.001,rim_width+.002,seam));
				float cuff=sleeve*(1.-smoothstep(.738,.763,y));
				float band=clamp(collar+cuff,.0,1.)*rib;
				float panel=running?.47:(tailor==2. || tailor==6.)?.548:.0;
				c=mix(c,second,sleeve*panel);
				float tipping=stitched(seam,rim_width*.66,.00173,pixel)*clamp(collar+cuff,.0,1.);
				c=mix(c,c*.59+second*.243,band);
				c=mix(c,second,tipping*(.22+.65*panel));
				lift+=.00134*band+.00044*tipping;
				if(running) {
					float piping=stitched(armhole,-.0048,.00147,sleeve_pixel);
					c=mix(c,second,piping*.87);
					float vent=smoothstep(.105,.142,side)*(1.-sleeve)*(1.-smoothstep(.685,.779,y));
					c*=1.-vent*.175;
					float perforation=fine_hash(floor(garment.xy*278.));
					c*=1.-vent*.12*perforation*near;
				} else if(plate<.0 && (tailor==1. || tailor==5.)) {
					float fold=garment.y+.084*z+.0024*sin(28.*x+phase);
					float woven=stripe_coverage(fold,tailor);
					float front=1.-smoothstep(.762,.815,y);
					c=mix(c,second,woven*(1.-band)*front);
					lift+=woven*.00037*front;
				} else if(plate<.0 && (tailor==3. || tailor==7.)) {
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
					float mouth=stitched(q.y,.043,.00173,fwidth(q.y))*pocket;
					c=mix(c,second,pocket*(tailor==3.?.219:.061));
					c*=1.-.126*pocket-.261*welt-.35*mouth;
					c=mix(c,second,stitch*.56);
					lift+=.00216*pocket+.00083*welt-.00086*mouth;
					if(tailor==3.) lake_patch(c,lift,(q-vec2(.0,.004))/.024,second,pocket*near);
				}
				// Variation in neck and cuff construction, attached to the front
				// and to the seam-distance field in the original bind pose.
				float front_yoke=smoothstep(.034,.083,z)*(1.-sleeve);
				float collar_edge=stitched(seam,rim_width,.00183,pixel);
				float welt=(1.-smoothstep(.0008,.0032,seam));
				c*=1.-band*.093-.162*collar_edge*clamp(collar+cuff,.0,1.)-.079*welt;
				lift+=.00069*collar_edge+.00071*band;
				if(plate>=.0) {
					screen_print(c,lift,garment.xyz/(1.1+plain.g),round(garment.w),plate,sleeve,seam,near);
				} else if(!running && (tailor==0. || tailor==4.)) {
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

				if (cloth.x==1.) cable_knit(c,lift,garment.xyz,near*(1.-band));
			} else if(buttoned && cut==2.) {
				float sleeve_part=smoothstep(.081,.118,side/(1.1+plain.g));
				float cuff=1.-smoothstep(.552,.557,y);
				float waist=1.-smoothstep(.558,.566,y);
				float border=mix(waist,cuff,sleeve_part);
				float wale=x+.43*z;
				float rib=sin(wale*922.)*(1.-smoothstep(.0012,.0052,fwidth(wale)));
				c*=1.-.219*border+(.028+.069*border)*rib;
				lift+=.00059*border*rib;
			} else if(buttoned) {
				float plaid=tailor>=2. && tailor<5. && cut!=6.?1.:.0;
				if(plaid>.5) {
					float h=garment.y+.063*z+.0038*sin(33.*x+phase);
					float line=abs(fract(h*18.)-.5)/18.;
					float warp=abs(fract((x+.62*z)*18.)-.5)/18.;
					float check=stitched(line,.0,.0107,fwidth(h));
					float weft=stitched(warp,.0,.0107,fwidth(x+.62*z));
					float stripe=stitched(line,.016,.0018,fwidth(h));
					c=mix(c,second,(check*.228+weft*.153+stripe*.349)*near);
					c*=1.-.148*check*weft;
				}
				float front=smoothstep(.042,.083,z)*(1.-smoothstep(.75,.797,y));
				float facing=front*(1.-smoothstep(.012,.015,side));
				float border=stitched(side,.013,.0013,fwidth(x))*front;
				float buttons=length(vec2(x,fract(y*20.+.2)*.083-.0415));
				float stud=stitched(buttons,.0,.0056,fwidth(garment.y))*front;
				float rim=stitched(buttons,.0046,.0011,fwidth(garment.y))*front;
				float shade=stitched(buttons,.0067,.00164,fwidth(garment.y))*front;
				c=mix(c,tint*.812,facing*.61);
				vec3 horn=mix(vec3(.025,.014,.007),vec3(.559,.512,.424),step(.49,fract(garment.w*.312)));
				c=mix(c,horn,stud);
				c*=1.+.53*rim-.41*shade-.32*border;
				lift+=.00193*facing+.00256*stud+.00051*rim-.00089*border;
			} else if(slot==4.) {
				if(running) {
					float offset=cloth.x<1.?.015:0.;
					float outer=.621-.039*smoothstep(.13,.5,y)+offset;
					float width=min(abs(UV.x-outer),abs(UV.x-.191-offset));
					float stripe=stitched(width,.0,.0027,fwidth(UV.x));
					c=mix(c,second,stripe*.81);
				} else if(kind==5.) {
					// The occlusion atlas originally included the leg openings.
					// Retain contact at the waistband, remove the rectangular
					// shadows on the lower cloth as it swings away from the legs.
					ao=mix(ao,max(.92,ao),1.-smoothstep(.386,.533,y));
					skirt_finish(c,lift,garment.xyz,y,cut==6.?-.5:tailor,near,second);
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
					float waist_ao=smoothstep(.49,.56,y);
					ao*=1.-.17*waist_ao;
					c*=1.+.21*cuff-.23*hemline;
					lift+=.00051*cuff;
					denim_finish(c,lift,garment.xyz,y,tailor,near);
				}
			}
			if (cut==6. && (shirt || slot==4.)) {
				// Slim pinstripe through the bodice and skirt. The woven
				// lines follow the grain, turning gently with the darts.
				float waist=smoothstep(.39,.536,y)*(1.-smoothstep(.587,.737,y));
				float field=x*(1.+.117*waist)+.419*z+.0024*sin(27.*y+phase);
				if (tailor==2. || tailor==4. || tailor==7.) {
					float warp=abs(fract(field/.019)-.5);
					float ink=stitched(warp,.0,.059,fwidth(field)/.019);
					c=mix(c,second,ink*.273*near);
					lift+=.00029*ink;
				}
				float dart=stitched(side-.068+.024*waist,.0,.0013,fwidth(x));
				c*=1.-.21*dart*waist;
				lift-=.00069*dart*waist;
			}
			if ((shirt || coat || (slot==4. && kind!=5.)) && near>.005) {
				vec2 motion=moving_folds(garment.xyz/(1.1+plain.g),eye_chart,slot==4.,phase);
				c*=1.+motion.y*near;
				lift+=.00182*motion.x;
			}
			if(shirt || coat) {
				float body_scale=1.1+plain.g;
				vec3 relative=garment.xyz/body_scale;
				vec2 wrinkles=gathered(relative,phase,coat,jersey,sleeve);
				c*=1.+wrinkles.y*near*.971;
				lift+=.00144*wrinkles.x;
			}
			if(slot==8. && cloth.x==15. && garment.y>.9) {
				// Soft wool lining on the open hood above the shoulders.
				float fibre=texture(cloths,vec3(garment.xy*3.1,15.)).r-.5;
				c=mix(c,vec3(.143,.126,.112),.64)*(1.+fibre*2.7);
				ao=max(ao,.66);
				lift+=.00079*fibre;
			}
			if(slot==8. && cloth.x==15. && garment.y<.56) {
				// Soft turn-down on the taller boots.
				vec2 pile=garment.xy+vec2(.4,-.085)*garment.z;
				float fleck=fine_hash(floor(pile*537.))-.5;
				c=mix(c,boot_colour(garment.w),.47)+vec3(.029,.023,.020);
				c*=1.+.179*fleck*near;
				lift+=.000149*fleck;
			}
			if(slot==7. && cloth.x<-.5) {
				// Bind the edges of a messenger strap and pick out its
				// two parallel stitch rows. The bag has its own UV island.
				float face=abs(fract(UV.x*4.)-.5);
				float trim=stitched(face,.336,.031,fwidth(UV.x)*4.);
				float dash=.52+.43*sin(UV.y*474.);
				float rivet=trim*dash*(1.-smoothstep(.003,.012,fwidth(UV.y)));
				c*=.87-.22*smoothstep(.327,.491,face);
				c=mix(c,second,rivet*.35);
				lift+=.00047*trim;
			}
			if(slot==7. && cloth.x==15.) {
				// Alternating knit ribs stretch about the scarf and hat.
				winter_knit(c,lift,garment.xyz/(1.1+plain.g),round(garment.w),near);
				float cord=x+z*.57+sin(28.*garment.y)*.0019;
				float strip=abs(fract(cord*119.)-.5)*.0084;
				float rib=stitched(strip,.0,.00197,fwidth(cord));
				float rim=stitched(seam,.013,.00252,pixel);
				c*=.949+.109*rib+.14*rim;
				lift+=.00052*rim+.00034*rib;
			}
			if(slot==8. && (kind==12. || (cloth.x<-.5 && kind!=11. && side<.018 && z>.069 && garment.y>.63))) {
				// Metal teeth lie on the centre strip of the zip, present in
				// the mesh. Buttons and backpack webbing use separate slots.
				float limit=1.-smoothstep(.006,.009,side);
				float slot_line=stitched(side,.0,.0011,fwidth(x));
				float tape=stitched(side,.0019,.00131,fwidth(x));
				float pitch=abs(fract(garment.y*177.+step(.0,x)*.5)-.5)*.00565;
				float tooth=stitched(pitch,.0,.0017,fwidth(garment.y));
				tooth=mix(tooth,.6,smoothstep(.0022,.0052,fwidth(garment.y)));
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
				outer_threads(c,lift,garment.xyz,scale,tailor,near,puffer,wool);
				float arm=smoothstep(.113,.144,side/scale)*(1.-smoothstep(.695,.84,y));
				if(puffer) {
					// Curved baffles compress at the closure and armholes.
					float row=(fract(quilt.x+.5)-.5)*quilt.y;
					float staple=row/max(.0021,fabric_width);
					float groove=row/.0108;
					float stitch=exp2(-staple*staple)*min(1.,.0021/fabric_width);
					float trough=exp2(-groove*groove);
					float end=mix(1.,smoothstep(.0,.014,side),smoothstep(.03,.086,z));
					float puff=(1.-smoothstep(.856,.905,y))*end;
					float dome=cos(quilt.x*6.283185);
					lift+=puff*(-.00382*trough-.00067*stitch-.00117*dome);
					c*=1.-puff*(.231*trough+.185*stitch+.058*dome);
				}
				// Two cut-in welt pockets with a rolled edge and dark opening.
				vec2 local=vec2(side-.107*scale/1.76,(y-.578)*scale);
				vec2 slit=mat2(vec2(.49,-.872),vec2(.872,.49))*local;
				bool patched=cloth.x<.0 && (person==1. || person==8. || person==15. || person==20.);
				float pocket=patched?.0:body*(1.-smoothstep(.062,.067,abs(slit.x)));
				float trim=stitched(slit.y,.0,.012,fabric_width)*pocket;
				float opening=stitched(slit.y,.0023,.0023,fabric_width)*pocket;
				float seam_row=stitched(abs(slit.y),.0092,.00081,fabric_width)*pocket;
				float caps=stitched(abs(slit.x),.06,.00263,fabric_width)*trim;
				c=mix(c,tint*.52,trim*.63);
				c*=1.-.13*trim-.63*opening+.48*seam_row+.36*caps;
				lift+=.00443*trim-.00378*opening+.00042*caps;
				if (tailor==.0 || tailor==3. || tailor==6. || running) {
					float line=y-.729-.037*x;
					float slot_mask=body*smoothstep(.03,.034,x)*(1.-smoothstep(.123,.127,x));
					float welt=stitched(line,.0,.0053,fwidth(y))*slot_mask;
					float lip=stitched(line,.001,.00112,fwidth(y))*welt;
					float ends=stitched(abs(x-.0785),.044,.0016,fwidth(x))*welt;
					c=mix(c,c*.489+second*.033,welt);
					c*=1.-.55*lip+.42*ends;
					lift+=.00279*welt-.00248*lip;
				}
				// A second colour plane follows the shoulders and upper sleeve.
				float curve=(y-.748)*scale-.284*side+.114*z+.006*sin(23.*x+phase);
				float edge_y=stitched(curve,.0,.00189,fabric_width);
				if(tailor==1. || tailor==4. || tailor==7. || running) {
					float upper=smoothstep(-.003,.003,curve);
					float inside=smoothstep(.021,.046,side);
					c=mix(c,c*.427+second*.189,upper*inside*.894);
					c*=1.+edge_y*.39;
					lift+=.00139*edge_y;
					if(tailor==4. || running) {
						vec2 centre=vec2(x-.082,(y-.695)*scale);
						lake_patch(c,lift,centre/.032,second,body*near);
					}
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
					// Count the checks around the body. A slanted plane is tangent
					// to the hip, where its stripe closes into concentric rings.
					// Seventeen whole repeats meet at the centre back.
					float around=atan(x,z)*.19326;
					float around_px=min(fwidth(around),1.4*(fwidth(x)+fwidth(z)));
					float warp=abs(fract(around*14.)-.5)*.07143;
					float thread=stitched(line,.0,.011,fabric_width);
					thread+=stitched(warp,.0,.0104,around_px);
					float crossline=stitched(line,.0185,.0018,fabric_width)+stitched(warp,.0185,.0018,around_px);
					c*=1.-.192*thread;
					c=mix(c,second,.143*crossline*near);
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
		float fleece=cloth.x==15. || cuff_rib || (shirt && cloth.x==1.)?1.:.0;
		float shell=coat && cloth.x==14.?1.:.0;
		float twill=slot==4. && kind!=5.?1.:.0;
		if(near>.005) {
			vec2 weave=fabric_finish(c,garment.xyz,phase,fleece,twill);
			lift+=weave.x;
			n=raise_stitch(n,VERTEX,lift*near);
		}
		nap=.071+.126*fleece+.047*twill-.058*shell;
		SPECULAR=.073+.065*shell-.032*fleece;
		ROUGHNESS=.907-.104*shell+.048*fleece;
		RADIANCE.a=.967;
		c+=c*edge*edge*(.064+.53*nap);
	}
	ao*=.62+.38*smoothstep(0.,.13,hem);
	NORMAL=n;
	if(slot==2. && !FRONT_FACING) {
		// The inside of an open collar sits in the shade of the neck.
		float collar_in=smoothstep(.765,.800,garment.y/(1.1+plain.g));
		c*=1.-.42*collar_in;
		ao*=1.-.45*collar_in;
	}
	ALBEDO=c*(.48+.52*ao);
	AO=ao;
	AO_LIGHT_AFFECT=.31;
	if((slot==1. || slot==5.) && dist<14.) {
		// The layer under a brushed-back cap and the lining of a shoe only
		// fill the shade beneath them. Edge-on, or from behind, they caught
		// the backlight as a white sliver.
		float grazing=slot==1.?1.-smoothstep(.12,.45,abs(dot(NORMAL,VIEW))):.0;
		if(!FRONT_FACING) grazing=1.;
		ALBEDO*=1.-.8*grazing;
		SPECULAR*=1.-grazing;
		gloss*=1.-grazing;
		RADIANCE.a=max(RADIANCE.a,grazing);
	}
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
		// Resolve the narrow blue profile against the surface and
		// the broader red profile against the underlying volume.
		vec3 cosine_skin=mix(vec3(cosine),vec3(dot(dermis.xyz,LIGHT)),vec3(.86,.56,.27));
		vec3 width=scatter*vec3(.56,.355,.207);
		vec3 band=max(vec3(.0),width-abs(cosine_skin));
		diffuse=max(vec3(.0),cosine_skin)+band*band/(4.*width);
		float bleed=max(.0,-cosine_skin.x)*scatter;
		float back=max(.0,-dot(VIEW,LIGHT));
		float transmitted=dermis.w*(.39+.61*back*back)*bleed;
		diffuse+=vec3(.055,.023,.012)*bleed+vec3(.47,.092,.032)*transmitted;
		diffuse*=1.-.185*scatter;
	}
	if (nap>.0) {
		// Rough diffuse cloth grazes to a soft rim of short fibres, with
		// more backscatter on wool and denim than on a shell jacket.
		float nv=max(.0,dot(NORMAL,VIEW));
		float back=max(.0,dot(VIEW,LIGHT)-nv*nl);
		float rim=1.-nv;
		diffuse*=1.+nap*(.91*back+1.79*rim*rim-.22*nv);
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
		// A soft fabric rim already has a diffuse pile lobe. Limit the
		// mirror return from warm lamps inside deep elbow folds.
		float sheen=mix(.56-.27*scatter,.136,smoothstep(.04,.31,nap));
		vec3 fresnel=mix(f0,vec3(sheen),pow(1.-vh,5.));
		SPECULAR_LIGHT+=sun*(nl*visibility*rr/(f*f))*fresnel*SPECULAR_AMOUNT*min(1.,gloss*12.);
	}
}
