// Height, masks and the common grass colour of the land.
#include "seasons.gdshaderinc"
global uniform vec4 detail_grid;
global uniform vec2 site_centre;
uniform sampler2D site_shadow : hint_default_black, filter_linear_mipmap, repeat_disable;

// Soft occlusion by nearby architecture, sampled in absolute metres.
// Fade using the camera, so replacing rows in the atlas cannot pop.
float static_contact(vec2 p,vec2 eye){
	vec2 delta=p-eye;
	float strength=1.-smoothstep(24.,35.,length(delta));
	if(strength<.001)return 0.;
	vec2 at=(p-site_centre)/96.+.5;
	float shade=textureGrad(site_shadow,at,dFdx(p)/96.,dFdy(p)/96.).r;
	return shade*(1.532-.532*shade)*strength;
}
uniform sampler2D exposure_map : filter_linear, repeat_disable;
uniform sampler2D city_exposure : filter_linear, repeat_disable;
uniform sampler2D skylight : filter_linear, repeat_disable;
uniform sampler2D city_light : filter_linear, repeat_disable;
uniform sampler2D linden : filter_linear_mipmap, repeat_disable;
uniform sampler2D park_surface : filter_linear, repeat_disable;
// Walks round the first pond: paving, extent of this map, pink blocks.
uniform sampler2D shore_surface : filter_linear_mipmap, repeat_disable;
vec2 shore_uv(vec2 p) { return (p-vec2(316.,-180.))/vec2(584.,320.); }
bool by_shore(vec2 p) { return p.x>316. && p.x<900. && p.y>-180. && p.y<140.; }
uniform sampler2D park_family : filter_linear_mipmap, repeat_disable;
vec2 family_uv(vec2 p) {return (p-vec2(-52.,-392.))/vec2(192.,236.);}
float family_amount(vec2 p) {
	vec2 gap=min(p-vec2(-52.,-392.),vec2(140.,-156.)-p);
	return smoothstep(.5,4.,min(gap.x,gap.y));
}
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D splat1 : filter_linear_mipmap, repeat_disable;
uniform sampler2D splat2 : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
const vec2 ORG = vec2(-1100.0, -1250.0);
const vec2 SIZE = vec2(2600.0, 2200.0);
const vec2 OUTER_ORG=vec2(-3100.,-1850.);
const vec2 OUTER_SIZE=vec2(8400.,7000.);
uniform sampler2D outer_height : filter_linear, repeat_disable;
uniform sampler2D city_splat1 : filter_linear_mipmap, repeat_disable;
uniform sampler2D city_splat2 : filter_linear_mipmap, repeat_disable;
bool inner_grid(vec2 p) {
	return all(greaterThanEqual(p,ORG)) && all(lessThanEqual(p,ORG+SIZE));
}
float hgt(vec2 p) {
	if(inner_grid(p)) return textureLod(height_tex, ((p - ORG) / 2.0 + 0.5) / vec2(1301.0, 1101.0), 0.0).r;
	return textureLod(outer_height,((p-OUTER_ORG)*.25+.5)/vec2(2101.,1751.),0.).r;
}
vec2 suv(vec2 p) { return (p - ORG) / SIZE; }
vec2 ouv(vec2 p) { return (p - OUTER_ORG) / OUTER_SIZE; }
// Diffuse sky visibility at ground level. One metre in the centre, two
// outside. Tree contact is a separate narrow lobe, kept off vertical walls.
vec3 shelter(vec2 p) {
	vec2 gap=min(p-ORG,ORG+SIZE-p);
	float edge=min(gap.x,gap.y);
	if(edge>.0){
		vec3 inside=textureLod(skylight,suv(p),0.).rgb;
		if(edge>=14.)return inside;
		return mix(textureLod(city_light,ouv(p),0.).rgb,inside,smoothstep(.0,14.,edge));
	}
	return textureLod(city_light,ouv(p),0.).rgb;
}
vec3 exposure_at(vec2 p){
	if(inner_grid(p))return textureLod(exposure_map,suv(p),0.).rgb;
	return textureLod(city_exposure,ouv(p),0.).rgb;
}
float ground_light(vec3 cover){
	cover.g*=1.-season_mix.w*.448;
	return (1.-.732*cover.r)*(1.-.57*cover.g)*(1.-.394*cover.b);
}
vec2 park_uv(vec2 p) { return (p-vec2(126.,-240.))/vec2(244.,204.); }
float park_limit(vec2 p) {
	vec2 d=min(p-vec2(126.,-240.),vec2(370.,-36.)-p);
	return smoothstep(.5,4.,min(d.x,d.y)) * (1.-smoothstep(-133.,-104.,p.y)*smoothstep(291.,319.,p.x));
}
vec2 yard_uv(vec2 p){return (p-vec2(-164.,-66.))/vec2(326.,154.);}
float yard_weight(vec2 p){
	vec2 bounds=min(p-vec2(-164.,-66.),vec2(162.,88.)-p);
	return smoothstep(.5,4.,min(bounds.x,bounds.y));
}
float plant_clearance(vec2 p){
	if(park_limit(p)>.0)return 1.-textureLod(park_surface,park_uv(p),0.).b;
	if(family_amount(p)>.0)return textureLod(park_family,family_uv(p),0.).a;
	return 1.;
}
vec3 street_mask(vec2 p){
	if(inner_grid(p)){
		vec3 sample_p=textureLod(splat1,suv(p),0.).rgb;
		if(by_shore(p)){
			vec2 walk=textureLod(shore_surface,shore_uv(p),0.).rg;
			sample_p.g=mix(sample_p.g,walk.r,walk.g);
		}
		float yard=yard_weight(p);
		if(yard>.0)sample_p=mix(sample_p,textureLod(linden,yard_uv(p),0.).rgb,yard);
		float children=family_amount(p);
		if(children>.0)sample_p.g=mix(sample_p.g,textureLod(park_family,family_uv(p),0.).r,children);
		float w=park_limit(p);
		if(w>.0)sample_p.g=mix(sample_p.g,textureLod(park_surface,park_uv(p),0.).r,w);
		return sample_p;
	}
	return textureLod(city_splat1,ouv(p),0.).rgb;
}
global uniform vec4 plot_focus;
uniform sampler2DArray courts : filter_linear_mipmap,repeat_disable;

vec4 fitted_plot(vec2 p,float lod){
	if(plot_focus.z<.5)return vec4(.0);
	vec2 d=p-plot_focus.xy;
	float r=dot(d,d);
	if(r>=4900.)return vec4(.0);
	vec2 origin=p/48.;
	vec2 tile=mod(floor(origin),vec2(4.));
	vec2 uv=(fract(origin)*288.+2.)/292.;
	vec4 rgba=textureLod(courts,vec3(uv,tile.x+4.*tile.y),lod);
	return rgba*(1.-smoothstep(2560.,4900.,r));
}
vec3 path_mask(vec2 p){
	vec3 a=street_mask(p);
	vec4 b=fitted_plot(p,.0);
	return a*(1.-b.a)+b.rgb;
}
vec3 biome_mask(vec2 p) {
	if(inner_grid(p))return textureLod(splat2,suv(p),0.).rgb;
	return textureLod(city_splat2,ouv(p),0.).rgb;
}
vec3 grass_tint(vec2 p) {
	float a = textureLod(noise_tex, p * 0.0041, 0.0).r, b = textureLod(noise_tex, p * 0.031, 0.0).r;
	vec3 c = mix(vec3(0.067, 0.141, 0.034), vec3(0.198, 0.239, 0.064), smoothstep(0.25, 0.75, a * 0.6 + b * 0.4));
	return season_grass(c,a*.2+.8*b);
}
// Complementary coverage across the two LODs, stratified over time
// with TAA or FSR. Orthographic shadow maps always use a stable phase.
global uniform float foliage_phase;
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

// The track and its two turf ends have a separate playing surface.
float lawn_at(vec2 p) {
	vec2 d=p-vec2(-769.8,53.15);
	vec2 local=mat2(vec2(.993509,-.113753),vec2(.113753,.993509))*d;
	vec2 s=vec2(local.x,max(abs(local.y)-44.5,0.));
	return smoothstep(1770.,1840.,dot(s,s));
}

// Outline of the soft playground on the hill, negative inside.
float hill_rim(vec2 p) {
	const vec2 rim[11]={vec2(196.6,-478.4),vec2(201.5,-481.),vec2(212.,-478.8),vec2(221.5,-475.6),
		vec2(227.6,-472.2),vec2(223.6,-466.2),vec2(219.6,-458.6),vec2(214.,-455.8),vec2(204.2,-458.6),
		vec2(199.4,-466.2),vec2(196.2,-470.6)};
	float d=1e3;
	float s=-1.;
	for(int i=0,j=10;i<11;j=i,i++){
		vec2 e=rim[j]-rim[i];
		vec2 w=p-rim[i];
		vec2 b=w-e*clamp(dot(w,e)/dot(e,e),0.,1.);
		d=min(d,dot(b,b));
		bvec3 c=bvec3(p.y>=rim[i].y,p.y<rim[j].y,e.x*w.y>e.y*w.x);
		if(all(c)||all(not(c)))s*=-1.;
	}
	return -s*sqrt(d);
}

float standing_water(vec2 p,float film,vec3 layout_,float n1,float n2,float n3) {
	float drainage=1.-smoothstep(.026,.119,abs(layout_.b-.597));
	float ponding=textureLod(noise_tex,p*.125+vec2(.413,.392),0.).r;
	float depression=.326*ponding+.455*n2+.153*n1+.066*n3;
	depression+=.126*drainage-.038*layout_.g;
	// Rubber crumb drains through, only the deepest dips keep water.
	if(p.x>194. && p.x<230. && p.y>-483. && p.y<-453.)
		depression-=.08*(1.-smoothstep(-.2,.4,hill_rim(p)));
	return smoothstep(.828-.241*film,.882-.243*film,depression);
}
