shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "ground.gdshaderinc"
// Six growth habits of game/nature/hedgerow.gd, stored in COLOR.b, so that
// all of them share one material.
const vec3 DARK[6]={vec3(.032,.077,.012),vec3(.034,.077,.013),vec3(.021,.057,.015),vec3(.036,.086,.016),vec3(.052,.094,.017),vec3(.043,.081,.024)};
const vec3 LIGHT_[6]={vec3(.08,.151,.021),vec3(.084,.151,.023),vec3(.049,.108,.026),vec3(.078,.156,.027),vec3(.116,.173,.029),vec3(.097,.154,.041)};
const vec3 YOUNG[6]={vec3(.184,.251,.049),vec3(.187,.247,.049),vec3(.112,.183,.047),vec3(.171,.261,.052),vec3(.219,.273,.062),vec3(.189,.244,.077)};
const vec3 AUTUMN[6]={vec3(.427,.259,.032),vec3(.427,.259,.032),vec3(.391,.107,.031),vec3(.447,.301,.041),vec3(.489,.271,.037),vec3(.431,.187,.043)};
varying vec3 pigment;
varying float sector;
varying float exposed;
varying float glint;

void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	vec2 p=VERTEX.xz;
	vec2 cam=MAIN_CAM_INV_VIEW_MATRIX[3].xz;
	float range_=length(centre.xz-cam);
	float fade=1.-smoothstep(11.,19.5,range_);
	float tone=weather_seed(floor(centre.xz*4.));
	sector=COLOR.b;
	float life=COLOR.g;
	exposed=smoothstep(.03,.93,VERTEX.y-centre.y);
	glint=.0;
	if(sector>.8){
		// Irregular, shallow mulch rises out of the land. No root pads on
		// hard paths, paving, or planters, including in the snow.
		vec3 layout_=path_mask(p);
		float y=VERTEX.y-centre.y;
		float ok=1.-smoothstep(.156,.426,max(layout_.r,layout_.g));
		ok*=1.-smoothstep(.078,.452,surface_state.y);
		float under=mix(-.045,y,ok*(1.-smoothstep(15.,23.,range_)));
		VERTEX.y=hgt(p)+under;
		pigment=mix(vec3(.019,.0135,.009),vec3(.071,.056,.034),COLOR.r*.63+life*.35);
		exposed=COLOR.r;
	}else{
		float gust=.63*sin(dot(p,vec2(.73,.65))+1.46*TIME)+.372*sin(p.y*3.47+TIME*4.06);
		float speed=.531+surface_state.w;
		vec3 sway=vec3(.016*gust,0.,.007*gust)*speed;
		VERTEX+=sway*exposed;
		if(sector>.22){
			float live=1.-smoothstep(.16+.51*life,.31+.66*life,season_mix.w);
			float spread=fade*live;
			float young=smoothstep(.61,.973,life+.124*exposed);
			int habit=clamp(int(round((COLOR.b-.3)/.08)),0,5);
			vec3 fall=AUTUMN[habit];
			vec3 leaf=mix(DARK[habit],LIGHT_[habit],tone);
			leaf=mix(leaf,YOUNG[habit],young*.688);
			leaf*=vec3(1.+.087*season_mix.x,1.+.248*season_mix.x,1.+.182*season_mix.x);
			leaf=mix(leaf,mix(fall*vec3(.396,.274,.5),fall,life),season_mix.z*(.67+.33*tone));
			float sweep=sin(5.*TIME+life*16.+VERTEX.x*3.92);
			VERTEX+=vec3(.002,.003,.004)*sweep*speed*COLOR.a;
			VERTEX=mix(centre,VERTEX,spread);
			glint=.11+.06*sweep;
			pigment=leaf*(.39+.68*COLOR.r)*(.84+.227*life);
		}else{
			float snow=smoothstep(.48,.91,NORMAL.y+life*.28)*surface_state.y;
			pigment=mix(mix(vec3(.041,.025,.013),vec3(.108,.077,.052),life),vec3(.491,.559,.626),snow);
			VERTEX=mix(centre,VERTEX,1.-smoothstep(13.,19.5,range_));
		}
	}
	pigment*=mix(vec3(.803,.846,.778),vec3(1.,1.,1.),exposed);
	pigment*=1.-.199*surface_state.x;
}

void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 albedo=pigment;
	float shine=.082;
	if(sector>.8){
		float grain=texture(noise_tex,UV*3.63).r;
		float loam=texture(noise_tex,UV*1.41).r;
		albedo*=.413+.669*grain+.562*loam;
	}else if(sector>.22){
		float t=UV.y;
		float vein=abs(UV.x);
		float fine=1.-smoothstep(.008,.066,abs(fract(t*6.48-vein*.472)-.5));
		float stripe=1.-smoothstep(.006,.064,vein);
		float detail=1.-smoothstep(.03,.265,fwidth(UV.x));
		albedo*=1.+(.321*stripe+.233*fine)*detail;
		shine=.112+surface_state.x*.157;
		BACKLIGHT=albedo*vec3(.627,.799,.238);
		vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
		NORMAL=normalize(NORMAL+.314*up);
	}
	ALBEDO=albedo;
	AO=.376+.589*exposed;
	AO_LIGHT_AFFECT=.479;
	ROUGHNESS=.951-glint-.156*surface_state.x;
	RADIANCE=vec4(.0,.0,.0,.937-.097*surface_state.x);
	SPECULAR=shine;
}
