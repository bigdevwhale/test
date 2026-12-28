shader_type spatial;
// The raised ledge and porticos continue the adjacent land material above
// their vertical foundation. Use the same UV origin and the same tracks,
// rain impacts and snow samples at both sides of the joint.
#include "res://game/sh/ground.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"
#include "res://game/sh/snow_banks.gdshaderinc"
#include "res://game/sh/snow_relief.gdshaderinc"
#include "res://game/sh/terrain_relief.gdshaderinc"
uniform sampler2D t_stone : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_stone : hint_normal, filter_linear_mipmap;
varying vec3 wp;
varying vec3 face;

void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(surface_state.y>.018){
		float dist=distance(wp.xz,MAIN_CAM_INV_VIEW_MATRIX[3].xz);
		float snow=min(snow_depth(wp.xz),.078)*(1.-smoothstep(127.,273.,dist));
		VERTEX.y+=snow;
		wp.y+=snow;
	}
}

void fragment() {
	vec2 p=wp.xz;
	vec3 n=normalize(face);
	float level_mask=smoothstep(.537,.976,n.y);
	float d=length(VERTEX);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 grain=vec3(texture(noise_tex,p*.21).r,texture(noise_tex,p*.047).r,texture(noise_tex,p*.9).r);
	float ao=1.;
	float cavity=1.;
	vec2 axis=vec2(.731,.682);
	vec2 local=tilted(p-vec2(394.1,198.1),axis)*.5;
	vec2 st=mapped_uv(h_stone,local,axis,eye,d,level_mask,.0176,.595,cavity);
	vec3 sample_paver=texture(t_stone,st).rgb;
	vec3 colour=vec3(.35,.325,.29)*(.48+2.6*dot(sample_paver,vec3(.28,.53,.19)))*(.87+.26*grain.y);
	colour=mix(vec3(.45,.415,.352)*(.735+.442*grain.x),colour,level_mask);
	vec2 slope=(world_normal(texture(n_stone,st).xyz,axis).xy*2.-1.)*.823*level_mask;
	float rough=.779+2.32*(texture(r_stone,st).r-.935);
	float shine=.105;
	float water=surface_state.x*level_mask;
	vec2 drop=vec2(0.);
	vec3 layout=exposure_at(p);
	if(water>.002){
		float film=smoothstep(.075,.77,water)*clamp(.467+.491*grain.x+.221*(grain.z-.421),.22,.97);
		float pool=standing_water(p,water,layout,grain.x,grain.y,grain.z)*smoothstep(.14,.891,water);
		colour*=mix(vec3(1.),vec3(.663,.69,.703),film)*(1.-.31*pool);
		rough=mix(rough,.354+.167*grain.z,film);
		rough=mix(rough,.087+.064*grain.z,pool);
		shine+=.106*film+.219*pool;
		slope*=1.-pool*.953;
		if(weather_state.y>.012){
			vec4 impact=rain_impacts(p,d,TIME);
			float weight=mix(.054,.974,pool)*level_mask;
			drop=impact.xy*vec2(1.,-1.)*weight;
			EMISSION=caught_light(impact,weight);
			colour*=1.-min(.47,.47*impact.w*weight);
		}
	}
	if(surface_state.y>.018 && level_mask>.04){
		float snow=ground_snow(p,eye,d,grain,snow_layout(p),vec3(.0,1.,.0),.0,n.y,colour,slope,rough,shine,ao);
		drop*=1.-snow;
	}
	vec2 m=slope*(1.-smoothstep(30.,110.,d))+drop;
	float contact=static_contact(p,CAMERA_POSITION_WORLD.xz);
	ALBEDO=colour*ao*mix(1.,cavity,.523)*(1.-.48*contact);
	AO=1.-.692*contact;
	ROUGHNESS=clamp(rough,.035,1.);
	SPECULAR=clamp(shine,.028,.459);
	RADIANCE=vec4(0.,0.,0.,1.-(.122+.193*water)*(1.-.716*contact));
	NORMAL=normalize((VIEW_MATRIX*vec4(n+vec3(m.x,0.,-m.y),.0)).xyz);
}
