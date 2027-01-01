shader_type spatial;
#include "ground.gdshaderinc"
#include "pavement.gdshaderinc"
#include "rain.gdshaderinc"
#include "snow_banks.gdshaderinc"
#include "snow_relief.gdshaderinc"
uniform int layer = 0;
uniform vec3 pigment = vec3(.715,.703,.611);
uniform sampler2D bitumen : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bitumen_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D bitumen_r : filter_linear_mipmap;
uniform sampler2D bitumen_h : filter_linear_mipmap;
uniform sampler2D cement_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D cement_h : filter_linear_mipmap;
uniform sampler2D cement_r : filter_linear_mipmap;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic;
varying vec3 world_pos;
varying vec2 road;
varying float crown;
varying float side;

// Match the actual triangle diagonal on both of the elevation grids. At low
// eye height even a centimetre of bilinear interpolation error breaks a line.
float on_triangle(vec2 p,vec2 eye) {
	bool center=inner_grid(p);
	vec2 org=center?ORG:OUTER_ORG;
	vec2 probe=center?min(p,ORG+SIZE-vec2(.001)):p;
	vec2 tile=(probe-ORG)/100.;
	vec2 tile_centre=ORG+(floor(tile)+.5)*100.;
	// The unpaged benchmark keeps the original half-metre centre plates.
	bool paged=fract(detail_grid.w)<.01;
	float step_size=center?(distance(tile_centre,eye)<103.?(paged?1.:.5):2.):4.;
	if(dense_land(probe)){
		float k=center?1.:2.;
		float span=25.*k;
		vec2 mid=org+(floor((probe-org)/span)+.5)*span;
		vec2 gap=abs(detail_grid.xy-mid);
		float edge=max(gap.x,gap.y)-span*.5;
		step_size=k*(!paged||edge<detail_grid.z*.747?.25:(edge<detail_grid.z+9.?.5:1.));
	}
	if(!center && detail_grid.z<-.1){
		vec2 mid=OUTER_ORG+(floor((p-OUTER_ORG)/200.)+.5)*200.;
		vec2 gap=abs(detail_grid.xy-mid);
		if(max(gap.x,gap.y)<100.-detail_grid.z+.001)step_size=1.;
	}
	vec2 grid=(p-org)/step_size;
	vec2 d=fract(grid);
	vec2 a=floor(grid)*step_size+org;
	if(d.x+d.y>1.){
		d=vec2(1.)-d;
		a+=vec2(step_size);
		step_size=-step_size;
	}
	return dot(vec3(hgt(a),hgt(a+vec2(step_size,0)),hgt(a+vec2(0,step_size))),
			vec3(1.-d.x-d.y,d.x,d.y));
}
float kerb_line(vec2 p,vec2 a,vec2 b) {
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
void vertex() {
	vec3 pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 axis = normalize(MODEL_MATRIX[0].xz);
	float base=on_triangle(pos.xz,MAIN_CAM_INV_VIEW_MATRIX[3].xz);
	side = VERTEX.z;
	crown=NORMAL.y;
	pos.y = base + (layer==0 ? VERTEX.y+.043 : (layer==1 ? .048 : (layer==4 ? .031 : .022)));
	if(surface_state.y>.018 && layer!=0){
		float depth=snow_depth(pos.xz);
		float limit=layer==1?.059:.031;
		pos.y+=min(depth,limit);
	}
	VERTEX.y = pos.y-MODEL_MATRIX[3].y;
	road = vec2(dot(pos.xz,axis),dot(pos.xz,vec2(-axis.y,axis.x)));
	world_pos=pos;
}
void fragment() {
	vec2 p=world_pos.xz;
	vec2 xy=road;
	float noise=texture(noise_tex,p*.9).r;
	vec3 layout=exposure_at(p);
	float dist=length(VERTEX);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world_pos);
	vec2 axis=normalize(MODEL_MATRIX[0].xz);
	vec2 lateral=vec2(-axis.y,axis.x);
	float front=smoothstep(.0,.992,crown);
	vec2 uv0=mix(vec2(xy.x,-world_pos.y),p,front)*.837;
	vec2 dx=dFdx(uv0),dy=dFdy(uv0);
	vec2 plane=relief_projection(cement_h,uv0,dx,dy,eye,(layer==0?.0057:.0039)*front,dist);
	vec3 raw=textureGrad(cement,plane,dx,dy).rgb;
	vec2 pores=(textureGrad(cement_n,plane,dx,dy).xy-.5)*vec2(1.,-1.);
	float grain=textureGrad(cement_r,plane,dx,dy).r-.77;
	float grains=clamp(.646+dot(raw,vec3(1.37,2.29,.571)),.556,1.472);
	float wear=texture(noise_tex,p*5.2).r;
	float contact=1.;
	vec2 tilt=pores*(layer==0?.91:.473);
	vec3 perturb=vec3(.0);
	float base_rough=.889;
	if(layer==0) {
		float seam=abs(fract(xy.x+.5)-.5);
		float chip = 1.-smoothstep(.006,.013,abs(seam+.014*wear-.009));
		float bevel=smoothstep(.373,.489,abs(side));
		float fade=1.-smoothstep(.016,.16,fwidth(xy.x));
		vec3 kerb=mix(vec3(.247,.246,.235),vec3(.454,.43,.379),max(0.,crown));
		ALBEDO=kerb*grains*(.763+.397*noise+.091*bevel-.586*fade*chip);
		// Limed kerbs in the bend of Kutuzova, nos. 18 to 23A.
		if(p.x>-845. && p.x<-680. && p.y>695. && p.y<840.){
			float bend=min(min(kerb_line(p,vec2(-835.,709.),vec2(-752.3,791.6)),kerb_line(p,vec2(-752.3,791.6),vec2(-713.,829.))),
				kerb_line(p,vec2(-713.,818.),vec2(-684.,818.)));
			ALBEDO=mix(ALBEDO,vec3(.71,.705,.675)*(.86+.2*noise),(1.-smoothstep(7.5,8.5,bend))*(.88-.5*smoothstep(.56,.75,noise)));
		}
		contact*=1.-.399*fade*chip;
		float soil=1.-smoothstep(-.003,.104,world_pos.y-hgt(p));
		ALBEDO*=mix(vec3(1.),vec3(.638,.592,.53),soil*(.61+.366*noise));
		float corner=sign(side)*smoothstep(.404,.496,abs(side));
		float end=-sign(fract(xy.x+.5)-.5)*smoothstep(.346,.852,chip)*fade;
		tilt+=front*(lateral*corner*.459+axis*end*.383);
		perturb=vec3(.0,smoothstep(.02,.076,world_pos.y-hgt(p))*.179,0.)*(1.-front);
	} else if (layer==1) {
		// Most neighbourhood sidewalks are dense, worn asphalt.
		// Inlaid paving is confined to the civic squares and a few forecourts.
		vec2 sw=p-vec2(41.03,768.33);
		vec2 square=abs(vec2(dot(sw,vec2(.6843,-.7292)),dot(sw,vec2(.7292,.6843))));
		float tile_area=max(1.-smoothstep(27.,29.,length(p-vec2(-59.1,680.5))),
				1.-smoothstep(25.,27.,length(p-vec2(257.76,40.14))));
		tile_area=max(tile_area,1.-smoothstep(-1.,1.,max(square.x-31.,square.y-38.)));
		vec2 uv=vec2(xy.x-xy.y,xy.x+xy.y)*1.995;
		vec2 tile=floor(uv);
		vec3 joint=slab_joint(uv,.79*fwidth(uv),vec2(.009+.004*(noise-.5)),vec2(.027));
		float dd=max(fwidth(uv.x),fwidth(uv.y));
		float interval=1.-smoothstep(.246,.732,dd);
		float mark=mod(tile.x+tile.y,2.);
		float grout=joint.z;
		float rim=smoothstep(.424,.431,abs(side));
		float stone=weather_seed(tile);
		vec3 col=mix(vec3(.348,.306,.273),vec3(.312,.202,.171),mix(.5,mark,interval));
		col=mix(col,vec3(.241,.201,.166),rim);
		col*=grains*(.893+.196*noise-.364*grout+(.184*stone-.092)*interval);
		float grain2=texture(noise_tex,p*.087).r;
		float chipped=smoothstep(.383,.51,abs(side)+(noise-.48)*.061);
		float settling=texture(noise_tex,p*vec2(.31,.59)).x;
		vec2 patched=xy*vec2(.096,.077)+.022*(noise-.5);
		float old=weather_seed(floor(patched));
		float repair=smoothstep(.616,.896,old)*(1.-smoothstep(.432,.499,max(abs(fract(patched.x)-.5),abs(fract(patched.y)-.5))));
		// Independent crack scale and aggregate variation on repaired walks.
		vec2 worn=p*.266+vec2(.047*grain2,.078*settling);
		vec2 ax=dFdx(worn);
		vec2 ay=dFdy(worn);
		vec2 wr=relief_projection(bitumen_h,worn,ax,ay,eye,.0042,dist);
		vec3 gray=textureGrad(bitumen,wr,ax,ay).rgb;
		float crack=textureGrad(bitumen_h,wr,ax,ay).r;
		float fine=textureGrad(bitumen_r,wr,ax,ay).r;
		vec2 cracks=(textureGrad(bitumen_n,wr,ax,ay).xy-.5)*vec2(1.,-1.);
		float fresh=.38*repair+.474*(1.-smoothstep(.277,.57,grain2*.52+settling*.48));
		vec3 path=mix(gray*vec3(1.195,1.203,1.239),vec3(.121,.12,.116),.29+.456*fresh);
		path*=.943+.234*(grain2-.45)+.23*(settling-.49)-.227*repair;
		path*=.872+.17*grains+.24*(wear-.35);
		contact*=mix(.655+.345*smoothstep(.193,.63,crack),1.,max(fresh,tile_area));
		tilt=mix(mix(tilt,cracks*1.59,.884-fresh*.63),tilt,tile_area);
		grain=mix(.651*(fine-.76),grain,tile_area);
		path*=vec3(1.64,1.55,1.4); // the same sun and dust as on the carriageway
		path=mix(path,vec3(.12,.094,.069)*grains,chipped*.64);
		ALBEDO=mix(path,col,tile_area);
		base_rough=.853+.069*noise-.053*repair;
		contact*=1.-.222*grout*tile_area-.107*chipped;
		vec2 bevel=joint.xy;
		tilt+=((axis-lateral)*bevel.x+(axis+lateral)*bevel.y)*.234*interval*tile_area;
		tilt+=lateral*chipped*sign(side)*.118;
	} else if (layer==4) {
		// Lowered paving and the textured yellow strip before a crossing.
		vec2 units=vec2(road.x/.18,road.y/.25);
		vec2 unit_pixel=.79*fwidth(units);
		units.x+=.5*mod(floor(units.y),2.);
		vec3 profile=slab_joint(units,unit_pixel,vec2(.013),vec2(.036));
		float seam=profile.z;
		tilt+=(axis*profile.x+lateral*profile.y)*.141;
		vec2 dome=fract(road/.071)-.5;
		float ring=length(dome);
		float bumps=1.-smoothstep(.179,.298,ring);
		float gold=(1.-smoothstep(.08,.091,abs(side+.283)));
		vec3 gray=vec3(.403,.348,.289);
		ALBEDO=mix(gray,vec3(.653,.391,.055)*(.787+.228*bumps),gold)*grains*(1.-.313*seam);
		float lip=gold*(1.-smoothstep(.025,.121,abs(ring-.239)));
		tilt+=(axis*dome.x+lateral*dome.y)*(2.577*lip)*(1.-smoothstep(.012,.065,fwidth(road.x)));
		contact*=1.-.21*lip;
	} else {
		// The paint follows the aggregate underneath. Wheel paths dull the
		// stripes, then chip the exposed stone at the end of each pass.
		vec4 stone=texture(aggregate,p/ROAD_CHIPS);
		float tread=layout.g;
		float age=texture(noise_tex,p*.157+vec2(.53,.19)).r;
		float dirty=smoothstep(.411,.528,abs(side)+.097*(wear-.412));
		float stress=.348*noise+.294*wear+.358*age+.133*tread+.157*dirty;
		float peel=smoothstep(.695,.825,stress+.254*(stone.b-.49));
		float paint=.969+.293*(noise-.5)+.171*(stone.a-.445)-.149*tread;
		vec3 line=pigment*mix(1.,grains,.31)*paint*(1.-.281*dirty);
		vec3 tar=vec3(.179,.171,.153)*(.631+.83*stone.a);
		ALBEDO=mix(line,tar,.883*peel);
		tilt=tilt*.38+(stone.rg-.5)*vec2(.424,-.424)*(.68+.497*peel);
		base_rough=.794+.063*peel-.102*tread;
		contact*=1.-.124*peel;
	}
	vec3 cover=shelter(p);
	AO=ground_light(cover)*contact;
	AO_LIGHT_AFFECT=.173;
	ALBEDO*=mix(vec3(1.),vec3(.957,.976,.957),cover.g);
	float moisture=surface_state.x*(1.-smoothstep(.007,.039,layout.r));
	float film=smoothstep(.063,.846,moisture)*(.676+.28*noise);
	ALBEDO*=(1.-.339*film)*mix(1.,contact,.37);
	ROUGHNESS=mix(clamp(base_rough+1.53*grain,.712,.972),.343+.147*noise,film);
	SPECULAR=.107+.143*film;
	float sky=.086+.207*film;
	float snow=.0;
	if(surface_state.y>.018){
		bool stone=layer==1||layer==4;
		vec3 paths=stone?vec3(.0,1.,.0):vec3(1.,.0,.0);
		float shade=1.;
		vec2 m=tilt*vec2(1.,-1.);
		vec3 noise3=vec3(texture(noise_tex,p*.21).r,texture(noise_tex,p*.047).r,noise);
		vec3 dry=ALBEDO;
		float r=ROUGHNESS,shine=SPECULAR;
		snow=ground_snow(p,eye,length(VERTEX),noise3,snow_layout(p),paths,cover.b,
			layer==0?crown:1.,dry,m,r,shine,shade);
		tilt=m*vec2(1.,-1.);
		ROUGHNESS=r;
		SPECULAR=shine;
		ALBEDO=dry*shade;
	}
	if(moisture>.174 && snow<.367 && (layer!=0 || crown>.468)){
		float pool=standing_water(p,moisture,layout,texture(noise_tex,p*.21).r,
			texture(noise_tex,p*.047).r,noise);
		pool*=smoothstep(.14,.891,moisture);
		if(layer==0)pool*=.15;
		vec4 hit=rain_impacts(p,length(VERTEX),TIME);
		float weight=mix(.054,.974,pool)*(1.-snow);
		vec2 pulse=hit.xy*weight;
		ALBEDO*=(1.-min(.47,.47*hit.w*weight))*(1.-.31*pool);
		EMISSION=caught_light(hit,weight);
		tilt=tilt*(1.-.953*pool)+pulse;
		SPECULAR+=.219*pool;
		sky=mix(sky,.863,pool);
		ROUGHNESS=mix(ROUGHNESS,.087+.064*noise,pool);
	}
	float foot=static_contact(p,CAMERA_POSITION_WORLD.xz);
	ALBEDO*=1.-.44*foot;
	AO*=1.-.67*foot;
	sky*=1.-.6*foot;
	float fade=1.-smoothstep(18.,76.,dist);
	perturb+=mix(vec3(axis.x*tilt.x,tilt.y,axis.y*tilt.x),vec3(tilt.x,.0,tilt.y),front);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*perturb*fade);
	RADIANCE=vec4(.0,.0,.0,1.-sky*(1.-.577*cover.g));
}
