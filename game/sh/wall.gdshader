shader_type spatial;
#include "ground.gdshaderinc"
#include "masonry.gdshaderinc"
#include "relief.gdshaderinc"
#include "loggia.gdshaderinc"
uniform sampler2D height_map : filter_linear_mipmap_anisotropic;
uniform sampler2D snow_02_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_02_h : filter_linear_mipmap;
uniform sampler2D snow_02_r : filter_linear_mipmap;
varying vec2 board_start;
uniform sampler2D aggregate : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int finish_type=0;
uniform sampler2D roughness_map : filter_linear_mipmap;
uniform float rough_mid=.79;
uniform int lap=0;
// Share by which single bricks differ from each other, 0 keeps the shared look.
uniform float brick_mix=0.;
uniform bool masonry=false;
uniform bool sheet=false;
varying vec3 world_p;
varying vec3 surface_n;
varying flat float bay;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	board_start=vec2(0.);
	bay=0.;
	if(finish_type==6){
		// One balcony, one number. Only glazed steel boxes need it.
		vec3 place=floor(MODEL_MATRIX[3].xyz*4.);
		bay=weather_seed(place.xz+place.y*vec2(.37,1.71));
	}
	if(finish_type==7 && min(UV2.x,UV2.y)>.0001){
		// Use the physical corner of a sawn board as its cut position.
		// All four vertices agree even when benches share one material.
		vec3 root=(MODEL_MATRIX*vec4(VERTEX-TANGENT*UV.x+BINORMAL*UV.y,1.)).xyz;
		board_start=.532*sin(vec2(dot(root,vec3(3.2,16.3,1.51)),dot(root,vec3(2.31,9.3,3.98))));
	}
}
// Painted wall or roof: the pattern of a texture in world size, coloured per vertex. UV is in metres.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, filter_linear_mipmap; uniform float size = 2.0; uniform float keep = 0.0; uniform float mean = 0.4; uniform float rough = 0.9; uniform float metal = 0.0; uniform float bump = 1.0; uniform bool turn = false; uniform float pattern = 0.85;

// One leak in most bays of a wall. It starts under a sill, a seam or a gutter,
// widens and dries out below. x stain strength, y the paler washed margin.
vec2 leak(vec2 at,float ragged) {
	vec2 cell=vec2(floor(at.x/2.37),floor(at.y/2.91));
	vec2 rnd=vec2(weather_seed(cell+11.),weather_seed(cell.yx+57.));
	vec2 local=at-cell*vec2(2.37,2.91);
	float width=.035+.19*rnd.y*rnd.y;
	float centre=.4+1.57*rnd.x+.045*(ragged-.5);
	float x=abs(local.x-centre)/width;
	float start=2.79-1.1*rnd.y;
	float fall=start-local.y;
	float len=.36+1.31*fract(rnd.x*7.31);
	float run=smoothstep(-.03,.05,fall)*(1.-smoothstep(.12*len,len,fall+(ragged-.5)*.6));
	run*=step(.42,fract(rnd.y*5.17));
	return vec2(run*(1.-smoothstep(.25,1.1+.5*ragged,x)),run*smoothstep(.8,1.2,x)*(1.-smoothstep(1.2,2.1,x)));
}

void fragment() {
	vec3 paint=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	float dist=length(VERTEX);
	vec2 u=(turn?UV.yx:UV)/size+board_start;
	vec2 du=dFdx(u),dv=dFdy(u);
	float relief_contact=1.;
	bool larch=finish_type==7 && rough_mid<.61;
	if(dist<13. && finish_type>1 && detail_grid.w>.5){
		vec2 eye=vec2(dot(VIEW,TANGENT),-dot(VIEW,BINORMAL));
		if(turn)eye=eye.yx;
		float amp=sheet?.033:finish_type==2?.019:finish_type==3?.0051:finish_type==7?(larch?.0043:.0082):.0016;
		if(finish_type!=6){
			u=relief_projection(height_map,u,du,dv,vec3(eye.x,dot(VIEW,NORMAL),eye.y),amp/size,dist);
			float depth=textureGrad(height_map,u,du,dv).r;
			relief_contact=1.-(1.-smoothstep(.0,larch?.85:.57,depth))*(sheet?.283:.192)*(1.-smoothstep(6.,13.,dist));
		}
	}
	vec3 t=textureGrad(tex,u,du,dv).rgb;
	float l=dot(t,vec3(.3,.55,.15))/mean;
	vec3 dirt=vec3(1.)-.22*(1.-clamp(COLOR.a,.0,1.));
	if(finish_type==7){
		// Avoid printing the white paint and original dark seams of a scan on each board.
		l=mix(.949,clamp(l,.397,1.444),larch?.61:.621);
		t=t*mix(1.,.452/max(.127,dot(t,vec3(.575,1.139,.286))),.514);
	}
	vec3 base=mix(paint*mix(1.,l,pattern),t*paint*2.2,keep)*dirt;
	vec3 n=textureGrad(nrm,u,du,dv).xyz;
	vec2 slope=((turn?n.yx:n.xy)-.5)*2.*bump;
	float grain=textureGrad(roughness_map,u,du,dv).r;
	float microsurface=clamp(grain-rough_mid,-.18,.195)*((finish_type>=4 && !sheet)?1.05:1.55);
	vec2 ref=vec2(dot(world_p.xz,vec2(surface_n.z,-surface_n.x)),world_p.y);
	// Rods and turned shafts carry no face size. A plane projected from the
	// world origin would sweep across them, use their own unwrap instead.
	bool turned=UV2.x<=0. && finish_type>1 && finish_type!=7;
	if(turned && surface_n.y<.9)ref=UV+vec2(dot(world_p.xz,vec2(.171,.233)),dot(world_p.xz,vec2(-.127,.089)));
	else if(surface_n.y>.56)ref=world_p.xz;
	float contact=relief_contact;
	float micro=1.-smoothstep(8.,26.,dist);
	if(lap>0){
		vec2 repeat_=lap==1?vec2(100.,.215):vec2(3.12,2.95);
		vec2 local=mod(UV+.015,repeat_);
		vec2 gap=min(local,repeat_-local);
		vec2 pixel=max(fwidth(UV),vec2(.0001));
		vec2 edge=1.-smoothstep(vec2(.003),vec2(lap==1?.008:.023)+pixel*.54,gap);
		edge*=1.-smoothstep(vec2(.02),vec2(.128),pixel);
		if(lap==1)edge.x=.0;
		else{
			// Panels leave the works in different batches. Some of their
			// joints were later sealed with a wide grey band of mastic.
			vec2 panel=floor((UV+.015)/repeat_);
			float batch=weather_seed(panel+floor((ref.x-UV.x)*.5+.37));
			float sealed=step(.71,fract(batch*9.7));
			base*=vec3(.931+.129*batch,.934+.118*batch,.929+.114*fract(batch*3.3));
			vec2 smear=1.-smoothstep(vec2(.041),vec2(.056)+pixel*.7,gap+.021*(l-1.));
			base=mix(base,vec3(.271,.262,.246)*(.8+.3*l),sealed*max(smear.x,smear.y)*.57*(1.-smoothstep(.03,.17,pixel.x)));
		}
		base*=1.-max(edge.x,edge.y)*.353;
		slope+=edge*sign(local-repeat_*.5)*vec2(.313,-.361);
	}
	vec2 bevel=vec2(0.);
	vec2 footprint=clamp(fwidth(UV),vec2(.0001),vec2(.063));
	if(finish_type==1){
		vec2 ray=vec2(dot(VIEW,TANGENT),-dot(VIEW,BINORMAL))/max(.358,dot(VIEW,NORMAL));
		vec4 relief=brick_relief(UV,ray,dist);
		base=brick_colour(paint,relief,ref,dist)*dirt;
		if(brick_mix>.0){
			vec2 lay=UV/vec2(.26,.1);
			lay.x+=.5*mod(floor(lay.y),2.);
			float one=weather_seed(floor(lay)+vec2(3.,17.));
			vec2 cover=.72*fwidth(UV)/vec2(.26,.1);
			base*=1.+brick_mix*(one-.5)*(1.-smoothstep(.25,.8,max(cover.x,cover.y)));
		}
		slope=(relief.rg-.5)*1.875;
		contact=.671+.329*smoothstep(.02,.583,relief.b);
		microsurface=.117*(.57-relief.a)+.089*(.5-relief.b);
		l=relief.a+.49;
	}else if(micro>.0 && finish_type>0){
		vec2 scale=finish_type==7?vec2(1.38,4.34):vec2(1.46);
		vec4 grain_=texture(aggregate,ref*scale);
		vec2 speckle=(grain_.xy-.5)*2.;
		float vein=grain_.b;
		float speck=grain_.a-.447;
		float mottled=texture(noise_tex,ref*vec2(.827,1.42)).r;
		if(min(UV2.x,UV2.y)>.0009){
			vec2 edge=min(UV,UV2-UV);
			float wide=finish_type<4?.0097:(finish_type==7?.0057:.0031);
			wide=min(wide,min(UV2.x,UV2.y)*.276);
			vec2 radius=vec2(wide)*(.955+.221*speck)+footprint*.333;
			vec2 round_=(1.-smoothstep(vec2(-.0001),radius,edge));
			round_*=1.-smoothstep(vec2(wide),vec2(wide*5.),footprint);
			bevel=round_*sign(UV-.5*UV2)*vec2(1.,-1.);
		}
		float rim=clamp(length(bevel),0.,1.);
		if(finish_type==7){
			float cavity=min(min(UV.y,UV2.y-UV.y),min(UV.x,UV2.x-UV.x));
			float groove=1.-smoothstep(.0,.0048+min(.008,max(footprint.x,footprint.y)),cavity);
			if(min(UV2.x,UV2.y)>.025){
				contact*=1.-.481*groove*micro;
				base*=1.-.236*groove*micro;
			}
		}
		if(finish_type==2 || finish_type==3){
			// Cast concrete and render have different pore size. Expose grains of
			// aggregate only where the cement skin has eroded.
			float block=finish_type==2?1.:.28;
			float stipple=smoothstep(.529,.84,.651*mottled+.349*vein);
			float skin=(.078+.197*block+.227*stipple)*micro;
			float pores=1.-smoothstep(.0,.181,grain_.a+.172*mottled);
			base*=1.+skin*(1.12*speck-.777*pores);
			base*=1.+.105*rim*micro;
			slope+=speckle*skin;
			microsurface+=skin*(.11-.26*speck);
		}else if(finish_type==4 || finish_type==5 || finish_type==8){
			// Powder coat, house paint and sheet metal. The worn top layer
			// exposes either light primer or dull oxide along the edges.
			// Chips open on edges and where hands and boots reach, elsewhere
			// the coat only chalks and dulls a little.
			float scour=texture(noise_tex,ref*vec2(6.7,.843)).r;
			float worn=smoothstep(.83,.905,.36*vein+.33*mottled+.31*scour+.319*rim)*micro;
			bool coated=finish_type!=4;
			vec3 substrate=coated?mix(vec3(.171,.066,.027),vec3(.349,.321,.27),vein):vec3(.384,.339,.271);
			float chalk=.55*mottled+.45*scour;
			base=mix(base*(1.+speck*.079*micro)*(.91+.18*chalk),substrate,worn*.881);
			microsurface+=micro*(.11*(mottled-.411)+.042*speck+.21*worn-.068*rim);
			slope+=micro*speckle*(.027+.248*worn);
		}else if(finish_type==6){
			float brushed=texture(aggregate,vec2(UV.x*.374,UV.y*5.47)).a;
			base*=(.949+.109*brushed)+.084*speck*micro;
			slope+=micro*vec2(.039*speckle.x,.083*(brushed-.48));
			microsurface+=micro*(.061*vein+.101*(brushed-.56));
		}else if(finish_type==7){
			float fibre=texture(aggregate,vec2(u.x*.611,u.y*4.68)).a;
			float exposed=smoothstep(.598,.839,.69*mottled+.254*vein+.216*rim);
			base*=1.+micro*(.166*(fibre-.456)+.062*speck);
			base=mix(base,vec3(.306,.221,.133)*(.57+.83*fibre),exposed*.531*micro);
			slope+=speckle*.149*micro;
		}
	}
	if(finish_type==4 && UV2.x>1.3 && UV2.y>.4 && UV2.y<1.6 && abs(surface_n.y)<.3){
		// Painted balcony aprons are cut from metre-wide sheets. The sun has
		// bleached them unevenly, dust and rain gather along the lower lip.
		float strong=smoothstep(.09,.3,max(paint.r,max(paint.g,paint.b))-min(paint.r,min(paint.g,paint.b)));
		float width=UV2.x/max(1.,round(UV2.x/1.07));
		float seat=UV.x/width;
		float batch=weather_seed(vec2(floor(seat),floor(world_p.y*.7))+floor((ref.x-UV.x)*2.));
		float bleach=texture(noise_tex,vec2(ref.x*.083,ref.y*.137)).r;
		float run=texture(noise_tex,vec2(ref.x*.91,ref.y*.043)).r;
		float grey=dot(base,vec3(.299,.587,.114));
		float lip=smoothstep(UV2.y-.31,UV2.y,UV.y);
		base=mix(base,grey*vec3(.71,.93,.98)+.05,strong*(.13+.15*smoothstep(.3,.7,bleach)+.09*batch));
		base*=1.+strong*(.13*(batch-.5)-.2*lip*smoothstep(.35,.7,run)-.13*smoothstep(.52,.75,run));
		float seam=min(fract(seat),1.-fract(seat))*width;
		float line=(1.-smoothstep(.003,.006+footprint.x,seam))*(1.-smoothstep(.02,.06,footprint.x));
		base*=1.-.42*strong*line;
	}
	slope+=bevel*.683*micro;
	float norm2=dot(slope,slope);
	if(norm2>.981)slope*=.984*inversesqrt(norm2);
	// Sun almost along the wall: ribs and joints shade each other, a normal
	// map alone would light every one of them in full.
	float sun_side=dot(normalize(surface_n),normalize(daylight_sun.xyz+vec3(.0,.0001,.0)));
	float open_relief=max(smoothstep(.03,.46,sun_side),1.-smoothstep(-.6,-.25,sun_side));
	slope*=mix(1.,mix(sheet?.12:.3,1.,open_relief),daylight_sun.w);
	NORMAL_MAP=vec3(slope*.5+.5,1.);
	NORMAL_MAP_DEPTH=1.;
	ROUGHNESS=clamp(rough+microsurface,metal>.1?.234:.193,.995);
	METALLIC=metal;
	bool wood=finish_type==7;
	bool mineral=masonry || finish_type==2 || finish_type==3;
	bool powder=finish_type==4 || finish_type==5;
	if(mineral)ROUGHNESS=max(.794,ROUGHNESS);
	if(wood)ROUGHNESS=max(larch?.647:.731,ROUGHNESS);
	if(powder){
		METALLIC=0.;
		ROUGHNESS=max(finish_type==5?.367:.482,ROUGHNESS);
	}
	SPECULAR=mineral?.103:wood?.154:finish_type==5?.383:powder?.211:.324;
	AO=contact;
	if(dist<151.){
		float fade=1.-smoothstep(66.,151.,dist);
		vec2 p=world_p.xz;
		float h=max(.0,world_p.y-hgt(p));
		vec3 cover=shelter(p+surface_n.xz*.953);
		float hemi=smoothstep(.02,.873,surface_n.y);
		float low=1.-smoothstep(.41,5.63,h);
		float damp=1.-smoothstep(.0,.937,h);
		float foot=1.-smoothstep(.031,.436,h);
		float canopy=cover.g*(1.-smoothstep(1.3,9.37,h));
		float nearby=mix(.074*low+.302*foot,.378*low*cover.r,hemi);
		AO=contact*(1.-min(.763,.427*canopy+nearby+.095*damp)*fade);
		AO_LIGHT_AFFECT=.19;
		if(masonry || sheet || lap==2){
			// Several scales of runoff prevent a repeating patch under every
			// opening. The slow field bends the lattice of the two faster ones.
			float patch=texture(noise_tex,vec2(ref.x*.053+ref.y*.017,ref.y*.071)).r;
			float bend=textureLod(noise_tex,vec2(ref.x*.053,.371),4.5).r;
			float shift=ref.x+bend*1.31;
			float stain=texture(noise_tex,vec2(shift*.217,ref.y*.031+bend*.27)).r;
			float streak=texture(noise_tex,vec2(shift*.871,ref.y*.0193)).r;
			float worn=smoothstep(.361,.767,.357*patch+.343*stain+.30*streak);
			float wash=smoothstep(.57,.78,stain*.37+streak*.63)*smoothstep(.43,.66,stain);
			float decay=.047*worn+.097*wash+.259*damp*(.354+worn);
			if(!turned){
				// Faces are unwrapped downwards from their upper edge.
				float eaves=exp(-max(0.,UV.y)*1.1)*smoothstep(.43,.71,streak)*smoothstep(1.,4.,UV2.y>0.?UV2.y:9.);
				vec2 drip=leak(vec2(shift*.6+ref.x*.4,ref.y+.7*bend),streak);
				decay+=.17*eaves+.19*drip.x*(.5+streak);
				base*=1.+.07*drip.y*fade;
				// Lime salts bloom above the damp course.
				float bloom=smoothstep(.57,.77,stain*.6+patch*.4)*smoothstep(.4,1.3,h)*(1.-smoothstep(1.6,3.7,h));
				base=mix(base,vec3(.67,.65,.61),.13*bloom*fade);
			}
			float top=1.-smoothstep(.08,.38,abs(surface_n.y));
			decay*=fade*top*(masonry?1.-.5*smoothstep(.05,.25,paint.r-paint.b):lap==2?.81:.696);
			base*=mix(vec3(1.),vec3(.178,.152,.106),decay);
			base*=1.+top*fade*(patch-.5)*.117;
			ROUGHNESS=clamp(rough+microsurface+fade*(.196*(stain-.49)-.11*damp),.21,1.);
		}
		base*=mix(vec3(1.),vec3(.876,.819,.736),foot*fade);
	}
	// Enclosed balconies and door lights of the outer districts are plain
	// steel boxes in one glass colour. See loggia.gdshaderinc.
	bool pane=finish_type==6 && UV2.y>.5 && distance(COLOR.rgb,vec3(.345,.451,.486))<.006;
	if(pane){
		float facing=max(.17,dot(NORMAL,VIEW));
		vec2 lean=vec2(dot(VIEW,TANGENT),-dot(VIEW,BINORMAL))/facing;
		float pixel=.5*max(footprint.x,footprint.y);
		vec4 inside=UV2.y>1.?loggia(UV,UV2,lean,bay,pixel):vec4(.17,.16,.14,.35);
		float smear=texture(noise_tex,vec2(UV.x*.43+bay*7.,UV.y*.19)).r;
		float film=smoothstep(.44,.78,smear)*.5+.35*smoothstep(UV2.y-.45,UV2.y,UV.y)*smear;
		base=mix(inside.rgb*inside.a,vec3(.21,.2,.18),.03+.12*film);
		// Every sash returns its own piece of the street.
		float leaf=floor(UV.x/.608)+7.*step(.387,UV.y);
		vec2 tilt=vec2(fract(bay*37.+leaf*.618),fract(bay*71.+leaf*.387))-.5;
		vec3 glass_n=normalize(NORMAL+tilt.x*.043*TANGENT+tilt.y*.031*BINORMAL);
		vec3 mirrored=pane_sky(world_p,mat3(INV_VIEW_MATRIX)*reflect(-VIEW,glass_n));
		float grazing=.083+.72*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.3);
		float lamp=step(.63,fract(bay*23.9))*smoothstep(.3,.7,night)*step(1.,UV2.y);
		base*=1.-.6*grazing;
		EMISSION=mirrored*grazing*(1.-.4*film)+lamp*inside.rgb*inside.a*vec3(1.,.62,.31)*.9;
		NORMAL_MAP=vec3(.5,.5,1.);
		ROUGHNESS=.13+.21*film;
		METALLIC=0.;
		SPECULAR=.34;
	}
	float exposure=smoothstep(-.012,.681,surface_n.y);
	float wet=surface_state.x*(.135+.855*exposure);
	if(wet>.001){
		base*=1.-(masonry?.32:.163)*wet;
		float film=wet*(mineral?.519:wood?.677:.843);
		ROUGHNESS=mix(ROUGHNESS,.23+.105*grain,film);
		SPECULAR+=.119*film;
	}
	float ice=frost_on(surface_n.y,l);
	if(ice>.0){
		float coarse=clamp(.47+.504*l,.712,1.08);
		base=mix(base,vec3(.747,.788,.825)*coarse,ice);
		ROUGHNESS=mix(ROUGHNESS,.818,ice);
		METALLIC*=1.-ice;
		vec2 st=world_p.xz*.536;
		vec2 sn=texture(snow_02_n,st).rg-.5;
		float loose=texture(snow_02_h,st).x;
		mat3 from_view=mat3(INV_VIEW_MATRIX);
		vec3 vel=vec3(sn.x,.0,-sn.y);
		vec2 snow_tilt=vec2(dot(from_view*TANGENT,vel),dot(from_view*BINORMAL,vel));
		NORMAL_MAP.xy=mix(NORMAL_MAP.xy,.5+snow_tilt*.522,ice);
		base*=1.+ice*.289*(loose-.489);
		ROUGHNESS=mix(ROUGHNESS,clamp(.27+.67*texture(snow_02_r,st).x,.585,.938),ice);
		AO*=1.-ice*.163*(1.-loose);
	}
	// The sky is much less visible to a coarse surface than to a metal edge.
	float visible=mineral?.079:wood?.157:finish_type==5?.429:powder?.216:sheet?.385:.592;
	visible=mix(visible,.648,wet*.727);
	if(pane)visible=.02;
	visible=mix(visible,.094,ice);
	RADIANCE=vec4(.0,.0,.0,1.-visible*clamp(AO,.11,1.));
	SPECULAR=mix(SPECULAR,.102,ice);
	ALBEDO=clamp(base*mix(1.,relief_contact,.538),vec3(.0),vec3(1.15));
}
