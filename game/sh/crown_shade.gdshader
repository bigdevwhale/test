shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "seasons.gdshaderinc"
global uniform vec4 daylight_sun;
uniform sampler2D summer_tree : filter_linear_mipmap,repeat_disable;
uniform sampler2D bare_tree : filter_linear_mipmap,repeat_disable;
uniform vec2 frames[11];
uniform vec2 transition;
uniform vec2 extend;
varying float mask_alpha;
varying float winter;
varying float type;
varying float height;

// Only in the shadow atlas. Project the crown onto the plane of the
// sunlight. The second section is a shallow cap over the canopy, so the
// silhouette retains width and volume even in the middle of a summer day.
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz;
	float d=distance(o.xz,MAIN_CAM_INV_VIEW_MATRIX[3].xz);
	mask_alpha=smoothstep(transition.x,transition.y,d)*(1.-smoothstep(extend.x,extend.y,d));
	vec2 toward=normalize(daylight_sun.xz+vec2(.0001,.0));
	vec2 side=vec2(toward.y,-toward.x);
	type=floor(INSTANCE_CUSTOM.y*.25);
	float variation=mod(INSTANCE_CUSTOM.y,4.);
	vec2 frame=frames[int(type)];
	vec2 scale=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	vec2 p=VERTEX.xy;
	bool cap=VERTEX.z>.0;
	bool spruce=type==2.;
	bool pine=type==1.;
	bool needles=pine||spruce;
	winter=needles?.0:season_mix.w;
	float lift=.0;
	float y=(p.y-.038)*frame.y*scale.y;
	if(cap){
		p.y=mix(pine?.54:spruce?.17:.31,.914,p.y);
		lift=(VERTEX.y-.5)*frame.x*scale.x*.81;
		y=((pine?.679:spruce?.425:.566)*frame.y-.37*abs(lift))*scale.y;
		mask_alpha*=smoothstep(.056,.618,daylight_sun.y);
	}
	vec2 offset=(side*p.x*frame.x*scale.x+toward*lift);
	UV=vec2((type+.5+p.x*INSTANCE_CUSTOM.z)/11.,(variation+1.-p.y)*.25);
	height=p.y;
	vec3 delta=vec3(offset.x,y,offset.y);
	VERTEX=mask_alpha<=.0?vec3(.0):transpose(mat3(MODEL_MATRIX))*delta/(scale.xyx*scale.xyx);
}
void fragment(){
	float dither=fract(52.9829*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
	float leaf=texture(summer_tree,UV).a;
	if(winter>.0)leaf=mix(leaf,texture(bare_tree,UV).a,smoothstep(.03,.85,winter));
	float coverage=clamp(leaf*1.14,.0,1.)*mask_alpha;
	coverage*=smoothstep(.001,.036,height)*(1.-smoothstep(.962,.999,height));
	ALPHA=coverage;
	ALPHA_SCISSOR_THRESHOLD=.086+.816*dither;
}
