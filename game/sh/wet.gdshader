shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// A transparent film on hard surfaces samples the scene only in the small
// depressions where water can stand. It runs before rain and passing people.
#include "ground.gdshaderinc"
#include "rain.gdshaderinc"
#include "neighbourhood.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture,filter_linear_mipmap,repeat_disable;
#include "reflection.gdshaderinc"
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
	float depth=textureLod(depth_tex,SCREEN_UV,0.).r;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	vec3 view=back.xyz/back.w;
	float dist=length(view);
	if(dist>97. || view.z>-.009)discard;
	vec3 pos=(INV_VIEW_MATRIX*vec4(view,1.)).xyz;
	vec2 p=pos.xz;
	float ground=hgt(p);
	if(pos.y<ground-.041 || pos.y>ground+.079)discard;
	vec3 use_=path_mask(p);
	float hard=smoothstep(.22,.62,max(use_.r,use_.g));
	if(hard<.02)discard;
	vec3 street=exposure_at(p);
	float water=surface_state.x*(1.-smoothstep(.007,.039,street.r));
	if(water<.171)discard;
	vec3 n=normalize(vec3(hgt(p-vec2(1.,0.))-hgt(p+vec2(1.,0.)),2.,
		hgt(p-vec2(.0,1.))-hgt(p+vec2(.0,1.))));
	if(n.y<.983)discard;
	float a=textureLod(noise_tex,p*.21,0.).r;
	float b=textureLod(noise_tex,p*.047,0.).r;
	float c=textureLod(noise_tex,p*.90,0.).r;
	float pooled=standing_water(p,water,street,a,b,c);
	float region=hard*smoothstep(.983,.999,n.y)*smoothstep(.193,.853,water);
	if(region<.015)discard;
	float sheen=.056*max(0.,b-.355)+.045*water;
	float fade=region*(pooled*.673+sheen)*(1.-smoothstep(42.,97.,dist));
	if(fade<.035)discard;
	vec4 hit=rain_impacts(p,dist,TIME);
	vec2 pulse=hit.xy*mix(.113,1.,pooled);
	float smooth_=mix(.017,.002,pooled);
	vec2 wave=pulse+smooth_*(vec2(c,a)-.5);
	vec3 normal=normalize(vec3(wave.x,1.,wave.y));
	vec3 reflected=reflect(normalize(view),mat3(VIEW_MATRIX)*normal);
	vec4 result=reflected_scene(view,reflected,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
	float incidence=clamp(dot(normal,-normalize(pos-CAMERA_POSITION_WORLD)),.0,1.);
	float fresnel=.031+.873*pow(1.-incidence,4.14);
	vec3 return_light=result.rgb;
	// Outside the projection of the camera the sky and buildings still
	// reflect in standing water. Keep thin, rough films diffuse.
	if(result.a<.993 && pooled>.025){
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflected;
		vec3 skyline=neighbourhood(pos,ray,dist,.026);
		return_light=mix(skyline,result.rgb,result.a);
	}
	float gloss=mix(result.a,mix(.723,1.,result.a),pooled);
	vec3 colour=return_light*vec3(.873,.913,.96);
	colour*=1.-min(.616,hit.w*.74*pooled);
	ALBEDO=colour+caught_light(hit,pooled*1.34);
	ALPHA=min(.927,gloss*fade*(fresnel+.026+.371*min(1.,hit.z)*pooled));
}
