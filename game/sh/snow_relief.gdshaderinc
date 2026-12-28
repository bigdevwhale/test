// Different photogrammetric fields for fallen snow, compressed boot prints
// and granular piles. Raw scan normals have a measurable constant tilt.
// Keep their gradients and remove the DC component before mixing in metres.
global uniform vec4 daylight_sun;
global uniform vec2 track_centre;
uniform sampler2D boot_depth : filter_linear, repeat_disable;
uniform sampler2D snow_routes : filter_linear, repeat_disable;
uniform sampler2D snow_01_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_01_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_01_h : filter_linear_mipmap;
uniform sampler2D snow_01_r : filter_linear_mipmap;
uniform sampler2D snow_02_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_02_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_02_h : filter_linear_mipmap;
uniform sampler2D snow_02_r : filter_linear_mipmap;
uniform sampler2D snow_03_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_03_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_03_h : filter_linear_mipmap;
uniform sampler2D snow_03_r : filter_linear_mipmap;

#include "relief.gdshaderinc"

struct SnowSample {
	vec3 colour;
	vec2 slope;
	float rough;
	float occlusion;
};

SnowSample powder(vec2 p,vec3 eye,float dist) {
	SnowSample s;
	mat2 axes=mat2(vec2(.951057,.309017),vec2(-.309017,.951057));
	vec2 st=transpose(axes)*p*.418;
	vec2 dx=dFdx(st),dy=dFdy(st);
	vec3 ray=eye;
	ray.xz=transpose(axes)*ray.xz;
	vec2 uv=relief_projection(snow_02_h,st,dx,dy,ray,.029,dist);
	float h=textureGrad(snow_02_h,uv,dx,dy).r;
	vec2 n=textureGrad(snow_02_n,uv,dx,dy).xy-vec2(.576,.577);
	float value=textureGrad(snow_02_d,uv,dx,dy).r;
	float rough=textureGrad(snow_02_r,uv,dx,dy).r;
	vec2 slope=axes*(n*vec2(1.47,-1.47));
	if(dist<21.){
		// Different spatial frequencies, axes and phase. A few grains still
		// catch the sun at the bottom of a shallow wind-scoured depression.
		vec2 fleck=texture(snow_02_n,p.yx*2.381+vec2(.414,.304)).xy-vec2(.576,.577);
		slope+=fleck.yx*vec2(-.79,.79)*(1.-smoothstep(8.,21.,dist));
	}
	s.colour=vec3(.764,.812,.858)*clamp(.414+value*1.52+(h-.55)*.373,.52,1.132);
	s.slope=slope;
	s.rough=clamp(.819+1.647*(rough-.797)+(h-.545)*.22,.54,.96);
	s.occlusion=.784+.216*smoothstep(.246,.658,h);
	return s;
}

SnowSample compressed(vec2 p,vec3 eye,float dist,vec2 direction,vec2 bias) {
	SnowSample s;
	// Snap the footprint axis to one of eight headings. Reprojecting an
	// absolute position with a continuously varying angle would stretch it.
	float hint=dot(direction,direction);
	float theta=0.;
	if(hint>.0027)theta=round(atan(direction.y,direction.x)*1.2732395)*.39269908;
	else theta=2.319;
	vec2 along=vec2(cos(theta),sin(theta));
	mat2 axes=mat2(vec2(along.y,-along.x),along);
	vec2 st=transpose(axes)*(p+.226*bias)*.489;
	vec2 dx=transpose(axes)*dFdx(p)*.49;
	vec2 dy=transpose(axes)*dFdy(p)*.49;
	vec3 ray=eye;
	ray.xz=transpose(axes)*eye.xz;
	vec2 uv=relief_projection(snow_01_h,st,dx,dy,ray,.034,dist);
	float h=textureGrad(snow_01_h,uv,dx,dy).r;
	vec2 n=textureGrad(snow_01_n,uv,dx,dy).xy-vec2(.583,.592);
	vec3 value=textureGrad(snow_01_d,uv,dx,dy).rgb;
	float rough=textureGrad(snow_01_r,uv,dx,dy).r;
	s.colour=(.121+value*1.073)*vec3(.938,1.02,1.11);
	s.colour*=.833+.322*h;
	s.slope=axes*(n*vec2(1.397,-1.397));
	s.rough=clamp(.608+1.25*(rough-.92)+(h-.5)*.616,.275,.929);
	s.occlusion=.633+.367*smoothstep(.114,.547,h);
	return s;
}

SnowSample clods(vec2 p,vec3 eye,float dist) {
	SnowSample s;
	vec2 st=p*.666+vec2(.495,.313);
	vec2 dx=dFdx(st),dy=dFdy(st);
	vec2 uv=relief_projection(snow_03_h,st,dx,dy,eye,.045,dist);
	float h=textureGrad(snow_03_h,uv,dx,dy).r;
	vec3 colour=textureGrad(snow_03_d,uv,dx,dy).rgb;
	vec2 n=textureGrad(snow_03_n,uv,dx,dy).xy-vec2(.613,.614);
	float rough=textureGrad(snow_03_r,uv,dx,dy).r;
	s.colour=(.078+colour*.867)*vec3(1.,1.053,1.149);
	s.slope=n*vec2(1.42,-1.42);
	s.rough=clamp(.603+(rough-.914)*1.73+(h-.5)*.477,.229,.92);
	s.occlusion=.675+.325*smoothstep(.043,.51,h);
	return s;
}

void layer_snow(inout SnowSample a,SnowSample b,float amount){
	a.colour=mix(a.colour,b.colour,amount);
	a.slope=mix(a.slope,b.slope,amount);
	a.rough=mix(a.rough,b.rough,amount);
	a.occlusion=mix(a.occlusion,b.occlusion,amount);
}

void footprint(inout SnowSample s,vec2 p,vec3 eye,float dist,float hard) {
	vec2 rel=p-track_centre;
	if(dist>13. || max(abs(rel.x),abs(rel.y))>11.87)return;
	vec2 uv=rel/24.+.5;
	vec2 step_=vec2(1./1728.,.0);
	float mid=textureLod(boot_depth,uv,0.).r;
	vec2 offset=eye.xz*(mix(.034,.012,hard)/(24.*max(.252,eye.y)));
	uv-=offset*mid;
	mid=textureLod(boot_depth,uv,0.).r;
	float x0=textureLod(boot_depth,uv-step_,0.).r;
	float x1=textureLod(boot_depth,uv+step_,0.).r;
	float z0=textureLod(boot_depth,uv-step_.yx,0.).r;
	float z1=textureLod(boot_depth,uv+step_.yx,0.).r;
	float weight=1.-smoothstep(8.7,12.41,dist);
	float press=weight*(mid*.537+(x0+x1+z0+z1)*.11575);
	float lip=max(.0,x0+x1+z0+z1-4.*mid);
	s.colour=mix(s.colour,s.colour*vec3(.568,.636,.729),press);
	s.colour+=vec3(.063,.066,.079)*lip*weight;
	s.occlusion*=1.-.275*press;
	s.slope=s.slope*(1.-.5*press)+vec2(x1-x0,z1-z0)*mix(1.362,.657,hard)*weight;
	s.rough=mix(s.rough,.439,press);
}

float ground_snow(vec2 p,vec3 eye,float dist,vec3 noise,vec4 field,
		vec3 path,float contact,float grade,inout vec3 colour,inout vec2 slope,
		inout float rough,inout float specular,inout float ao) {
	float sky=1.-smoothstep(.007,.041,field.r);
	float cover=surface_state.y*sky;
	if(cover<.018)return .0;
	float small=texture(noise_tex,p*2.28).r;
	float diff=dot(noise-.5,vec3(.388,.303,.215))+.094*(small-.5);
	float road_edge=edge_metres(field.b+.0059);
	float distance_=edge_metres(field.a)+.223*(noise.z-.5)+.113*(noise.x-.5);
	float cleared=1.-smoothstep(-.354,.363,distance_);
	float street=smoothstep(-.76,.736,road_edge)*path.r;
	float wheel=field.g*path.r;
	float road=max(path.r,street);
	float walk=max(path.g,path.b);
	float hard=max(cleared,max(walk,road));
	float side=smoothstep(-2.01,-.33,road_edge)*(1.-smoothstep(.45,1.126,road_edge));
	float ridge=1.-smoothstep(.048,.796,abs(distance_-.18));
	float gravel=clamp(ridge*(.296+.669*side+.325*(noise.x-.5))+.451*side+.149*wheel,.0,.965);
	float remaining=cover-.305*hard-.171*road-.21*street-.474*wheel;
	remaining+=.173*side+.111*ridge-.228*contact+.854*diff;
	// The scraped middle of a path shows patches of the actual paving.
	// Keep fresh powder beside the track and over unsurfaced margins.
	float lane=cleared*path.g*(1.-smoothstep(-1.28,-.03,distance_));
	float grit=clamp(.489+diff+.373*(noise.y-.5)+.188*(small-.5),.09,.953);
	float falling=weather_state.z;
	remaining-=lane*(.531+.362*(grit-.5))*(1.-.736*falling);
	float strength=smoothstep(.516,.942,grade)*smoothstep(.087,.394,remaining);
	// Exposed road in wheel ruts. A thin polished layer persists between
	// the ruts, becoming granular near the windrow.
	float glaze=cover*min(1.,.317*road+wheel+.428*street);
	rough=mix(rough,.343+.17*small,glaze);
	colour*=mix(vec3(1.),vec3(.573,.619,.671),glaze);
	if(strength<.005)return .0;
	SnowSample base;
	if(dist>47.){
		base.colour=mix(vec3(.755,.798,.848),vec3(.427,.455,.493),gravel*.81+hard*.19);
		base.slope=vec2(.0);
		base.rough=.795;
		base.occlusion=.983;
	}else{
		vec2 axis=(textureLod(snow_routes,ouv(p),0.).rg-vec2(.501961))*1.985;
		float traffic=smoothstep(.082,.672,length(axis));
		float track=max(hard,smoothstep(.548,.723,noise.x*.407+small*.593)*.488*traffic);
		track*=.559+.393*traffic+.253*(noise.x-.5)+.183*(noise.z-.5);
		track=clamp(track+.148*street,.0,1.);
		base=powder(p,eye,dist);
		if(track>.017){
			SnowSample tread=compressed(p,eye,dist,axis,noise.yx-.5);
			layer_snow(base,tread,track);
		}
		if(gravel>.034){
			SnowSample chunks=clods(p,eye,dist);
			layer_snow(base,chunks,gravel);
		}
		// Isolated specular crystals only resolve along sun-facing angles,
		// with a distance falloff to suppress temporal noise on long views.
		if(dist<8.5 && daylight_sun.w>.064){
			float flake=texture(snow_02_h,p*2.337).r;
			float spark=smoothstep(.825,.906,flake)*daylight_sun.w*(1.-smoothstep(4.,8.5,dist));
			float tilt=dot(eye.xz+daylight_sun.xz,base.slope);
			rough=mix(rough,.362,spark*.17);
			base.colour+=vec3(.578,.624,.709)*spark*smoothstep(-.162,.095,tilt);
			base.rough=mix(base.rough,.417,spark);
		}
	}
	footprint(base,p,eye,dist,hard);
	float sludge=clamp(.202*road+.354*street+.147*wheel+.113*ridge,.0,.879);
	vec3 drift=base.colour*(.969+.117*(noise.x-.5)+.157*(noise.y-.5));
	drift=mix(drift,vec3(.177,.159,.143)*(.596+noise.z),sludge);
	drift*=1.-.276*lane*(1.-.72*falling);
	float shade=base.occlusion*(1.-.158*ridge-.147*side-.277*contact);
	colour=mix(colour,drift,strength);
	rough=mix(rough,base.rough,strength);
	ao=mix(ao,shade,strength);
	slope=mix(slope,base.slope*vec2(1.,-1.),strength);
	specular=mix(specular,.092+.086*sludge,strength);
	return strength;
}
