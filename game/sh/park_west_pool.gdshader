shader_type spatial;
render_mode cull_disabled, depth_draw_always;
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"
#include "res://game/sh/spring_flow.gdshaderinc"
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform bool reflections = true;
uniform bool small_bowl = false;
uniform vec2 impact = vec2(.27,-1.869);
#include "res://game/sh/reflection.gdshaderinc"

varying vec3 wp;
varying vec2 basin;
varying float ice_cover;

// Gravity waves of three wavelengths leave the impact at different speeds.
// Their crests cross and disperse. The largest displacement is in the first
// few centimetres around the strike, where the surface itself is deformed.
const vec3 FREQ=vec3(19.8,46.6,86.2);
const vec3 OMEGA=vec3(13.94,21.38,29.08);
const vec3 HEIGHT=vec3(.00184,.00138,.00074);
vec3 fronts(float r,vec2 d,float clock) {
	vec3 phase=FREQ*r-OMEGA*clock;
	phase+=sin(vec3(2.07,3.54,5.17)*clock-r*vec3(4.28,7.36,11.12))*.617;
	phase+=d.xyx*vec3(.613,-.827,1.313)+d.yxy*vec3(.43,.88,.731);
	return phase;
}

float attenuation(float r) {
	float radius=small_bowl?.57:2.86;
	return (1.-smoothstep(.03,radius,r))*inversesqrt(1.+r*7.37);
}

void vertex() {
	basin=VERTEX.xz;
	vec2 offset=basin-impact-spring_wobble(1.,TIME);
	float r=length(offset);
	vec2 d=offset/max(r,.0001);
	float live=spring_open()*(small_bowl?.676:1.);
	float wake=dot(HEIGHT,cos(fronts(r,d,TIME)))*attenuation(r);
	if(r<.193) {
		// At the toe of the jet the moving column pulls a shallow cavity
		// into the water. A broken, irregular lip rolls back into it.
		float theta=atan(d.y,d.x+.00001);
		float roll=sin(5.*theta-17.7*TIME)+.61*sin(8.*theta+21.8*TIME);
		roll+=.43*sin(3.*theta+32.8*TIME);
		float crest=.031+.006*roll;
		float arc=(r-crest)/.016;
		float spike=smoothstep(.35,1.48,roll);
		wake+=exp2(-arc*arc)*(.0074+.013*spike);
		wake-=exp2(-r*r*4837.)*.0131;
		wake+=sin(117.*r-26.*TIME+roll)*.0024*exp2(-r*26.);
	}
	VERTEX.y+=wake*live;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float beads(vec2 p,float pixel) {
	vec2 cell=floor(p);
	float seed=weather_seed(cell);
	vec2 jitter=.491*(vec2(weather_seed(cell+.372),weather_seed(cell-1.42))-.5);
	vec2 v=fract(p)-.5+jitter;
	float r=length(v);
	float size=.047+.159*seed*seed;
	float band=abs(r-size);
	float edge=1.-smoothstep(.011,.063+.81*pixel,band);
	float glint=max(.0,dot(v,vec2(.7,-.7))/max(.05,r));
	return edge*(.123+.753*glint)*smoothstep(.27,.741,seed);
}

void fragment() {
	float far=length(VERTEX);
	vec2 hit=basin-impact-spring_wobble(1.,TIME);
	float radius=max(.0001,length(hit));
	vec2 local=hit/radius;
	vec2 radial=(MODEL_MATRIX*vec4(local.x,.0,local.y,.0)).xz;
	float rim=small_bowl?min(.627-abs(basin.x),.331-abs(basin.y)):3.27-length(basin);
	if(rim<-.003) discard;
	vec4 rain=rain_impacts(wp.xz,far,TIME);
	float open=spring_open();
	float live=open*(small_bowl?.676:1.);
	float near_hit=1.-smoothstep(.026,.211,radius);
	vec2 a=texture(ripples,wp.xz*.39+TIME*vec2(.024,-.031)).xy-.5;
	vec2 b=texture(ripples,wp.zx*1.41+TIME*vec2(-.033,.026)).yx-.5;
	vec2 whirl=texture(ripples,hit*2.731+TIME*vec2(-.207,.13)).xy-.5;
	vec3 phase=fronts(radius,local,TIME)+(.38*a.x+.65*b.y)*vec3(.5,1.7,2.1);
	vec3 visible=1.-smoothstep(vec3(.917),vec3(3.14),FREQ*fwidth(radius));
	float wave=dot(sin(phase),FREQ*HEIGHT*visible)*live*attenuation(radius);
	vec2 slope=(.079*a+.053*b)*(.74+surface_state.w)+.78*rain.xy;
	slope+=radial*wave;
	slope+=whirl*live*near_hit*(.41+.38*max(.0,.37+.69*b.x));
	float grain=texture(noise_tex,wp.xz*.617).r;
	float ice=smoothstep(.036,.664,surface_state.z+.16*(grain-.5));
	ice*=smoothstep(-.71,.72,radius+(1.-open)*.88+.47*(grain-.5));
	ice_cover=ice;
	slope=mix(slope,a*.009,ice);
	vec3 up=mat3(VIEW_MATRIX)*vec3(.0,1.,.0);
	vec3 normal=normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,slope.y));
	vec3 facet=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	facet*=sign(dot(up,facet));
	float crest=1.-smoothstep(.024,.121,radius);
	normal=normalize(normal+crest*(facet-up)*.87*live);
	NORMAL=normal;

	// Horizontal water is seen through a changing, sloped interface.
	// Refract the view of the actual stone floor and reject samples on
	// the near side of the water (handrail, bridge or basin wall).
	float depth=clamp(scene_depth(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z,.0,2.8);
	vec2 focal=vec2(PROJECTION_MATRIX[0].x,PROJECTION_MATRIX[1].y);
	vec2 offset=(normal-up).xy*focal*(.264*min(.74,depth)/max(.29,-VERTEX.z));
	vec2 uv=clamp(SCREEN_UV-offset,vec2(.003),vec2(.997));
	if(scene_depth(uv,INV_PROJECTION_MATRIX)<-VERTEX.z-.001) uv=SCREEN_UV;
	vec3 bed=spring_limit(textureLod(screen_tex,uv,.24).rgb,2.47);
	vec3 through=exp(-vec3(1.48,.937,1.189)*depth);
	if(small_bowl) through*=vec3(.69,.831,.879);
	float bridge=small_bowl?.94:1.-.41*(1.-smoothstep(.66,1.27,abs(basin.y+.722)));
	float edge=1.-smoothstep(.0,small_bowl?.059:.217,rim);
	float shade=bridge*(1.-.31*edge)*(1.-min(.27,rain.w*.37));
	vec2 lens=texture(ripples,wp.xz*.87+.143*b+.069*a+TIME*vec2(.015,.042)).xy-.5;
	float focus=1.-smoothstep(.0,.064,abs(length(lens)-.126));
	float caustic=(focus-.219)*smoothstep(.0,.097,depth)*(1.-weather_state.x);
	bed*=vec3(.883,.96,.927)*shade*(1.+.197*caustic);

	// Bound reflected radiance before exposure. In rain a wide patch of
	// cloud can fill the reflection without whitening the entire basin.
	float nv=clamp(dot(VIEW,normal),.0,1.);
	vec3 ray=reflect(-VIEW,normal);
	vec3 sky=spring_sky(mat3(INV_VIEW_MATRIX)*ray,night);
	if(reflections && ice<.8 && far<31.) {
		vec4 scene=reflected_scene(VERTEX,ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
		sky=mix(sky,spring_limit(scene.rgb,1.38),scene.a*.89);
	}
	float fresnel=.031+.806*pow(1.-nv,4.63)+(small_bowl?.067:.0);
	fresnel+=.016*edge+.031*rain.z;
	vec3 light=mix(bed*through,sky,clamp(fresnel,.0,.898));
	light+=caught_light(rain,.487);
	float froth=.0;
	if(radius<.331 && live>.0) {
		// Isolated bubbles leave the standing cusp and collect briefly
		// in broken patches. The wave faces farther out stay clear.
		float pixel=clamp(fwidth(radius)*71.,.01,.46);
		vec2 trail=hit+.019*whirl+.0057*b;
		vec2 echo=mat2(vec2(.754,.657),vec2(-.657,.754))*trail;
		float burst=sin(dot(trail,vec2(61.7,34.2))-TIME*4.74);
		float cluster=smoothstep(-.23,.73,1.04*whirl.y+.57*b.x+.414*burst);
		float bubbles=beads(trail*62.+TIME*vec2(.61,-1.13),pixel);
		bubbles+=beads(echo*112.-TIME*vec2(1.77,.52),pixel*1.64)*.61;
		bubbles*=.54+1.31*cluster;
		float cloud=exp2(-radius*16.)*max(.0,.58+.86*whirl.y+.72*whirl.x+.24*cluster);
		float lip=exp2(-95.*abs(radius-.036-.009*whirl.x));
		froth=live*(cloud*(.19+.71*bubbles)+lip*(.12+.32*bubbles));
		froth+=live*near_hit*(1.-smoothstep(.16,.33,pixel))*bubbles*.295;
		light+=vec3(.704,.873,.932)*froth*mix(1.,.123,night);
	}
	ALBEDO=vec3(.031,.076,.068)*(1.-through)+vec3(.37,.445,.459)*froth;
	EMISSION=light;
	ROUGHNESS=.21;
	SPECULAR=.0;
	if(ice>.001) {
		float drift=texture(noise_tex,wp.xz*.16).r;
		float snow=smoothstep(.134,.613,.67*drift+.33*grain+surface_state.y*.91-.778);
		vec3 frost=mix(vec3(.114,.185,.217)*(.54+drift+grain*.32),
			vec3(.75,.81,.86)*(.817+grain*.33),snow);
		ALBEDO=mix(ALBEDO,frost,ice);
		EMISSION*=1.-ice;
		ROUGHNESS=mix(ROUGHNESS,.226+.587*snow,ice);
	}
}

void light() {
	vec3 lamp=LIGHT_COLOR*(ATTENUATION/PI);
	DIFFUSE_LIGHT+=lamp*max(.0,dot(NORMAL,LIGHT));
	float nh=max(.0,dot(normalize(VIEW+LIGHT),NORMAL));
	float wet=.077*pow(nh,63.)+.557*pow(nh,583.);
	float frost=.052*pow(nh,23.);
	SPECULAR_LIGHT+=spring_limit(lamp*mix(wet,frost,ice_cover),1.49);
}
