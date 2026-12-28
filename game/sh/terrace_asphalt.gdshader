shader_type spatial;
// Strip of asphalt behind the south parapet of the Black Rotunda, laid over the
// coarse terrain step. It repeats the road branch of terrain.gdshader term by
// term with the mask at one, so the yard runs on without a visible joint.
// Any change of the road colour, wetness or snow there belongs here as well.
#include "res://game/sh/ground.gdshaderinc"
#include "res://game/sh/pavement.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"
#include "res://game/sh/snow_banks.gdshaderinc"
#include "res://game/sh/snow_relief.gdshaderinc"
#include "res://game/sh/terrain_relief.gdshaderinc"
uniform sampler2D t_road : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_road : hint_normal, filter_linear_mipmap;
uniform sampler2D r_road : filter_linear_mipmap_anisotropic;
uniform sampler2D t_dirt : source_color, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 face;
varying vec2 drift_tilt;

// The baked maps take this strip for a roof over the ground below it.
const vec4 OPEN=vec4(0.,1.,1.,1.);

void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	drift_tilt=vec2(0.);
	if(surface_state.y>.018){
		float dist=distance(wp.xz,MAIN_CAM_INV_VIEW_MATRIX[3].xz);
		float snow=.03*surface_state.y*(1.-smoothstep(127.,273.,dist));
		VERTEX.y+=snow;
		wp.y+=snow;
		drift_tilt=snow_slope(wp.xz,dist);
	}
}

void fragment() {
	vec2 p=wp.xz;
	vec3 n=normalize(face);
	float dist=length(VERTEX);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
	float n1=texture(noise_tex,p*.21).r,n2=texture(noise_tex,p*.047).r,n3=texture(noise_tex,p*.9).r;
	float cavity=1.;
	float ao=1.;
	float patch=smoothstep(.35,.69,n2*.76+n1*.24);
	vec2 bend=p+vec2(n1-.5,n2-.5)*.182;
	vec2 r1=mapped_uv(h_road,bend*.184,vec2(1.,0.),eye,dist,1.-patch,.0037,.627,cavity);
	vec2 r2=vec2(dot(bend,vec2(.751,.66)),dot(bend,vec2(-.66,.751)))*.142+.137;
	r2=mapped_uv(h_road,r2,vec2(.751,.66),eye,dist,patch,.00286,.627,cavity);
	vec3 c=mix(texture(t_road,r1).rgb,texture(t_road,r2).rgb,patch);
	float distress=smoothstep(.267,.661,n1*.241+n2*.581+n3*.178);
	c=mix(vec3(.104,.103,.101)*(.936+.132*n1),c,.328+.635*distress);
	c*=(.94+.61*(n2-.5))*vec3(1.571,1.574,1.593);
	float lane_age=textureLod(noise_tex,p*.0137+vec2(.31,.77),0.).r;
	float stain=smoothstep(.57,.79,n1*.52+n3*.27+lane_age*.21);
	c=mix(c,vec3(.196,.186,.167),.07+.19*smoothstep(.36,.71,lane_age*.6+n1*.4));
	c*=mix(.49,.76,smoothstep(.29,.66,lane_age*.71+n2*.29))*(1.-.31*stain);
	vec3 asphalt_n=texture(n_road,r2).xyz;
	asphalt_n.xy=mat2(vec2(.751,-.66),vec2(.66,.751))*(asphalt_n.xy-.5)+.5;
	vec3 dn=mix(texture(n_road,r1).xyz,asphalt_n,patch);
	float r=.835+patch*.094;

	vec3 cover=shelter(p)*OPEN.rgb;
	AO=ground_light(cover)*cavity;
	AO_LIGHT_AFFECT=.192;
	vec3 layout=exposure_at(p)*OPEN.rgb;
	float verge=1.-smoothstep(.027,.211,abs(layout.b-.496));
	float wheel=layout.g;
	float street=smoothstep(.384,.651,layout.b);
	float worn=wheel*clamp(.489+n1,.0,1.);
	c*=1.-.103*worn-.068*verge;
	r-=.084*worn;
	r+=(mix(texture(r_road,r1).r,texture(r_road,r2).r,patch)-.77)*1.12;
	vec2 flat_normal=(dn.xy*2.-1.)*.823;
	vec3 plain=c;
	grit_at(p,dist,1.,0.,wheel,verge,street,0.,c,flat_normal,r);
	c=mix(c,plain*(.83+.21*n3),mix(.32,.87,smoothstep(.34,.63,n1*.55+n2*.45)));
	float fall=season_mix.z*(1.-surface_state.y)*clamp(.31+.42*smoothstep(.35,.63,n2)+smoothstep(.02,.36,cover.g),0.,1.);
	if(fall>.01){
		vec3 leaf=texture(t_dirt,p*.471).rgb;
		vec3 more=texture(t_dirt,p.yx*vec2(.533,-.533)+.37).rgb;
		if(more.r-more.b>leaf.r-leaf.b)leaf=more;
		float fresh=smoothstep(.235,.33,leaf.r-leaf.b*1.35+.13*(n1-.5)+.09*(n3-.5));
		fresh*=fall*.72;
		c=mix(c,leaf*vec3(1.31,.93,.71),fresh);
		flat_normal*=1.-.6*fresh;
		r=mix(r,.79,fresh);
	}
	r=clamp(r,.697,.998);
	float shine=.137;
	float film_=surface_state.x;
	vec2 drop=vec2(0.);
	float puddle=0.;
	if(film_>.002){
		float film=smoothstep(.075,.77,film_)*clamp(.467+.491*n1+.221*(n3-.421),.22,.97);
		puddle=standing_water(p,film_,layout,n1,n2,n3)*smoothstep(.14,.891,film_);
		c*=mix(vec3(1.),vec3(.414,.448,.477),film);
		c*=1.-.31*puddle;
		r=mix(r,.354+.167*n3,film);
		r=mix(r,.087+.064*n3,puddle);
		shine+=.106*film+.219*puddle;
		flat_normal*=1.-puddle*.953;
		if(weather_state.y>.012){
			vec4 impact=rain_impacts(p,dist,TIME);
			float weight=mix(.054,.974,puddle);
			drop=impact.xy*vec2(1.,-1.)*weight;
			EMISSION=caught_light(impact,weight);
			c*=1.-min(.47,.47*impact.w*weight);
		}
	}
	if(surface_state.y>.018){
		float snow=ground_snow(p,eye,dist,vec3(n1,n2,n3),snow_layout(p)*OPEN,
			vec3(1.,0.,0.),cover.b,n.y,c,flat_normal,r,shine,ao);
		drop*=1.-snow;
		n=normalize(n+vec3(drift_tilt.x,.0,drift_tilt.y));
	}
	vec2 m=flat_normal*(1.-smoothstep(30.,110.,dist))+drop;
	n=normalize(n+vec3(m.x,0.,-m.y));
	ALBEDO=c*ao*mix(1.,cavity,.523);
	ROUGHNESS=clamp(r,.035,1.);
	float return_sky=mix(.122+.193*film_,.863,puddle);
	return_sky*=1.-.604*min(1.,cover.g);
	RADIANCE=vec4(0.,0.,0.,1.-return_sky);
	SPECULAR=clamp(shine,.028,.459);
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
