shader_type spatial;
#include "ground.gdshaderinc"
#include "pavement.gdshaderinc"
#include "rain.gdshaderinc"
#include "snow_banks.gdshaderinc"
#include "snow_relief.gdshaderinc"
#include "terrain_relief.gdshaderinc"
#include "osipenko_pavers.gdshaderinc"
uniform sampler2D t_grass : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D n_grass : hint_normal, filter_linear_mipmap;
uniform sampler2D t_wood : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D n_wood : hint_normal, filter_linear_mipmap;
uniform sampler2D t_road : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D n_road : hint_normal, filter_linear_mipmap;
uniform sampler2D t_stone : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D n_stone : hint_normal, filter_linear_mipmap;
uniform sampler2D t_dirt : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D n_dirt : hint_normal, filter_linear_mipmap;
uniform sampler2D t_sand : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_sand : hint_normal, filter_linear_mipmap;
uniform sampler2D r_road : filter_linear_mipmap_anisotropic;
uniform sampler2D r_dirt : filter_linear_mipmap;
uniform sampler2D r_sand : filter_linear_mipmap;
varying vec3 wp;
varying vec2 drift_tilt;
vec3 hill_mat(vec2 p,vec3 base,float n1,float n2,float n3) {
	float grain=texture(t_road,p*1.263+vec2(n1,n2)*.074).g;
	vec3 mat_=vec3(.129,.177,.092)*(.82+.21*n1+.15*n3+.9*(grain-.45));
	return mix(base,mat_,1.-smoothstep(-.03,.03,hill_rim(p)));
}
// Naberezhnaya was resurfaced just before the panoramas of 25 May 2025: black
// asphalt from 511,1 by the dam to 1128,-146 behind the mosque. Side roads,
// the lay-by south of the mosque and the shoulders stay old and pale.
// x: 1 on the new asphalt, y: metres from its middle, positive to the south.
vec2 embankment_laid(vec2 p){
	const vec2 line[16]={vec2(511.,1.4),vec2(568.9,-63.3),vec2(581.,-72.6),vec2(596.7,-78.5),vec2(613.7,-79.7),
		vec2(646.1,-81.),vec2(666.1,-79.9),vec2(691.8,-77.5),vec2(725.9,-71.8),vec2(780.2,-73.3),vec2(798.,-74.7),
		vec2(845.1,-80.6),vec2(879.1,-87.2),vec2(923.7,-96.3),vec2(1024.9,-120.4),vec2(1128.,-146.2)};
	float d=99.,hand=1.;
	for(int i=0;i<15;i++){
		vec2 a=p-line[i];
		vec2 b=line[i+1]-line[i];
		float away=length(a-b*clamp(dot(a,b)/dot(b,b),0.,1.));
		if(away<d){
			d=away;
			hand=b.x*a.y-b.y*a.x>0.?1.:-1.;
		}
	}
	float from=dot(p-line[0],vec2(.667,-.745));
	float upto=dot(line[15]-p,vec2(.97,-.243));
	return vec2((1.-smoothstep(3.98,4.24,d))*smoothstep(-.15,.15,from)*smoothstep(-.15,.15,upto),d*hand);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y = hgt(w.xz) - UV2.x * 5.0;
	drift_tilt=vec2(0.);
	if(surface_state.y>.018){
		float dist=distance(w.xz,MAIN_CAM_INV_VIEW_MATRIX[3].xz);
		w.y+=snow_depth(w.xz)*(1.-smoothstep(127.,273.,dist));
		drift_tilt=snow_slope(w.xz,dist);
	}
	VERTEX.y = w.y; wp = w; NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec2 p = wp.xz; float e = mix(.91,2.,smoothstep(41.,83.,length(VERTEX)));
	vec3 n = normalize(vec3(hgt(p - vec2(e, 0.0)) - hgt(p + vec2(e, 0.0)), 2.0 * e, hgt(p - vec2(0.0, e)) - hgt(p + vec2(0.0, e))));
	float n1 = texture(noise_tex, p * 0.21).r, n2 = texture(noise_tex, p * 0.047).r, n3 = texture(noise_tex, p * 0.9).r;
	vec2 q = p + (vec2(n1, n2) - 0.5) * 0.9;
	float dist=length(VERTEX);
	vec4 scan=turf_scan(p,dist);
	float leafy=scan.r/sward_mean.r;
	// Broken margins: crumbs near the walker, a plain wandering line far off.
	float close=1.-smoothstep(9.,46.,dist);
	float bite=(n3-.5)*.31+(n1-.5)*.17+(scan.r-sward_mean.r)*.31*close;
	float crisp=mix(.13,.047,close);
	vec2 ragged=p+(vec2(n3,n1)-.5)*.47+(scan.gb-.5)*.11*close;
	vec3 a = inner_grid(q) ? texture(splat1,suv(q)).rgb : texture(city_splat1,ouv(q)).rgb;
	vec3 b = inner_grid(p) ? texture(splat2,suv(p)).rgb : texture(city_splat2,ouv(p)).rgb;
	float pavers=street_mask(p).g;
	if(close>.4 && abs(pavers-.5)<.47){
		// Smooth the steps of the survey where a slab is cut on a slant.
		const vec2 k=vec2(.41,-.41);
		pavers=.2*(pavers+street_mask(p+k.xx).g+street_mask(p+k.xy).g+street_mask(p+k.yx).g+street_mask(p+k.yy).g);
	}
	float road = smoothstep(.5-crisp,.5+crisp,a.r+bite), stone = smoothstep(.5-crisp*.7,.5+crisp*.7,pavers+bite*.05), dirt = smoothstep(.5-crisp*3.1,.5+crisp*3.1, a.b + (n1 - 0.5) * 0.46+bite*.72);
	float yard=yard_weight(p);
	if(yard>.0){
		vec3 detail=texture(linden,yard_uv(mix(p,ragged,.6))).rgb;
		float fringe=mix(n3,n1,.29)-.5;
		road=mix(road,smoothstep(.512-crisp*1.7,.512+crisp*1.7,detail.r+.41*bite),yard);
		dirt=mix(dirt,smoothstep(.471-crisp*3.,.471+crisp*3.,detail.b+.33*fringe+.79*bite),yard);
		a=mix(a,detail,yard);
	}
	// Driveways, linking footpaths and small islands of lawn use the
	// same survey as the seats, kerbs, playgrounds and street lamps.
	float plot_lod=clamp(log2(max(.01,6.*max(length(dFdx(p)),length(dFdy(p))))),.0,2.);
	vec4 plot=fitted_plot(mix(p,ragged,.6),plot_lod);
	float sandbox=.0;
	float gym=.0;
	float yard_grit=.0;
	float passage=.0;
	if(plot.a>.001){
		vec3 sample_p=plot.rgb/max(.001,plot.a);
		plot.a=mix(plot.a,smoothstep(.5-crisp*2.,.5+crisp*2.,plot.a+bite*.31),close);
		float turf=mix(n3,n1,.312)-.5;
		// Gravel occupies both red and blue. A feathered edge between
		// sand and grass must never turn into a third, paler material.
		float gravel_mask=smoothstep(.552,.776,min(sample_p.r,sample_p.b));
		sample_p.r*=1.-gravel_mask;
		float chalky=smoothstep(.41-crisp*3.,.41+crisp*3.,sample_p.b+.23*turf+.61*bite);
		float rubber=smoothstep(.292,.51,sample_p.g)*smoothstep(.525,.804,sample_p.b);
		gym=plot.a*rubber;
		sandbox=plot.a*chalky*(1.-rubber)*(1.-gravel_mask);
		yard_grit=plot.a*gravel_mask;
		passage=plot.a*smoothstep(.29,.782,sample_p.g)*(1.-smoothstep(.12,.512,sample_p.b));
		float asphalt=smoothstep(.53-crisp*1.7,.53+crisp*1.7,sample_p.r+.38*bite);
		road=mix(road,asphalt,plot.a)+passage*(1.-asphalt);
		stone=mix(stone,.0,plot.a);
		dirt=mix(dirt,clamp(chalky+.15*turf,.0,1.),plot.a);
		a=mix(a,sample_p,plot.a);
	}
	float rolled=0.;
	// The dusty car park opposite the mosque meets the new asphalt in one line.
	if(p.x>1015. && p.x<1129. && p.y>-150. && p.y<-108.){
		vec2 laid=embankment_laid(p);
		float open_side=smoothstep(-3.6,-3.3,laid.y)*(1.-smoothstep(5.3,6.1,laid.y+(n1-.5)*.7));
		float beyond=open_side*(1.-laid.x)*smoothstep(1021.5,1022.5,p.x);
		float black=open_side*laid.x;
		rolled=beyond;
		road=mix(mix(road,0.,beyond),1.,black);
		dirt=mix(mix(dirt,1.,beyond),0.,black);
		stone*=1.-max(black,beyond);
		a.r=mix(mix(a.r,0.,beyond),1.,black);
		a.b=mix(mix(a.b,1.,beyond),0.,black);
	}
	// Sloping cuts either side of a graded footway stay planted.
	float grade = smoothstep(.871,.962,n.y);
	if(p.x>323. && p.x<568. && p.y> -340. && p.y<83.){
		road *= grade;
		stone *= grade;
	}
	float edge = smoothstep(0.03, 0.4, a.r) * (1.0 - road);                 // sandy verge of a road
	float wood = smoothstep(0.35, 0.75, b.r + (n2 - 0.5) * 0.5);
	float fresh_bank=.0;
	if(p.x>280. && p.x<379. && p.y< -111. && p.y> -186.){
		float shore_level=wp.y+17.41;
		fresh_bank=smoothstep(.058,.339,shore_level+(n1-.52)*.123)*
			(1.-smoothstep(.831,1.128,shore_level))*
			smoothstep(287.,303.,p.x)*(1.-smoothstep(350.,372.,p.x));
		fresh_bank*=1.-max(road,stone);
		wood*=1.-fresh_bank;
	}
	vec3 cover=shelter(p);
	float socket=tree_socket(p);
	cover.b=max(cover.b,socket);
	// Cooler green in shade, pale spent stems on sunny high spots.
	vec4 turf_base=sward(p,n1,n2,cover.g);
	vec3 gt=sward_season(turf_base);
	float cavity=1.;
	vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
	const vec2 across=vec2(1.,0.);
	float d2=max(dirt,edge*.75*smoothstep(.3,.6,n1));
	float natural=(1.-max(road,stone))*(1.-.78*surface_state.y);
	vec2 grass_uv=p*.42;
	vec2 soil_uv=mapped_uv(h_wood,p*.31,across,eye,dist,natural*wood,.019,.386,cavity);
	vec2 dirt_uv=mapped_uv(h_dirt,p*.36,across,eye,dist,natural*d2,.0151,.388,cavity);
	// Each scan is read only where its surface shows. Coordinates are
	// settled beforehand, so the derivatives survive the branches.
	float root=smoothstep(.214,.886,cover.b+.212*(n3-.465)+.151*(n1-.45));
	float margin=road*(1.-smoothstep(.51,.63,a.r+(n1-.5)*.17))+.6*stone*(1.-smoothstep(.52,.67,pavers+(n1-.5)*.17));
	margin*=1.-plot.a;
	float litter=smoothstep(.41,.75,n3*.45+n2*.55)*(.07+.36*season_mix.z);
	// Looking down between the leaves reveals thatch and damp shade. A low
	// view meets only sunlit tips, and rows of them close up with distance.
	float low=1.-clamp(eye.y,0.,1.);
	float under=1.-smoothstep(5.,38.,dist);
	float gaps=mix(.98,.68,under*.6+.4*(1.-low*low));
	float contrast=mix(.42,.89,close);
	vec3 g=gt*gaps*max(.11,1.+contrast*(leafy-1.));
	g=mix(g,g*vec3(1.49,1.24,1.21),smoothstep(.31,.83,scan.a)*.62);
	if(litter>.01 && natural>.01)g=mix(g,texture(t_grass,grass_uv).rgb*(.43+.2*season_mix.z)*gaps,litter);
	// Tussocks a few paces wide still read from across the water.
	g*=.93+.11*(n1-.5)+.13*(n3-.5)+.14*n2;
	vec3 tw=vec3(.108,.079,.046);
	vec3 wood_n=vec3(.5,.5,1.);
	float wood_r=.93;
	if(max(wood,root)>.004){
		tw=mix(texture(t_wood,soil_uv).rgb,texture(t_wood,p.yx*.113).rgb,.316)*vec3(.844,.79,.675);
		float moss=smoothstep(.42,.62,n2*.6+n1*.4);
		tw=mix(tw,gt*(.31+.62*leafy),.297+.441*moss);
		wood_n=texture(n_wood,soil_uv).xyz;
		wood_r=texture(r_wood,soil_uv).r;
	}
	vec3 c=mix(g,tw,wood);
	vec3 turf_n=vec3(scan.gb,1.);
	vec3 dn=mix(turf_n,wood_n,wood);
	float r=mix(.913,wood_r,wood);
	// Fallen leaves of the scan belong to autumn. At other times the same
	// relief is trodden loam, greyer where feet have polished it.
	vec3 td=vec3(.17,.125,.047);
	vec3 dirt_n=vec3(.5,.5,1.);
	float loam=max(max(d2,root),max(dirt,margin));
	if(max(loam,b.b)>.004 || sandbox>.004){
		td=texture(t_dirt,dirt_uv).rgb*vec3(1.12,.98,.80);
		dirt_n=texture(n_dirt,dirt_uv).xyz;
	}
	td=mix(mix(vec3(.151,.121,.083),vec3(.176,.157,.127),n2)*(.21+5.9*dot(td,vec3(.333))),td,.13+.76*season_mix.z);
	td=mix(td,tw,.35*wood);
	c=mix(c,td,d2);
	dn=mix(dn,dirt_n,d2);
	float loose=natural*smoothstep(.27,.747,n3*.51+n1*.335+n2*.155)*max(edge,d2*.455);
	vec2 gravel_uv=mapped_uv(h_gravel,p*.583,across,eye,dist,loose,.0173,.69,cavity);
	if(loose>.017){
		vec3 grit=texture(t_gravel,gravel_uv).rgb*vec3(.373,.331,.274);
		c=mix(c,grit,loose);
		dn=mix(dn,texture(n_gravel,gravel_uv).xyz,loose);
		r=mix(r,.334+texture(r_gravel,gravel_uv).r,loose);
	}
	// Scarce grass and exposed roots directly underneath the trunks.
	c=mix(c,mix(tw,td,.72)*vec3(.819,.76,.614),root);
	dn=mix(dn,wood_n,root);
	// Pair of straight paths along the flowerbeds, with a narrow border of red pavers.
	vec2 rel = p - vec2(394.1, 198.1);
	vec2 local = vec2(dot(rel, vec2(0.731, 0.682)), dot(rel, vec2(-0.682, 0.731)));
	float lane = abs(abs(local.x) - 7.50);
	float boulevard = smoothstep(25.0, 29.0, local.y) * (1.0 - smoothstep(211.0, 216.0, local.y));
	stone = mix(stone, 1.0 - smoothstep(1.95, 2.01, lane-bite*.13*close), boulevard * (1.0 - smoothstep(3.35, 4.0, lane)));
	float ring = length(rel);
	float apron = length(p - vec2(593.0, 66.0));
	stone = max(stone, 1.0 - smoothstep(7.10, 7.22, apron));
	// On Lenin Square the large square plates replace the herringbone bed.
	// Keep their full relief independent of the scanned interlocking bricks.
	vec2 sq=p-vec2(41.03,768.33);
	sq=vec2(dot(sq,vec2(.6843,-.72918)),dot(sq,vec2(.72918,.6843)));
	float plates=(1.-smoothstep(31.,31.5,abs(sq.x)))*smoothstep(49.,50.,sq.y)*(1.-smoothstep(153.,154.,sq.y));
	vec2 px=dFdx(p);
	vec2 py=dFdy(p);
	float before_paving=cavity;
	vec2 brick_pixel=fwidth(local)*7.9;
	vec2 paving_uv=mapped_uv(h_stone,local*.5,vec2(.731,.682),eye,dist,stone*(1.-road)*(1.-plates),.0176,.595,cavity);
	vec2 door = p-vec2(173.,1.);
	vec2 entry = vec2(door.x+door.y,door.y-door.x)*.7071068;
	if(stone>.004){
		vec3 ts = texture(t_stone, paving_uv).rgb;
		float band = (1.0 - smoothstep(0.12, 0.139, abs(lane - 1.60))) * boulevard;
		float radius = min(abs(ring - 12.1), abs(ring - 20.5));
		band = max(band, 1.0 - smoothstep(0.29, 0.33, radius));
		vec3 granite = mix(vec3(0.35, 0.325, 0.29), vec3(0.285, 0.118, 0.076), band);
		// A measured bond replaces both the colour and the relief of the
		// generic pavers. Axes are expressed in world XZ, sizes in metres.
		vec2 quay=p-vec2(593.,66.);
		mat2 axes=mat2(vec2(.707,.707),vec2(.707,-.707));
		vec2 local_m=transpose(axes)*quay;
		vec2 pitch=vec2(.411);
		bool stagger=false;
		float placed=1.-smoothstep(14.,21.,apron);
		if(placed>.0){
			vec2 grid=local_m/pitch;
			float red=mix(mod(floor(grid.x)+floor(grid.y),2.),.5,smoothstep(.35,1.14,max(fwidth(grid.x),fwidth(grid.y))));
			vec3 tile=mix(vec3(.435,.419,.379),vec3(.29,.146,.119),red);
			if(apron<8.4){
				float pit=min(distance(p,vec2(586.4,64.7)),distance(p,vec2(598.5,64.8)));
				stone*=smoothstep(.85,.91,pit);
				float edge=1.-smoothstep(.034,.074,abs(pit-.95));
				tile=mix(tile,vec3(.44,.411,.338)*(.81+.3*n1),edge);
			}
			granite=mix(granite,tile,placed);
		}
		// Lenin Square: broad salmon and graphite stripes continue the lines
		// of the allees on each side of the statue, down to Leningradskaya.
		if(plates>.001) {
			float strip=1.-smoothstep(3.83,3.98,abs(abs(sq.x)-14.59));
			vec3 slate=mix(vec3(.47,.229,.182),vec3(.18,.166,.156),strip);
			slate=mix(slate,vec3(.6,.498,.378),smoothstep(27.5,27.7,abs(sq.x)));
			granite=mix(granite,slate,plates);
			axes=mat2(vec2(.6843,-.72918),vec2(.72918,.6843));
			local_m=sq;
			pitch=vec2(.612);
			placed=plates;
		}
		if(sq.x > -157. && sq.x<436. && abs(sq.y+133.)<12.) {
			float local_d = abs(sq.y+133.);
			float redstone = smoothstep(4.65,4.76,local_d)*(1.-smoothstep(8.7,9.,local_d));
			float swan = length(p-vec2(-59.1,680.5));
			granite=mix(granite,vec3(.342,.183,.137),redstone*smoothstep(13.,17.,swan));
			granite=mix(granite,vec3(.21,.148,.115),1.-smoothstep(.162,.207,abs(swan-11.94)));
		}
		if(sq.x > -183. && sq.x<419. && abs(sq.y+133.)<26.) {
			vec2 al = sq+vec2(0.,133.);
			bool square = al.x<64. || al.x>211.;
			axes=mat2(vec2(.6843,-.72918),vec2(.72918,.6843));
			local_m=al;
			pitch=square?vec2(.195,.145):vec2(.558,.549);
			stagger=true;
			placed=1.;
			if(square){
				float golden=1.-smoothstep(.355,.424,abs(mod(al.x-al.y*.54,18.)-9.));
				vec3 belt=mix(vec3(.286,.271,.243),vec3(.529,.401,.234),golden);
				granite=mix(granite,belt,smoothstep(13.,14.,length(p-vec2(-59.1,680.5))));
			}
		}
		vec2 victory = vec2(dot(rel,vec2(.72235,.691525)),dot(rel,vec2(.691525,-.72235)));
		if(victory.x>56. && victory.x<794. && abs(victory.y)<14.6) {
			float red_band=1.-smoothstep(1.38,1.66,abs(mod(victory.x,20.)-10.));
			float edge_band=smoothstep(.4,.6,abs(victory.y));
			float sides=smoothstep(4.32,4.52,abs(victory.y));
			float redlevel= victory.x<295.? max(.42*red_band,smoothstep(6.7,6.9,abs(victory.y))):
				(victory.x<558.?max(.83*sides,.79*red_band*edge_band):.87);
			granite=mix(vec3(.421,.386,.319),vec3(.347,.154,.106),redlevel);
			axes=mat2(vec2(.72235,.691525),vec2(.691525,-.72235));
			local_m=victory;
			pitch=vec2(.238,.117);
			stagger=true;
			placed=1.;
		}
		// Brick-pattern walks and the inset diamonds on the college forecourt.
		vec2 hall = p-vec2(257.76,40.14);
		vec2 court_xy = vec2(dot(hall,vec2(.72973,.68373)),dot(hall,vec2(-.68373,.72973)));
		if(court_xy.y>-.6 && court_xy.y<40. && abs(court_xy.x)<18.76) {
			vec2 cell=abs(mod(court_xy+vec2(3.55,3.98),vec2(7.10))-3.55);
			float diamond=abs(max(cell.x,cell.y)-1.85);
			float redstone=max(1.-smoothstep(.27,.29,diamond),1.-smoothstep(.43,.48,max(cell.x,cell.y)));
			granite=mix(vec3(.402,.37,.325),vec3(.408,.142,.093),redstone);
			axes=mat2(vec2(.72973,.68373),vec2(-.68373,.72973));
			local_m=court_xy;
			pitch=vec2(.25,.125);
			stagger=true;
			placed=1.;
		}
		vec2 gallery = p-vec2(512.83,190.9);
		vec2 portico=vec2(dot(gallery,vec2(.7372,.6758)),dot(gallery,vec2(-.6758,.7372)));
		vec2 campus=p-vec2(-39.7,565.17);
		vec2 entrance=vec2(dot(campus,vec2(.669,-.7433)),dot(campus,vec2(.7433,.669)));
		bool technical = abs(entrance.x)<8.7 && entrance.y>-.1 && entrance.y<11.;
		if((abs(portico.x)<14.6 && portico.y>-.5 && portico.y<7.9) ||
			 (portico.x>16.6 && portico.x<26.54 && portico.y>-21.84 && portico.y<7.6) || technical) {
			vec2 q = technical ? entrance : portico;
			vec2 units=vec2(q.x+q.y,q.y-q.x)*2.34;
			float alt=mod(floor(units.x)+floor(units.y),2.);
			alt=mix(alt,.5,smoothstep(.28,1.08,fwidth(units.y)));
			granite=mix(vec3(.56,.506,.422),vec3(.378,.142,.099),alt);
			vec2 across_ = technical ? vec2(.9986,-.0525) : vec2(.0434,.9991);
			axes=mat2(across_,vec2(-across_.y,across_.x));
			pitch=vec2(.3021824);
			local_m=units*pitch;
			placed=1.;
		}
		// Two-colour inlay under the white snow leopard. The long beige walk
		// leads over the stream. The playground has a soft ochre surface.
		if(p.x>906. && p.x<1158. && p.y> -117. && p.y<83.) {
			vec2 centre=p-vec2(1027.13,-5.684);
			float plaza=length(centre);
			vec2 pad=p-vec2(1049.8,-75.12);
			pad=abs(vec2(dot(pad,vec2(.96457,-.26384)),dot(pad,vec2(.26384,.96457))));
			float playground=max(pad.x-8.28,pad.y-6.02);
			vec3 baked=mix(vec3(.551,.484,.379),vec3(.354,.139,.088),smoothstep(4.884,4.92,plaza));
			granite=mix(vec3(.498,.422,.343),baked,1.-smoothstep(13.45,13.55,plaza));
			granite=mix(granite,vec3(.359,.234,.149),1.-smoothstep(.0,.08,playground));
			axes=mat2(vec2(1.,.0),vec2(.0,1.));
			local_m=centre;
			pitch=vec2(.291,.154);
			stagger=true;
			placed=1.;
		}
		// Pink and grey half-metre slabs in a chequer on the dam and round the
		// pond, the same as on the walk below the lighthouse.
		float salmon=by_shore(p) ? texture(shore_surface,shore_uv(p)).b : 0.;
		if(salmon>.0){
			axes=mat2(vec2(.667,-.745),vec2(.745,.667));
			local_m=transpose(axes)*p;
			pitch=vec2(.5);
			vec2 field=local_m/pitch;
			float wide=max(fwidth(field.x),fwidth(field.y))*.62;
			float grey=mix(mod(floor(field.x)+floor(field.y),2.),.5,smoothstep(.28,1.08,wide));
			vec3 blocks=mix(vec3(.386,.242,.189),vec3(.3,.273,.235),grey);
			granite=mix(granite,blocks,salmon);
			placed=max(placed,salmon);
		}
		float brick=paver_tone(paving_uv)*(1.-smoothstep(.18,.88,max(brick_pixel.x,brick_pixel.y)));
		float surface=(.48+2.6*neutral_paver(ts))*(1.+.194*brick+.114*(n1-.5));
		vec3 masonry_n=world_normal(texture(n_stone,paving_uv).xyz,vec2(.731,.682));
		float finish=.779+2.32*(texture(r_stone,paving_uv).r-.935)+.116*brick;
		if(placed>.001){
			vec2 footprint=.79*(abs(transpose(axes)*px)+abs(transpose(axes)*py));
			vec2 units=local_m/pitch;
			if(stagger)units.x+=.5*mod(floor(units.y),2.);
			vec4 flecks=textureGrad(aggregate,p*.797,px*.797,py*.797);
			vec3 relief=laid_surface(units,pitch,footprint,flecks,vec3(n1,n2,n3),placed,granite);
			masonry_n=mix(masonry_n,vec3(.5+(axes*relief.xy)*vec2(1.,-1.)+(flecks.rg-.5)*.216,1.),placed);
			finish=mix(finish,.855+.131*(n1-.5)+.086*relief.z,placed);
			cavity=mix(cavity,before_paving*(1.-.171*relief.z*stone),placed);
			surface=mix(surface,.813+.151*salmon,placed);
		}
		granite*=surface*(1.+vec3(.065,.012,-.079)*(n2-.5));
		c = mix(c, granite * (0.87 + 0.26 * n2), stone);
		dn=mix(dn,masonry_n,stone);
		r=mix(r,finish,stone);
		// Even pale pavers before the gates of Osipenko 2 and 4. The shared
		// scan repeats broad dark courses every two metres, so leave it out.
		if(p.x>-163.6 && p.x<-146. && p.y>-21.9 && p.y<-7.4){
			vec2 bond=vec2(dot(p,vec2(.949,-.316)),dot(p,vec2(.316,.949)))/vec2(.2,.1);
			float wide=max(length(dFdx(p)),length(dFdy(p)))*10.;
			bond.x+=.5*mod(floor(bond.y),2.);
			float cast_=fract(52.982*fract(dot(floor(bond),vec2(.06711,.00584))));
			vec2 rim=abs(fract(bond)-.5);
			float joint=max(smoothstep(.455,.495,rim.x),smoothstep(.41,.49,rim.y))*(1.-smoothstep(.2,.7,wide));
			vec3 pale=vec3(.355,.338,.312)*(.95+.1*mix(cast_,.5,smoothstep(.3,1.,wide))-.34*joint)*(.95+.1*n3);
			c=mix(c,pale,stone);
			dn=mix(dn,vec3(.5,.5,1.),.88*stone);
			r=mix(r,.86,stone);
			cavity=mix(cavity,1.,stone);
		}
	}
	// Break up repeated crack patterns across service roads and parking aprons.
	float patch = smoothstep(0.35, 0.69, n2 * 0.76 + n1 * 0.24);
	vec2 bend=p+vec2(n1-.5,n2-.5)*.182;
	vec2 r1=mapped_uv(h_road,bend*.184,across,eye,dist,road*(1.-patch),.0037,.627,cavity);
	vec2 r2 = vec2(dot(bend,vec2(.751,.66)),dot(bend,vec2(-.66,.751))) * 0.142 + .137;
	r2=mapped_uv(h_road,r2,vec2(.751,.66),eye,dist,road*patch,.00286,.627,cavity);
	float commons=family_amount(p);
	float tarmac=max(road,max(commons,stone*float(p.y< -18. && p.y> -322. && p.x>-495. && p.x<370.)));
	vec3 tr=vec3(.1);
	vec3 road_n=vec3(.5,.5,1.);
	if(tarmac>.004){
	tr = mix(texture(t_road, r1).rgb, texture(t_road, r2).rgb, patch);
	road_n=texture(n_road,r1).xyz;
	tr=weathered_road(tr,p,n1,n2,n3);
	// Yard west of the sports hall: bleached slabs to the south, greyer asphalt north.
	if(p.x>390. && p.x<448. && p.y>-207. && p.y<-144.)
		tr=mix(tr,vec3(.243,.229,.212)*(.76+.46*n3),.34+.33*smoothstep(-1.5,1.5,p.y+188.-.22*(p.x-396.)));
	}
	// Osipenko was resurfaced: even grey asphalt between the two kerbs,
	// without the old cracks (photographs of May 2026).
	float renewed=0.;
	if(road>.004 && p.x>-186. && p.x<137. && p.y> -17. && p.y<23.){
		float axis_z=p.x< -150.92?mix(.118,-7.08,clamp((p.x+168.654)/17.734,0.,1.)):mix(-7.08,1.33,(p.x+150.92)/285.34);
		renewed=(1.-smoothstep(3.02,3.38,abs(p.y-axis_z)))*smoothstep(-172.,-165.,p.x)*(1.-smoothstep(130.,137.,p.x));
		renewed=max(renewed,1.-smoothstep(17.,24.,length(p-vec2(-164.,1.))));
		vec3 laid=vec3(.256,.243,.231)*(.84+.17*n1+.12*n2+.06*n3);
		tr=mix(tr,laid,.88*renewed);
	}
	if(road>.004 && p.x>508. && p.x<1131. && p.y>-151. && p.y<5.){
		vec2 lane=embankment_laid(p);
		float black=lane.x;
		if(black>.0){
			// Fine even grain, mid grey. Tyres have rolled two paler tracks
			// into each lane; dust stays along the seam and the edges.
			float off=abs(lane.y+(n2-.5)*.34);
			float wheel_run=exp(-pow((off-1.15)/.36,2.))+exp(-pow((off-2.75)/.4,2.));
			float seam=1.-smoothstep(.03,.03+max(.05,.62*fwidth(p.x)+.62*fwidth(p.y)),abs(lane.y+(n1-.5)*.05));
			vec3 laid=vec3(.077,.0745,.0705)*(.86+.13*n1+.1*n2+.1*n3);
			laid*=1.+wheel_run*(.24+.2*n1);
			laid=mix(laid,vec3(.205,.196,.18),.3*seam+.34*smoothstep(3.1,4.1,off)*(.5+.6*n1));
			tr=mix(tr,laid,.94*black);
			renewed=max(renewed,black);
		}
	}
	// Korchagina: worn asphalt under pale dust, bare patches where it has gone.
	if(road>.004 && p.x>1143. && p.x<1445. && p.y>2. && p.y<108.){
		vec2 turn[7]=vec2[7](vec2(1146.3,18.2),vec2(1229.6,36.7),vec2(1282.6,71.),vec2(1290.7,76.2),vec2(1335.7,84.6),vec2(1372.4,95.7),vec2(1440.6,102.));
		float off=99.;
		for(int k=0;k<6;k++){
			vec2 u=p-turn[k],v=turn[k+1]-turn[k];
			off=min(off,length(u-v*clamp(dot(u,v)/dot(v,v),0.,1.)));
		}
		float dusty=(1.-smoothstep(5.,9.,off))*smoothstep(1145.,1152.,p.x);
		vec3 worn=mix(vec3(.345,.305,.248),vec3(.255,.236,.208),smoothstep(.42,.68,n2))*(.82+.2*n1+.16*n3);
		tr=mix(tr,worn,.8*dusty);
	}
	// Green rubber mat of the playground on the wooded hill (tools/hill_pad.py).
	// Its margin and the climb from the fair are as pale as the walks by the rides.
	if(p.x>105. && p.x<256. && p.y>-540. && p.y<-375.)tr=mix(tr,vec3(.232,.21,.194)*(.79+.4*n3),.55);
	if(p.x>194. && p.x<230. && p.y>-483. && p.y<-453.)tr=hill_mat(p,tr,n1,n2,n3);
	if(entry.y>25.2 && entry.y<31. && abs(entry.x)<.235) {
		float line = 1.-smoothstep(.046,.063,abs(abs(entry.x)-.111));
		tr = mix(tr,vec3(.73,.697,.589),line*.84);
	}
	// Smooth park asphalt and the salmon-grey tiled corner below the rope course.
	float park_asphalt=0.;
	if(stone>.004 && p.x>-495. && p.x<370. && p.y< -18. && p.y> -322.){
		float west_walk=smoothstep(-486.,-453.,p.x)*(1.-smoothstep(-117.,-84.,p.y));
		west_walk=max(west_walk,smoothstep(-498.,-471.,p.x)*(1.-smoothstep(-143.,-122.,p.x))*(1.-smoothstep(-31.,-19.,p.y)));
		float gate=1.-smoothstep(5.3,6.5,abs(entry.x));
		float forest=max(west_walk,gate*smoothstep(176.,196.,p.x));
		forest=max(forest,smoothstep(148.,172.,p.x)*(1.-smoothstep(-96.,-81.,p.y)));
		forest*=1.-smoothstep(312.,346.,p.x);
		if(p.x<79. && p.y< -167.)forest*=smoothstep(51.,80.,p.x);
		if(p.x>84. && p.x<125. && p.y< -180.)forest*=smoothstep(12.,17.,length(p-vec2(105.,-212.)));
		vec3 park_grain=texture(t_road,p.yx*.74).rgb;
		vec3 asphalt=mix(tr,park_grain*1.43,.347)*vec3(1.12,1.061,1.);
		c=mix(c,asphalt,forest*stone);
		dn=mix(dn,road_n,forest*stone);
		float corner=park_limit(p)>.01 ? texture(park_surface,park_uv(p)).g : 0.;
		park_asphalt=forest*stone*(1.-corner);
		garden_tiles(p,dist,eye,n1,corner*stone,c,dn,r,cavity);
	}
	if(commons>.0){
		vec3 play=texture(park_family,family_uv(p)).rgb;
		// The rubber was trimmed with a knife, the older asphalt crumbles.
		float mat_=play.r;
		play.g=smoothstep(.72-crisp*1.6,.72+crisp*1.6,play.g);
		play.r=mix(smoothstep(.5-crisp*2.,.5+crisp*2.,texture(park_family,family_uv(ragged)).r+bite*.53),mat_,play.g);
		play.g*=smoothstep(.86,.98,mat_);
		float sealed=play.r*commons;
		vec3 paving=mix(mix(tr*.974,vec3(.232,.21,.194)*(.79+.4*n3),.64),vec3(.269,.233,.215)*(.817+.35*n3),smoothstep(79.,85.,p.x)*(1.-smoothstep(35.,38.,length(p-vec2(103.,-218.)))));
		// Granular rubber binder, lighter at worn spots with scattered
		// coloured granules. The sub-pixel pattern filters away at a distance.
		vec2 chips_uv=p*1.263+vec2(n1,n2)*.074;
		vec3 chips=texture(t_road,chips_uv).rgb;
		float granules=clamp(dot(chips,vec3(.951,2.573,.476)),.083,.937);
		float wear=.817+.208*n1+.149*n3+.856*(granules-.452);
		vec3 soft_mat=vec3(.129,.177,.092)*wear;
		soft_mat+=vec3(.023,.026,.008)*smoothstep(.391,.689,n2*.71+n3*.29);
		paving=mix(paving,soft_mat,play.g);
		c=mix(c,paving,sealed);
		vec3 smooth_n=texture(n_road,chips_uv).rgb;
		dn=mix(dn,mix(road_n,smooth_n,play.g*.935),sealed);
		cavity=mix(cavity,1.,sealed*.714);
		r=mix(r,.915+.119*(granules-.482),sealed);
	}
	// The old forecourt of the college is bleached and dusty.
	if(road>.004 && by_shore(p))tr=mix(tr,tr*1.34+vec3(.05,.041,.027),texture(shore_surface,shore_uv(p)).b);
	c = mix(c, tr, road);
	if(road>.004){
		vec3 asphalt_n = texture(n_road, r2).xyz;
		asphalt_n.xy=mat2(vec2(.751,-.66),vec2(.66,.751))*(asphalt_n.xy-.5)+.5;
		dn = mix(dn, mix(road_n, asphalt_n, patch), road);
	}
	r = mix(r, 0.835 + patch * 0.094, road);
	dn=mix(dn,vec3(.5,.5,1.),.72*renewed*road);
	cavity=mix(cavity,1.,.8*renewed*road);
	osipenko_pavers(entry,dist,eye,n1,n3,stone*(1.-road),c,dn,r,cavity);
	// Pale trodden ground of Sovetskaya and Pervomayskaya.
	if(dirt>.004 && p.x>890. && p.x<1432. && p.y>-345. && p.y<-90.)
		c=mix(c,c*.7+vec3(.262,.214,.152)*(.78+.24*n1+.2*n3),dirt*(1.-road)*(1.-stone)*.9);
	// Buff and pink concrete tiles along Kutuzova (panoramas of 2025).
	if(stone>.004 && p.x>-840. && p.x<-300. && p.y>690. && p.y<836. && (p.x<-560. || p.y>786.))
		c=mix(c,c*vec3(1.31,1.07,.87),stone*(1.-road)*.85);
	// Pink and cream tiles before the garages of Druzhby Narodov 9-12 (May 2025).
	if(stone>.004 && p.x>1240. && p.x<1302. && p.y>-414. && p.y<-362.){
		vec2 tile=vec2(dot(p,vec2(.282,-.959)),dot(p,vec2(.959,.282)))/.2;
		float wide=max(fwidth(tile.x),fwidth(tile.y))*.62;
		float rosy=mix(mod(floor(tile.x)+floor(tile.y),2.),.5,smoothstep(.28,1.08,wide));
		vec2 gap=abs(fract(tile)-.5);
		float joint=smoothstep(.46,.495,max(gap.x,gap.y))*(1.-smoothstep(.1,.5,wide));
		vec3 laid_=mix(vec3(.47,.41,.33),vec3(.42,.27,.21),rosy)*(.9+.12*n1+.1*n2-.3*joint);
		// No. 11 has paler grey-white slabs, no. 10 weathered cream ones.
		float plain=1.-smoothstep(9.,11.,min(length(p-vec2(1258.6,-405.2)),length(p-vec2(1274.8,-378.9))));
		laid_=mix(laid_,mix(vec3(.6,.565,.49),vec3(.41,.385,.34),rosy*.62)*(.88+.14*n1+.1*n2-.26*joint),.85*plain);
		c=mix(c,laid_,stone*(1.-road)*.94);
	}
	// Beige slabs of the round court at Leningradskaya 57.
	if(stone>.004 && p.x>-64. && p.x<-10. && p.y>1062. && p.y<1152.)
		c=mix(c,c*vec3(1.27,1.1,.84),stone*(1.-road)*.9);
	// The path from the crossing to no. 18 is pinker than the footways.
	if(stone>.004 && p.x>-731. && p.x<-707. && p.y>788. && p.y<814.)
		c=mix(c,c*vec3(1.3,1.06,.95),stone*(1.-road));
	float beach = smoothstep(572.0, 585.0, p.x) * (1.0 - smoothstep(821.0, 842.0, p.x))
		* smoothstep(46.0, 54.0, p.y) * (1.0 - smoothstep(167.0, 180.0, p.y));
	float sand = smoothstep(0.26, 0.75, b.b + (n1 - 0.5) * 0.28) * (1.0 - max(stone, road));
	float wet = 1.0 - smoothstep(-21.22, -20.89, wp.y + n1 * 0.07);
	vec2 sand_uv=mapped_uv(h_sand,p*.35,across,eye,dist,max(max(sand*beach,sandbox),dirt*yard),.0174,.519,cavity);
	bool lakeside=p.x>146. && p.x<379. && p.y > -186. && p.y< -90.;
	vec3 grains=vec3(.22,.168,.105);
	vec3 sand_n=vec3(.5,.5,1.);
	if(lakeside || commons>0. || max(sand,max(sandbox,dirt))>.004){
		grains=texture(t_sand,sand_uv).rgb;
		sand_n=texture(n_sand,sand_uv).xyz;
	}
	vec3 sand_color = (grains * vec3(1.38, 1.48, 1.67)+vec3(.135,.119,.091)) * (0.83 + n2 * 0.36);
	// Late waves wash fine sand from the upper bank. Break up repeated
	// pockets of dark grains and keep a damp, irregular high-water mark.
	if(sand*beach>.01) {
		vec2 comb=vec2(dot(p,vec2(.731,-.682)),dot(p,vec2(.682,.731)))*.227;
		vec3 bed=texture(t_sand,comb).rgb;
		float exposed=smoothstep(.24,.76,n2*.68+n1*.32);
		float drift=.224+.417*exposed;
		sand_color=mix(sand_color,(bed*vec3(1.43,1.52,1.67)+vec3(.156,.136,.092))*(.79+.427*n2),drift);
		float rise=wp.y+21.32+.076*(n3-.5)+.154*(n1-.5)+.105*(bed.g-.175);
		float wash=1.-smoothstep(.024,.121,rise);
		float line=1.-smoothstep(.006,.034,abs(rise-.096));
		float silt=smoothstep(.138,.304,grains.r+.17*(n3-.5));
		sand_color*=1.-.196*wash-.213*line*(1.-silt);
		sand_n.xy=mix(sand_n.xy,vec2(.5),.41*wash);
	}
	vec3 edge_color=td*.85;
	if(commons>.0){
		float play_sand=texture(park_family,family_uv(p)).b;
		c=mix(c,grains*vec3(.96,.83,.642)*(.891+.22*n1),play_sand*commons);
		dn=mix(dn,sand_n,play_sand*commons);
	}
	if(p.x>146. && p.x<330. && p.y > -170. && p.y< -90.){
		float silty=1.-smoothstep(241.,254.,p.x);
		float soggy=1.-smoothstep(-10.59,-10.16,wp.y+.104*n1);
		vec3 lakebank=mix(g*.774,td*vec3(.951,.842,.703),smoothstep(.315,.767,n2*.39+n1*.61));
		edge_color=mix(lakebank,mix(g*.853,td*vec3(.821,.756,.703),smoothstep(.234,.588,n2*.36+n3*.35+n1*.29)+.136)*(1.022-.678*soggy),silty);
		r=mix(r,.286,silty*soggy*sand);
	}
	c = mix(c, mix(edge_color, sand_color * (1.0 - 0.44 * wet), beach), sand);
	dn = mix(dn, sand_n, sand * beach);
	if(fresh_bank>.0) {
		c=mix(c,g*vec3(.89,1.02,.95),fresh_bank);
		dn=mix(dn,turf_n,fresh_bank);
	}
	if(p.x>280. && p.x<379. && p.y< -111. && p.y> -186.){
		// Wash of the waves: dark silt, then drying sand and rootlets.
		float rise=wp.y+17.41+(n1-.5)*.15+(n3-.5)*.09;
		float wash=(1.-smoothstep(.13,.31,rise+(scan.r-.4)*.13))*(1.-max(stone,road));
		vec3 silt=mix(vec3(.121,.104,.078),vec3(.077,.071,.053),n1)*(.27+3.9*dot(grains,vec3(.333)));
		silt=mix(silt,texture(t_gravel,p*.71).rgb*vec3(.29,.27,.235),smoothstep(.49,.68,n3*.6+n2*.4)*.72);
		float damp_=1.-smoothstep(.015,.16,rise);
		c=mix(c,silt*(1.-.51*damp_),wash);
		dn=mix(dn,sand_n,wash);
		r=mix(r,mix(.86,.41,damp_),wash);
	}
	r = mix(r, 0.33, sand * beach * wet);
	if(sandbox+gym+yard_grit+passage>.001){
		vec3 poured=grains*vec3(1.035,.887,.726)*(.848+.171*n1+.247*n2);
		poured=mix(poured,td,.096+.068*n3);
		c=mix(c,poured,sandbox);
		dn=mix(dn,sand_n,sandbox);
		vec2 stones=p*.467;
		vec3 small_gravel=texture(t_gravel,stones).rgb;
		c=mix(c,small_gravel*vec3(.974,.881,.791),yard_grit);
		dn=mix(dn,texture(n_gravel,stones).rgb,yard_grit);
		vec2 chips=p*1.638;
		float grain=texture(t_road,chips).r;
		vec3 pad=mix(vec3(.096,.117,.103),vec3(.168,.185,.166),n2)*(.864+grain*.913);
		c=mix(c,pad,gym);
		dn=mix(dn,mix(vec3(.5,.5,1.),texture(n_road,chips).rgb,.66),gym);
		c=mix(c,c*vec3(1.03,1.04,1.06)+vec3(.021+.018*n1),passage);
		r=mix(r,.899,max(passage,gym));
	}
	// Light river sand on the yard, darker wear under the moving equipment.
	if(p.x>8. && p.x<29. && p.y>40. && p.y<61.){
		float pad=dirt*(1.-smoothstep(.795,1.08,length((p-vec2(19.3,50.31))/vec2(9.8,11.3))));
		float digging=1.-smoothstep(.32,1.27,length(p-vec2(21.3,52.46)));
		digging+=1.-smoothstep(.5,2.1,length((p-vec2(23.4,45.21))*vec2(1.71,.76)));
		vec3 exposed=grains*vec3(1.17,.852,.594)*(.856+.275*n1+.27*n2);
		c=mix(c,mix(exposed,td,.25+.153*digging),pad);
		dn=mix(dn,sand_n,pad);
	}
	float ao = mix(1.,.843,wood * (1.0 - max(dirt, max(road, stone))));
	AO=ground_light(cover)*cavity;
	AO_LIGHT_AFFECT=.192;
	
	// A plough leaves a narrow bank along the kerb, wet spoils by the
	// drainage line and two compressed tracks in the middle of a lane.
	vec3 layout=exposure_at(p);
	float open_sky=1.-smoothstep(.007,.039,layout.r);
	float verge=1.-smoothstep(.027,.211,abs(layout.b-.496));
	float wheel=road*layout.g;
	float street=smoothstep(.384,.651,layout.b)*road*(1.-renewed);
	
	float worn=wheel*clamp(.489+n1,.0,1.);
	c*=1.-.103*worn-.068*(verge*road);
	r-=.084*worn;
	// Paint fine aggregate with the roughness measured alongside the normals.
	if(dirt>.004)r+=dirt*(texture(r_dirt,dirt_uv).r-.77)*1.307;
	if(road>.004)r+=road*(mix(texture(r_road,r1).r,texture(r_road,r2).r,patch)-.77)*1.12;
	if(sand>.004)r+=sand*(texture(r_sand,sand_uv).r-.96)*1.43;
	vec2 flat_normal=(dn.xy*2.-1.)*.823;
	vec3 plain=c;
	if(max(road,max(stone,dirt))>.004)grit_at(p,dist,road,stone,wheel,verge,street,dirt,c,flat_normal,r);
	// Exposed stone comes and goes, so its tile never repeats legibly.
	c=road_finish(c,plain,road,n1,n2,n3);
	// Sun-bleached dusty asphalt: panoramas of May 2025 show it 2.6-4 times
	// lighter and warmer; the white wall in the same frames matches the game.
	// The hill playground and the sports hall yard have their own pale paving.
	float bleach=1.-max(float(p.x>105. && p.x<256. && p.y>-540. && p.y<-375.),float(p.x>390. && p.x<448. && p.y>-207. && p.y<-144.));
	c*=mix(vec3(1.),DRY_DUST,road*(1.-renewed)*bleach);
	// Suvorova between the kindergarten and its west end is paler still.
	float suv=smoothstep(-927.,-919.,p.x)*(1.-smoothstep(-751.,-743.,p.x))*smoothstep(1181.,1184.,p.y)*(1.-smoothstep(1194.,1197.,p.y));
	c*=mix(vec3(1.),vec3(1.46,1.41,1.32),road*suv);
	// Dusty light lanes of the east side: panoramas of May 2025 from
	// Oktyabrskaya to Bazarny lane and at the mouth of Inkubatornaya.
	float east_=smoothstep(1560.,1575.,p.x)*(1.-smoothstep(2780.,2795.,p.x))*smoothstep(-1010.,-995.,p.y)*(1.-smoothstep(640.,655.,p.y));
	c*=mix(vec3(1.),vec3(1.34,1.3,1.22),road*(1.-renewed)*east_);
	// Car park opposite the mosque: light grey asphalt, rolled flat and dusty.
	if(rolled>.004)c=mix(c,vec3(.315,.302,.278)*(.8+.16*n1+.12*n2+.12*n3),.9*rolled);
	// The square round the clock is driven all over and equally pale.
	if(p.x>1140. && p.x<1262. && p.y>-226. && p.y<-70.){
		float plaza=1.-smoothstep(38.,52.,length((p-vec2(1202.,-183.))*vec2(1.,1.25)));
		plaza=max(plaza,smoothstep(-150.,-140.,p.y)*(1.-smoothstep(-84.,-72.,p.y))*smoothstep(1163.,1169.,p.x-.28*(p.y+76.)-6.)*(1.-smoothstep(1246.,1256.,p.x)));
		c*=1.+road*(1.-renewed)*vec3(1.06,.91,.56)*plaza;
	}
	// Soil and bits of leaf creep in from the lawn along every open margin.
	if(margin>.01){
		float grain=texture(noise_tex,p*5.3).r*.5+scan.r*.26+n3*.24;
		c=mix(c,td*(.57+.31*leafy),margin*smoothstep(.43,.55,grain)*.71*(1.-surface_state.y));
	}
	// Trodden soil of the Osipenko yards. The scan alone falls to almost
	// black below the crowns. Damp loam keeps its brown there.
	if(yard>.0 && dirt>.004 && p.y>9.){
		float loamy=yard*dirt*(1.-max(road,stone))*(1.-sandbox);
		vec3 earth=vec3(.283,.204,.139)*(.79+.2*n1+.23*n2)*clamp(.58+1.62*dot(grains,vec3(.333))+.24*(n3-.5),.61,1.31);
		c=mix(c,earth,loamy*(.91-.63*smoothstep(8.,9.,p.x)*(1.-smoothstep(28.,29.,p.x))*smoothstep(40.,41.,p.y)*(1.-smoothstep(60.,61.,p.y))));
		r=mix(r,.93,loamy*.7);
	}
	// Fallen leaves gather below the crowns and drift over the pavement.
	float fall=season_mix.z*(1.-surface_state.y)*clamp(.31+.42*smoothstep(.35,.63,n2)+smoothstep(.02,.36,cover.g),0.,1.);
	if(fall>.01){
		vec3 leaf=texture(t_dirt,p*.471).rgb;
		vec3 more=texture(t_dirt,p.yx*vec2(.533,-.533)+.37).rgb;
		if(more.r-more.b>leaf.r-leaf.b)leaf=more;
		float fresh=smoothstep(.235,.33,leaf.r-leaf.b*1.35+.13*(n1-.5)+.09*(n3-.5));
		fresh*=fall*mix(1.,.72,max(road,stone));
		c=mix(c,leaf*vec3(1.31,.93,.71),fresh);
		flat_normal*=1.-.6*fresh;
		r=mix(r,.79,fresh);
	}
	// The long grazing reflection of a sky cubemap bypasses the real horizon.
	// Pores, loose aggregate, grass and the canopy occlude it on dry ground.
	float hard_surface=max(road,stone);
	r=clamp(r,.697-.173*wet*sand*beach,.998);
	float shine=.054+.083*hard_surface;
	float water_film=surface_state.x*open_sky;
	float flurry=surface_state.y*open_sky;
	vec2 drop=vec2(0.);
	float puddle=0.;
	if(water_film>.002){
		float flatness=smoothstep(.983,.999,n.y);
		float pools=standing_water(p,water_film,layout,n1,n2,n3);
		float hard=max(road,stone);
		
		float film=smoothstep(.075,.77,water_film)*clamp(.467+.491*n1+.221*(n3-.421),.22,.97);
		puddle=pools*flatness*smoothstep(.14,.891,water_film)*max(hard,dirt*.634);
		vec3 wet_color=mix(vec3(.663,.69,.703),vec3(.414,.448,.477),max(road,dirt));
		c*=mix(vec3(1.),wet_color,film);
		c*=1.-.31*puddle;
		// The lighter dry overlay still turns as dark as before in the rain.
		c*=1.-.24*film*renewed*road;
		r=mix(r,mix(.709,.354+.167*n3,hard),film);
		r=mix(r,.087+.064*n3,puddle);
		shine+=.106*film+.219*puddle;
		// Thin moisture on cambered, sealed asphalt catches streetlights
		// even on slopes where it would be wrong to render a level pool.
		float sheen=park_asphalt*smoothstep(.161,.917,water_film);
		c*=1.-.326*sheen;
		r=mix(r,min(r,.237+.081*n3),sheen);
		shine+=.139*sheen;
		flat_normal*=1.-.448*sheen;
		flat_normal*=1.-puddle*.953;
		if(hard>.032 && weather_state.y>.012){
			vec4 impact=rain_impacts(p,dist,TIME);
			float weight=mix(.054,.974,puddle)*hard*open_sky;
			drop=impact.xy*vec2(1.,-1.)*weight;
			EMISSION=caught_light(impact,weight);
			c*=1.-min(.47,.47*impact.w*weight);
		}
	}
	if(flurry>.018){
		vec4 field=snow_layout(p);
		float snow=ground_snow(p,eye,dist,vec3(n1,n2,n3),field,
			vec3(road,stone,dirt),cover.b,n.y,c,flat_normal,r,shine,ao);
		drop*=1.-snow;
		n=normalize(n+vec3(drift_tilt.x,.0,drift_tilt.y));
	}
	float fade = 1.0 - smoothstep(30.0, 110.0,dist);
	vec2 m = flat_normal*fade+drop;
	n=normalize(n+vec3(m.x,0.,-m.y));
	float occluded=socket*(.851+.27*n3);
	ALBEDO=c*ao*mix(1.,cavity,.523)*(1.-min(.763,.727*occluded));
	float foot=static_contact(p,CAMERA_POSITION_WORLD.xz);
	ALBEDO*=1.-.48*foot;
	AO*=(1.-.504*socket)*(1.-.692*foot);
	ROUGHNESS=clamp(r,.035,1.);
	float return_sky=(.038+.084*hard_surface)+.193*water_film*hard_surface;
	return_sky*=1.-.5*renewed*road*(1.-water_film);
	return_sky=mix(return_sky,.863,puddle);
	return_sky*=(1.-.604*min(1.,cover.g+.53*cover.r))*(1.-.716*foot);
	RADIANCE=vec4(.0,.0,.0,1.-return_sky);
	SPECULAR=clamp(shine,.028,.459);
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);

}
