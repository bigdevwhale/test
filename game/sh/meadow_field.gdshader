shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "ground.gdshaderinc"
#define TURF_ONLY
#include "terrain_relief.gdshaderinc"
// World-locked 88 m square. Left: growth at 8 samples per metre. Right, at
// 4 per metre: colour of the turf, then slope and room for taller plants.
// Recomputed only after crossing a six metre boundary. Seasons and wind
// remain continuous.
uniform vec2 meadow_origin;

vec4 growth(vec2 p){
	vec3 path=path_mask(p);
	vec3 cover=shelter(p);
	vec3 ground=biome_mask(p);
	float urban=smoothstep(.183,.618,ground.g);
	float forest=smoothstep(.381,.826,ground.r);
	float sward_=textureLod(noise_tex,p*.047,0.).x;
	float patch=textureLod(noise_tex,p*.21,0.).x;
	float fine=textureLod(noise_tex,p*.9,0.).x;
	float spot=textureLod(noise_tex,p*.67+vec2(.114,.571),.25).x;
	float vitality=smoothstep(.315,.693,.413*sward_+.402*patch+.185*spot);
	// The road follows the same wandering line as in the terrain shader.
	path.r=max(path.r,path_mask(p+(vec2(patch,sward_)-.5)*.9).r);
	// The two straight walks of the boulevard are drawn by formula.
	vec2 rel=p-vec2(394.1,198.1);
	vec2 local_=vec2(dot(rel,vec2(.731,.682)),dot(rel,vec2(-.682,.731)));
	float lane=abs(abs(local_.x)-7.5);
	float walk=smoothstep(25.,29.,local_.y)*(1.-smoothstep(211.,216.,local_.y));
	path.g=mix(path.g,1.-smoothstep(1.89,2.05,lane),walk*(1.-smoothstep(3.35,4.,lane)));
	float hard=max(path.r,path.g);
	// Turf grows right up to the pavement and hangs over it here and there.
	float clear=1.-smoothstep(.31,.55,hard+(fine-.5)*.38+(spot-.5)*.26);
	clear*=1.-smoothstep(.24,.61,path.b+(patch-.5)*.5+(fine-.5)*.31);
	clear*=plant_clearance(p)*lawn_at(p);
	float shingle=smoothstep(.333,.756,ground.b);
	// Logs and gaps open towards the little pond. Sandy footprints interrupt
	// the turf along the inner curve and between the two bridgeheads.
	float at_shore=0.;
	float bank=0.;
	if(p.x>215.&&p.x<379.&&p.y>-186.&&p.y< -89.){
		float waterline=hgt(p)+17.41;
		at_shore=smoothstep(.09,.38,waterline+(spot-.5)*.21)*(1.-smoothstep(.74,1.364,waterline));
		at_shore*=1.-smoothstep(.04,.211,hard);
		bank=smoothstep(280.,297.,p.x)*(1.-smoothstep(-119.,-111.,p.y));
		shingle*=1.-bank;
		clear*=mix(1.,smoothstep(.12,.36,waterline+(spot-.5)*.27),bank);
		clear*=mix(1.,smoothstep(.364,.712,.537*spot+.463*patch),at_shore*(1.-bank));
	}
	clear*=1.-shingle;
	clear*=1.-smoothstep(.294,.86,cover.b);
	float thin=smoothstep(.276,.683,.53*patch+.271*sward_+.199*spot);
	clear*=mix(1.,.049+.824*thin,forest);
	float soil=textureLod(noise_tex,p*.026+vec2(.591,.451),0.).x;
	float light=ground_light(cover);
	vec2 local=(p-site_centre)/96.+.5;
	vec2 off=abs(local-.5);
	float contact=(1.-smoothstep(.37,.47,max(off.x,off.y)))*textureLod(site_shadow,local,1.1).r;
	clear*=1.-smoothstep(.602,.893,contact);
	float depth=clamp(.17+.85*light-.48*contact,.17,1.);
	// Colour variation is independent of mow height. Both remain stable
	// while turning or moving the camera.
	float blades=mix(.4,1.12,vitality)*mix(1.,.57+.2*soil,urban);
	blades*=mix(.69,1.13,smoothstep(.132,.689,spot));
	blades*=mix(1.,.74,at_shore);
	blades=max(blades,bank*(.43+.39*spot));
	blades*=mix(1.,.62,smoothstep(.02,.4,max(hard,path.b)));
	float meadow_mix=clamp(.23*soil+.53*patch+.24*sward_,.0,1.);
	return vec4(clamp(blades*clear,.0,1.4),urban,meadow_mix,depth);
}
void fragment(){
	if(UV.x<.66667){
		COLOR=growth(meadow_origin+(UV*vec2(1.5,1.)-.5)*88.);
	}else{
		vec2 p=meadow_origin+(fract(vec2(UV.x*3.-2.,UV.y*2.))-.5)*88.;
		if(UV.y<.5){
			float mid=textureLod(noise_tex,p*.047,0.).x;
			float close=textureLod(noise_tex,p*.21,0.).x;
			COLOR=sward(p,close,mid,shelter(p).g);
		}else{
			// Keep taller plants 2.2 m back from pavements, alleys and roads.
			vec3 way=path_mask(p);
			float near_way=max(max(way.r,way.g),way.b*.85);
			for(int k=0;k<4;k++){
				vec2 off=vec2(k==0?2.2:(k==1?-2.2:0.),k==2?2.2:(k==3?-2.2:0.));
				vec3 sn=path_mask(p+off);
				near_way=max(near_way,max(sn.r,sn.g)*.9);
			}
			const vec2 e=vec2(1.,0.);
			vec3 n=normalize(vec3(hgt(p-e)-hgt(p+e),2.,hgt(p-e.yx)-hgt(p+e.yx)));
			COLOR=vec4(n.xz,plant_clearance(p)*lawn_at(p),near_way);
		}
	}
}
