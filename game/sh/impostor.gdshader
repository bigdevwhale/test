shader_type spatial;
render_mode cull_disabled;
#include "ground.gdshaderinc"
#include "broadleaf.gdshaderinc"
global uniform vec4 daylight_sun;
global uniform float night;
uniform sampler2D winter_tex : source_color, filter_linear_mipmap,repeat_disable;
uniform sampler2D crown_tex : source_color, filter_linear_mipmap,repeat_disable;
varying vec3 across;
varying float shape;
varying float mirror;
varying float tree_type;
varying float tree_hue;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 near_fade = vec2(128.0,150.0);
uniform vec2 frames[11];
uniform vec2 tiles;
uniform float foot;
varying float keep_in;
varying vec3 tint;
varying vec2 loc;
varying float soft;
void vertex() {
	vec3 o=MODEL_MATRIX[3].xyz;
	vec2 v=MAIN_CAM_INV_VIEW_MATRIX[3].xz-o.xz;
	float d=max(.001,length(v));
	keep_in=smoothstep(near_fade.x,near_fade.y,d);
	vec3 face=vec3(v.x,0.,v.y)/d;
	vec3 right=vec3(face.z,0.,-face.x);
	float species=floor(INSTANCE_CUSTOM.y/tiles.y);
	tree_type=species;
	tree_hue=INSTANCE_CUSTOM.x;
	float form=mod(INSTANCE_CUSTOM.y,tiles.y);
	vec2 frame=frames[int(species)];
	vec2 scale=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	// Avoid neighbouring sprites in the mip chain. Every cell has its own
	// physical width and height, including the margin below the trunk.
	loc=VERTEX.xy;
	UV=(vec2(species+.5+loc.x*INSTANCE_CUSTOM.z,form+1.-loc.y))/tiles;
	vec2 pos=vec2(loc.x,loc.y-foot)*frame*scale;
	vec3 w=right*pos.x+vec3(0.,pos.y,0.);
	// The nearest silhouettes follow the same wind as the last 3D tier.
	// Use a single root and ramp the movement up towards the tip.
	shape=1.-smoothstep(196.,372.,d);
	// Limbed-up street spruces carry the height of their lowest bough here.
	mirror=INSTANCE_CUSTOM.z*(INSTANCE_CUSTOM.w>1.5?2.+foot+2.7/(frame.y*scale.y):1.);
	across=mat3(VIEW_MATRIX)*right;
	if(shape>.0 && keep_in>.0 && loc.y>.0){
		float g=textureLod(noise_tex,o.xz*.004-TIME*.012,.0).r;
		float ph=o.x*.21+o.z*.17;
		vec3 gust=vec3(sin(TIME*.9+ph),.0,cos(TIME*.75+ph*1.3));
		w+=mat3(MODEL_MATRIX)*gust*(.16*g*shape*(.297+1.55*surface_state.w));
	}
	vec3 n=normalize(face*.64+right*loc.x*1.72+vec3(0.,.108+loc.y*.625,0.));
	float hue=INSTANCE_CUSTOM.x;
	tint=mix(vec3(.819,.871,.871),vec3(1.103,1.063,.969),hue);
	if(species==1. || species==2.)tint*=mix(vec3(.861,1.,1.187),vec3(1.043,1.,.893),hue);
	// Tree bases are orthogonal with independent height and width.
	mat3 to_local=transpose(mat3(MODEL_MATRIX));
	VERTEX=keep_in<=0.?vec3(0.):to_local*w/(scale.xyx*scale.xyx);
	NORMAL=to_local*n;
}
void fragment() {
	if(fract(ign(FRAGCOORD.xy)+foliage_phase)<1.-keep_in)discard;
	if(abs(mirror)>2.+loc.y && abs(loc.x)>.035)discard;
	vec4 t=texture(tex,UV);
	bool needle=tree_type==1. || tree_type==2.;
	if(!needle && loc.y>.104){
		float leaf=smoothstep(.073,.33,loc.y);
		vec3 tinted=deciduous_color(t.rgb,tree_type,tree_hue,.49,loc.x+.469);
		if(tree_type==6.)tinted=mix(tinted,vec3(.586,.544,.471),season_mix.x*.618);
		t.rgb=mix(t.rgb,tinted,leaf);
	}
	float cold=needle?surface_state.y:season_mix.w;
	float frost=smoothstep(.083,.788,cold);
	if(frost>.001){
		vec4 bare=texture(winter_tex,UV);
		t=mix(t,bare,frost);
	}
	// Keep the underground root flare from the preceding row out
	// of the top of this silhouette, even in the outer mip levels.
	float reach=1.-shape;
	float dry=needle?.0:frost;
	float alpha=t.a*(1.047+.451*reach-.211*dry);
	float frame_mask=step(.024,loc.y)*(1.-step(.966,loc.y))*step(abs(loc.x),.466);
	ALPHA=clamp(alpha*frame_mask,.0,1.);
	ALPHA_SCISSOR_THRESHOLD=.501;
	vec3 c=t.rgb*mix(tint,vec3(1.),.648*frost)*(1.-.174*surface_state.x);
	// A little diffuse fill compensates for the lower tier's missing
	// transmission into overlapping sprays. Preserve the cooler shadows.
	float fill=needle?mix(1.471,1.163,frost):mix(1.194,1.271,frost);
	c*=mix(vec3(.984,1.017,1.031),needle?vec3(.957,1.009,1.053):vec3(1.),frost);
	ALBEDO=c*fill*mix(.812,1.016,smoothstep(.058,.81,loc.y));
	float blend=shape*(needle?1.:1.-frost);
	if(blend>.0){
		// The same low-resolution branch orientation field works for all
		// leaf colours. Turn its local basis with the mirror and azimuth.
		vec4 relief=texture(crown_tex,UV);
		vec3 bent=relief.rgb*2.-1.;
		vec3 up=VIEW_MATRIX[1].xyz;
		vec3 n=across*(bent.x*sign(mirror))+up*bent.y+cross(across,up)*bent.z;
		float influence=smoothstep(.203,.623,relief.a)*.862*blend;
		NORMAL=normalize(mix(NORMAL,n,influence));
	}
	soft=needle?.87:mix(.713,1.,max(frost,.71*season_mix.z));
	// Skylight scattered between leaves, as on the nearer branches.
	float daylight=(1.-night)*smoothstep(-.074,.167,daylight_sun.y);
	vec3 bounce=mix(vec3(.789,.857,1.034),vec3(1.018,.963,.819),daylight_sun.w);
	EMISSION=ALBEDO*bounce*daylight*mix(needle?.122:.171,.061,frost)*(1.-.317*weather_state.y);
	BACKLIGHT=vec3(.445,.39,.188)*(needle?.429:1.)*(1.-frost);
	ROUGHNESS=.961;
	RADIANCE=vec4(.0,.0,.0,1.);
	SPECULAR=.0;
}

void light(){
	float nl=dot(NORMAL,LIGHT);
	float forward=max(.0,-dot(VIEW,LIGHT));
	forward*=forward;
	float wrap=max(.0,nl*.873+.127)*soft;
	float transmit=max(.0,.153-nl)*(.414+.857*forward*forward);
	DIFFUSE_LIGHT+=(wrap+BACKLIGHT*transmit)*(ATTENUATION/PI)*LIGHT_COLOR;
}
