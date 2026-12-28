shader_type spatial;
render_mode cull_disabled,unshaded;
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"
#include "car_interior_traffic.gdshaderinc"

uniform sampler2D road_grid : filter_nearest, repeat_disable;
uniform sampler2D road_parts : filter_nearest, repeat_disable;
varying flat float side;
void vertex() {
	side=UV2.x;
}

// The same painted rectangles and kerbs as districts.bin. Fetch only the
// stamps for this 10 m square, usually 4 to 6 even on a main road.
vec3 road_marks(vec2 p,float pixel) {
	vec2 cell=(p-OUTER_ORG)*.1;
	ivec2 ix=ivec2(floor(cell));
	if(any(lessThan(ix,ivec2(0))) || any(greaterThanEqual(ix,textureSize(road_grid,0))))return vec3(0.);
	vec2 bytes=round(texelFetch(road_grid,ix,0).rg*255.);
	int start=int(bytes.x+bytes.y*256.)-1;
	if(start<0)return vec3(0.);
	vec2 local=fract(cell)*10.;
	vec3 ink=vec3(0.);
	int count=64;
	for(int i=0;i<64;i++){
		if(i>=count)break;
		int row=start+i;
		ivec2 at=ivec2((row%512)*2,row/512);
		vec4 stamp=texelFetch(road_parts,at,0);
		vec4 bounds=texelFetch(road_parts,at+ivec2(1,0),0);
		if(i==0)count=int(bounds.w);
		vec2 delta=local-stamp.xy;
		vec2 diff=abs(vec2(dot(delta,stamp.zw),dot(delta,vec2(-stamp.w,stamp.z))))-bounds.xy;
		float coverage=1.-smoothstep(-pixel,pixel,max(diff.x,diff.y));
		coverage*=min(1.,bounds.y*1.53/pixel);
		if(bounds.z<17.)ink.x=max(ink.x,coverage);
		else if(bounds.z<21.)ink.y=max(ink.y,coverage);
		else ink.z=max(ink.z,coverage);
	}
	return ink;
}

vec3 reflect_road(vec3 wp,vec3 r,vec3 up,float outer,vec3 backdrop){
	float down=-dot(r,up);
	if(reflection_level<1 || down<.023)return backdrop;
	// Intersect the road plane at the vehicle, then compensate for grade.
	float t=(1.34-.326*outer)/down;
	vec3 hit=wp+t*r;
	t+=clamp((hit.y-hgt(hit.xz))/max(.05,down),-.26*t,.26*t);
	hit=wp+t*r;
	float reach=1.-smoothstep(27.,48.,t);
	if(reach<.01)return backdrop;
	// Keep any intervening buildings and trees in the shared reflection.
	float snow=surface_state.y;
	float light=1.-.96*night;
	vec3 grey=mix(vec3(.076,.073,.072),vec3(.597,.633,.671),snow*.42);
	vec3 green=mix(vec3(.053,.084,.025),vec3(.597,.633,.671),snow);
	vec3 underlying=backdrop/light;
	float difference=min(length(underlying-grey),length(underlying-green));
	float visible=(1.-smoothstep(.013,.079,difference))*reach;
	if(visible<.005)return backdrop;
	vec2 h=hit.xz;
	vec2 path=path_mask(h).rg;
	float paved=smoothstep(.26,.64,path.x+path.y);
	float stone=smoothstep(.19,.62,path.y);
	float diffuse=.44+.66*ground_light(shelter(h));
	float wear=textureLod(noise_tex,h*.074,1.1).r;
	float grit=textureLod(noise_tex,h*.44,2.4).r;
	vec3 paint=road_marks(h,clamp(t*.0041,.038,.216));
	vec3 asphalt=mix(vec3(.049,.051,.056),vec3(.132,.126,.112),wear);
	asphalt=mix(asphalt,vec3(.171,.155,.132),stone);
	asphalt*=.73+.54*grit;
	vec3 tone=mix(grass_tint(h)*.62,asphalt,paved);
	tone=mix(tone,vec3(.251,.246,.216),paint.x);
	tone=mix(tone,vec3(.486,.489,.449),paint.y);
	tone=mix(tone,vec3(.464,.303,.087),paint.z);
	tone=mix(tone,vec3(.597,.633,.671),snow*(1.-paved*.58))*diffuse*light;
	float wet=surface_state.x*paved*(.28+wear*.51)*(1.-snow);
	tone=mix(tone,distant_sky(reflect(r,up))*.414,wet*.595);
	return mix(backdrop,tone,visible);
}

void fragment() {
	// A convex side lens shows a wider angle than the rear-view mirror.
	float outer=abs(side);
	vec2 q=UV-.5;
	vec3 aim=vec3(q.x*(.96+outer*.195)+side*.246,
		q.y*(.267+outer*.215)-.027-.027*outer,1.);
	vec3 r=normalize((MODEL_MATRIX*vec4(aim,0.)).xyz);
	vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 backdrop=neighbourhood(wp,r,.8,.013);
	backdrop=reflect_road(wp,r,normalize(MODEL_MATRIX[1].xyz),outer,backdrop);
	if(reflection_level>0 && vehicle_count>0)backdrop=reflect_traffic(wp,r,backdrop);
	vec3 panel=vec3(.033,.039,.043)*(1.-night*.83);
	if(outer<.5) {
		// The C pillars and headrests frame the reflected rear window.
		float shade=smoothstep(.376,.444,abs(q.x)-.079*q.y);
		float head=1.-smoothstep(.251,.31,length(vec2((abs(q.x)-.257)*3.,q.y+.497)));
		float parcel=1.-smoothstep(-.403,-.369,q.y);
		backdrop=mix(backdrop,panel,max(head,max(parcel,shade)));
	} else {
		float flank=smoothstep(.28,.439,-q.x*side-.14*q.y);
		backdrop=mix(backdrop,vec3(.022,.055,.094)*(1.-night*.85),flank);
	}
	float edge=1.-smoothstep(.47,.54,max(abs(q.x),abs(q.y)));
	ALBEDO=backdrop*vec3(.79,.90,.94)*(.83+.17*edge)+vec3(.006,.008,.009)*(1.-night*.40);
}
